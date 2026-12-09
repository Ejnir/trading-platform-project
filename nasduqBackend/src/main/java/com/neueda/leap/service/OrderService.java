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
import lombok.extern.slf4j.Slf4j;
import org.springframework.http.HttpStatus;
import org.springframework.stereotype.Service;
import org.springframework.transaction.support.TransactionSynchronization;
import org.springframework.transaction.support.TransactionSynchronizationManager;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.web.server.ResponseStatusException;

import java.math.BigDecimal;
import java.util.EnumSet;
import java.util.List;
import java.util.Set;
import java.util.UUID;
import java.util.stream.Stream;

@Slf4j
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
    private final OrderStatusHistoryService historyService;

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
        order.setStatus(OrderStatus.SUBMITTED);
        orderRepo.save(order);
        historyService.record(order.getOrderId(), OrderStatus.SUBMITTED);
        return order;
    }

    // Validates and fills a submitted order; called by the scheduler once the validation delay has elapsed.
    @Transactional
    public void processOrder(UUID orderId) {
        Order loaded = orderRepo.findById(orderId).orElse(null);
        if (loaded == null) {
            return;
        }
        Investor account = verifyInvestorAccountForUpdate(loaded.getAccount().getAccountId());
        // Re-check after taking the account lock: a concurrent cancel may have removed the order.
        if (!orderRepo.existsById(orderId) || loaded.getStatus() != OrderStatus.SUBMITTED) {
            return;
        }
        Order order = loaded;
        order.setAccount(account);
        BigDecimal marketPrice = fetchUnitPrice(order.getInstrument(), heldInstruments(account));
        BigDecimal orderTotal = marketPrice.multiply(BigDecimal.valueOf(order.getQuantity()));

        boolean insufficient = order.getSide() == Side.BUY
                ? orderTotal.compareTo(getBuyingPower(account, order.getOrderId())) > 0
                : heldQuantity(account, order.getInstrument()) < order.getQuantity();
        if (insufficient) {
            rejectOrder(order, orderTotal);
            return;
        }
        order.setStatus(OrderStatus.ACCEPTED);
        historyService.record(order.getOrderId(), OrderStatus.ACCEPTED);
        executeOrder(order, marketPrice);
    }

    private int heldQuantity(Investor account, Instrument instrument) {
        return account.getHoldings().stream()
                .filter(h -> h.getInstrument().getInstrumentId().equals(instrument.getInstrumentId()))
                .mapToInt(Holding::getQuantity)
                .sum();
    }

    private void rejectOrder(Order order, BigDecimal orderTotal) {
        OrderEvent event = new OrderEvent(order.getTradeDate(), OrderStatus.REJECTED, order.getSide(),
                order.getQuantity(), order.getInstrument(), order.getAccount());
        event.setAmount(orderTotal);
        event.setOrderId(order.getOrderId());
        orderEventRepo.save(event);
        historyService.record(order.getOrderId(), OrderStatus.REJECTED);
        orderRepo.delete(order);
        log.info("Order {} rejected: {} of {} could not be covered", order.getOrderId(), order.getSide(),
                order.getInstrument().getSymbol());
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
        event.setOrderId(order.getOrderId());
        historyService.record(order.getOrderId(), OrderStatus.FILLED);
        orderRepo.delete(order);
        OrderEvent savedEvent = orderEventRepo.save(event);

        CashMovement movement = new CashMovement();
        movement.setAccount(account);
        movement.setMovementType(order.getSide().name());
        // Signed so movements sum to the change in cash balance
        movement.setAmount(order.getSide() == Side.BUY ? orderTotal.negate() : orderTotal);
        movement.setOrderEvent(savedEvent);
        movement.setOccurredAt(savedEvent.getSettlementDate());
        cashMovementRepo.save(movement);
        return savedEvent;
    }

    public BigDecimal getBuyingPower(Investor account) {
        return getBuyingPower(account, null);
    }

    // Excluding an order lets it be validated without reserving funds against itself
    public BigDecimal getBuyingPower(Investor account, UUID excludedOrderId) {
        BigDecimal cashBalance = account.getCashBalance() == null ? BigDecimal.ZERO : account.getCashBalance();
        BigDecimal reserved = BigDecimal.ZERO;
        List<Order> pendingBuys = orderRepo.findByAccountAccountIdAndSideAndStatusIn(
                account.getAccountId(), Side.BUY, List.of(OrderStatus.SUBMITTED, OrderStatus.ACCEPTED));
        if (pendingBuys != null) {
            for (Order pending : pendingBuys) {
                if (pending.getOrderId() != null && pending.getOrderId().equals(excludedOrderId)) {
                    continue;
                }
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

    private static final Set<OrderStatus> CANCELLABLE =
            EnumSet.of(OrderStatus.SUBMITTED, OrderStatus.ACCEPTED, OrderStatus.PARTIALLY_FILLED);

    @Transactional
    public OrderEvent userCancelOrder(UUID orderId) {
        Order order = orderRepo.findById(orderId)
                .orElseThrow(() -> new ResponseStatusException(HttpStatus.NOT_FOUND, "Order not found"));
        // Same account lock as processOrder so a cancel and a fill can't both succeed
        accountRepo.findByIdForUpdate(order.getAccount().getAccountId());
        if (!orderRepo.existsById(orderId) || !CANCELLABLE.contains(order.getStatus())) {
            throw new ResponseStatusException(HttpStatus.CONFLICT, "Order has already been executed or cancelled");
        }
        OrderEvent saved = cancelOrder(order, OrderStatus.USER_CANCELLED);
        log.info("Order {} cancelled by user", orderId);
        return saved;
    }

    @Transactional
    public OrderEvent systemCancelOrder(UUID orderId) {
        Order order = orderRepo.findById(orderId)
                .orElseThrow(() -> new ResponseStatusException(HttpStatus.NOT_FOUND, "Order not found"));
        OrderEvent saved = cancelOrder(order, OrderStatus.SYSTEM_CANCELLED);
        log.info("Order {} cancelled by system", orderId);
        return saved;
    }

    private OrderEvent cancelOrder(Order order, OrderStatus status) {
        OrderEvent event = new OrderEvent(order.getTradeDate(), status, order.getSide(), order.getQuantity(), order.getInstrument(), order.getAccount());
        // Nothing was traded, so there is no amount to report
        event.setAmount(BigDecimal.ZERO);
        event.setOrderId(order.getOrderId());
        OrderEvent saved = orderEventRepo.save(event);
        historyService.record(order.getOrderId(), status);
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
