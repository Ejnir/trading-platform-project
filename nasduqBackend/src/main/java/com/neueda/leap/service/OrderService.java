package com.neueda.leap.service;

import com.neueda.leap.DTOs.data.Quote;
import com.neueda.leap.entity.*;
import com.neueda.leap.enums.Side;
import com.neueda.leap.repo.AccountRepo;
import com.neueda.leap.repo.CashMovementRepo;
import com.neueda.leap.repo.InstrumentRepo;
import com.neueda.leap.enums.OrderStatus;
import com.neueda.leap.repo.OrderEventRepo;
import com.neueda.leap.repo.OrderRepo;
import lombok.AllArgsConstructor;
import org.springframework.http.HttpStatus;
import org.springframework.stereotype.Service;
import org.springframework.transaction.support.TransactionSynchronization;
import org.springframework.transaction.support.TransactionSynchronizationManager;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.web.server.ResponseStatusException;

import java.math.BigDecimal;
import java.util.List;
import java.util.UUID;
import java.util.stream.Stream;

@AllArgsConstructor
@Service
public class OrderService {
    private final OrderRepo orderRepo;
    private final InstrumentRepo instrumentRepo;
    private final AccountRepo accountRepo;
    private final OrderEventRepo orderEventRepo;
    private final CashMovementRepo cashMovementRepo;
    private final HoldingService holdingService;
    private final PriceService priceService;
    private final OrderRejectionRecorder rejectionRecorder;

    public Stream<Order> findByAccountAccountId(UUID accountId) {
        verifyInvestorAccount(accountId);
        return orderRepo.findByAccountAccountId(accountId).stream();
    }

    public Order getOrderById(UUID id) {
        return orderRepo.findById(id)
                .orElseThrow(() -> new ResponseStatusException(HttpStatus.NOT_FOUND, "Order not found: " + id));
    }

    @Transactional
    public Order placeOrder(UUID accountId, UUID instrumentId, Order order) {
        Investor account = verifyInvestorAccountForUpdate(accountId);
        Instrument instrument = instrumentRepo.findById(instrumentId)
                .orElseThrow(() -> new ResponseStatusException(HttpStatus.NOT_FOUND, "Instrument not found: " + instrumentId));
        if (order.getSide() != Side.BUY && order.getSide() != Side.SELL) {
            throw new ResponseStatusException(HttpStatus.BAD_REQUEST, "Order side must be BUY or SELL");
        }
        order.setAccount(account);
        order.setInstrument(instrument);
        BigDecimal marketPrice = fetchUnitPrice(instrument, heldInstruments(account));
        if (order.getSide() == Side.BUY) {
            BigDecimal orderTotal = marketPrice.multiply(BigDecimal.valueOf(order.getQuantity()));
            if (orderTotal.compareTo(getBuyingPower(account)) > 0) {
                rejectInsufficientBuyingPower(order, orderTotal);
            }
        }
        orderRepo.save(order);
        executeOrder(order, marketPrice);
        return order;
    }

    @Transactional
    public OrderEvent executeOrder(Order order) {
        Investor account = verifyInvestorAccountForUpdate(order.getAccount().getAccountId());
        order.setAccount(account);
        BigDecimal marketPrice = fetchUnitPrice(order.getInstrument(), heldInstruments(account));
        BigDecimal orderTotal = marketPrice.multiply(BigDecimal.valueOf(order.getQuantity()));
        if (order.getSide() == Side.BUY && orderTotal.compareTo(getBuyingPower(account)) > 0) {
            rejectInsufficientBuyingPower(order, orderTotal);
        }
        return executeOrder(order, marketPrice);
    }

    private OrderEvent executeOrder(Order order, BigDecimal marketPrice) {
        Investor account = (Investor) order.getAccount();
        Instrument instrument = order.getInstrument();
        BigDecimal orderTotal = marketPrice.multiply(BigDecimal.valueOf(order.getQuantity()));

        if (order.getSide() == Side.BUY) {
            if (orderTotal.compareTo(account.getCashBalance()) > 0) {
                rejectInsufficientBuyingPower(order, orderTotal);
            }
            account.setCashBalance(account.getCashBalance().subtract(orderTotal));

            Holding holding = new Holding();
            holding.setInstrument(instrument);
            holding.setAccount(account);
            holding.setQuantity(order.getQuantity());
            holding.setAverageCost(marketPrice);
            holdingService.addHolding(account.getAccountId(), holding);
        } else {
            holdingService.reduceHolding(account.getAccountId(), instrument.getInstrumentId(), order.getQuantity());
            account.setCashBalance(account.getCashBalance().add(orderTotal));
        }

        accountRepo.save(account);
        order.setStatus(OrderStatus.FILLED);
        OrderEvent event = new OrderEvent(order.getTradeDate(), OrderStatus.FILLED, order.getSide(), order.getQuantity(), instrument, account);
        event.setAmount(orderTotal);
        orderRepo.delete(order);
        OrderEvent savedEvent = orderEventRepo.save(event);

        CashMovement movement = new CashMovement();
        movement.setAccount(account);
        movement.setMovementType(order.getSide().name());
        // Signed so movements sum to the change in cash balance
        movement.setAmount(order.getSide() == Side.BUY ? orderTotal.negate() : orderTotal);
        movement.setOrderEvent(savedEvent);
        cashMovementRepo.save(movement);
        return savedEvent;
    }

