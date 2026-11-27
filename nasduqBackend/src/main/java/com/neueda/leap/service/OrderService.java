package com.neueda.leap.service;

import com.neueda.leap.DTOs.data.Quote;
import com.neueda.leap.entity.*;
import com.neueda.leap.enums.AssetClass;
import com.neueda.leap.enums.Currency;
import com.neueda.leap.enums.Region;
import com.neueda.leap.enums.Side;
import com.neueda.leap.repo.AccountRepo;
import com.neueda.leap.repo.InstrumentRepo;
import com.neueda.leap.enums.OrderStatus;
import com.neueda.leap.repo.OrderEventRepo;
import com.neueda.leap.repo.OrderRepo;
import lombok.AllArgsConstructor;
import org.springframework.http.HttpStatus;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.web.server.ResponseStatusException;

import java.math.BigDecimal;
import java.util.UUID;
import java.util.stream.Stream;

@AllArgsConstructor
@Service
public class OrderService {
    private final OrderRepo orderRepo;
    private final InstrumentRepo instrumentRepo;
    private final AccountRepo accountRepo;
    private final OrderEventRepo orderEventRepo;
    private final HoldingService holdingService;
    private final PriceService priceService;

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
        Account account = verifyInvestorAccount(accountId);
        Instrument instrument = instrumentRepo.findById(instrumentId)
                .orElseThrow(() -> new ResponseStatusException(HttpStatus.NOT_FOUND, "Instrument not found: " + instrumentId));
        if (order.getSide() != Side.BUY && order.getSide() != Side.SELL) {
            throw new ResponseStatusException(HttpStatus.BAD_REQUEST, "Order side must be BUY or SELL");
        }
        order.setAccount(account);
        order.setInstrument(instrument);
        orderRepo.save(order);
        executeOrder(order);
        return order;
    }

    public OrderEvent executeOrder(Order order) {
        Investor account = (Investor) order.getAccount();
        Instrument instrument = order.getInstrument();
        BigDecimal marketPrice = fetchUnitPrice(instrument);
        BigDecimal orderTotal = marketPrice.multiply(BigDecimal.valueOf(order.getQuantity()));

        if (order.getSide() == Side.BUY) {
            if (orderTotal.compareTo(account.getCashBalance()) > 0) {
                throw new ResponseStatusException(HttpStatus.BAD_REQUEST, "Not enough money");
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
        return orderEventRepo.save(event);
    }

    private BigDecimal fetchUnitPrice(Instrument instrument) {
        Quote quote = priceService.getInstrumentQuote(instrument);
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
}