    public BigDecimal getBuyingPower(Investor account) {
        BigDecimal cashBalance = account.getCashBalance() == null ? BigDecimal.ZERO : account.getCashBalance();
        BigDecimal reserved = BigDecimal.ZERO;
        List<Order> pendingBuys = orderRepo.findByAccountAccountIdAndSideAndStatusIn(
                account.getAccountId(), Side.BUY, List.of(OrderStatus.SUBMITTED, OrderStatus.ACCEPTED));
        if (pendingBuys != null) {
            for (Order pending : pendingBuys) {
                try {
                    BigDecimal price = fetchUnitPrice(pending.getInstrument());
                    reserved = reserved.add(price.multiply(BigDecimal.valueOf(pending.getQuantity())));
                } catch (RuntimeException unavailablePrice) {
                    return BigDecimal.ZERO;
                }
            }
        }
        return cashBalance.subtract(reserved).max(BigDecimal.ZERO);
    }

    private void rejectInsufficientBuyingPower(Order order, BigDecimal orderTotal) {
        if (TransactionSynchronizationManager.isSynchronizationActive()) {
            TransactionSynchronizationManager.registerSynchronization(new TransactionSynchronization() {
                @Override
                public void afterCompletion(int status) {
                    rejectionRecorder.recordInsufficientBuyingPower(order, orderTotal);
                }
            });
        } else {
            rejectionRecorder.recordInsufficientBuyingPower(order, orderTotal);
        }
        throw new ResponseStatusException(HttpStatus.BAD_REQUEST,
                "Order rejected: insufficient buying power for this purchase.");
    }

    private BigDecimal fetchUnitPrice(Instrument instrument) {
        return fetchUnitPrice(instrument, List.of());
    }

    private List<Instrument> heldInstruments(Investor account) {
        return account.getHoldings().stream()
                .map(Holding::getInstrument)
                .toList();
    }

    private BigDecimal fetchUnitPrice(Instrument instrument, List<Instrument> heldInstruments) {
        Quote quote = heldInstruments.isEmpty()
            ? priceService.getInstrumentQuote(instrument)
            : priceService.getInstrumentQuote(instrument, heldInstruments);
        if (quote == null || quote.getPrice() == null) {
            throw new IllegalStateException("Price is unavailable for " + instrument.getSymbol());
        }
        return quote.getPrice();
    }

    // Null when the price feed is unavailable so listing orders doesn't fail
    public BigDecimal getUnitPrice(Instrument instrument) {
        try {
            return fetchUnitPrice(instrument);
        } catch (RuntimeException e) {
            return null;
        }
    }

    public OrderEvent userCancelOrder(UUID orderId) {
        Order order = orderRepo.findById(orderId)
                .orElseThrow(() -> new ResponseStatusException(HttpStatus.NOT_FOUND, "Order not found"));
        OrderEvent event = new OrderEvent(order.getTradeDate(), OrderStatus.USER_CANCELLED, order.getSide(), order.getQuantity(), order.getInstrument(), order.getAccount());
        OrderEvent saved = orderEventRepo.save(event);
        orderRepo.delete(order);
        return saved;
    }

    public OrderEvent systemCancelOrder(UUID orderId) {
        Order order = orderRepo.findById(orderId)
                .orElseThrow(() -> new ResponseStatusException(HttpStatus.NOT_FOUND, "Order not found"));
        OrderEvent event = new OrderEvent(order.getTradeDate(), OrderStatus.SYSTEM_CANCELLED, order.getSide(), order.getQuantity(), order.getInstrument(), order.getAccount());
        OrderEvent saved = orderEventRepo.save(event);
        orderRepo.delete(order);
        return saved;
    }

    private Investor verifyInvestorAccount(UUID accountId) {
        Account account = accountRepo.findById(accountId)
                .orElseThrow(() -> new ResponseStatusException(HttpStatus.NOT_FOUND, "Account not found: " + accountId));
        if (!(account instanceof Investor)) {
            throw new ResponseStatusException(HttpStatus.NOT_FOUND, "Investor account not found: " + accountId);
        }
        return (Investor) account;
    }

    private Investor verifyInvestorAccountForUpdate(UUID accountId) {
        Account account = accountRepo.findByIdForUpdate(accountId)
                .orElseThrow(() -> new ResponseStatusException(HttpStatus.NOT_FOUND, "Account not found: " + accountId));
        if (!(account instanceof Investor investor)) {
            throw new ResponseStatusException(HttpStatus.NOT_FOUND, "Investor account not found: " + accountId);
        }
        return investor;
    }
}
