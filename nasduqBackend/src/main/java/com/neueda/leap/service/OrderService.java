package com.neueda.leap.service;

import com.neueda.leap.DTOs.data.Quote;
import com.neueda.leap.entity.*;
import com.neueda.leap.enums.AssetClass;
import com.neueda.leap.enums.Currency;
import com.neueda.leap.enums.Region;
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

    public Order placeOrder(UUID accountId, UUID instrumentId, Order order) {
        Account account = verifyInvestorAccount(accountId);
        Instrument instrument = instrumentRepo.findById(instrumentId)
                .orElseThrow(() -> new ResponseStatusException(HttpStatus.NOT_FOUND, "Instrument not found: " + instrumentId));
        order.setAccount(account);
        order.setInstrument(instrument);
        return placeOrder(order);
    }

    @Transactional
    public Order placeOrder(Order order) {
        Order finishedOrder = orderRepo.save(order);
        // Automatically execute the order since it has been validated (not how this works irl)
        executeOrder(order);
        return finishedOrder;
    }

    public OrderEvent executeOrder(Order order) {
        Investor account = verifyInvestorAccount(order.getAccount().getAccountId());

        // TODO: Make this work for sell orders as well, uncomment return
        Instrument instrument = order.getInstrument();
        BigDecimal marketPrice = fetchUnitPrice(instrument, account.getHoldings().stream().map(Holding::getInstrument).toList());
       BigDecimal orderTotal = marketPrice.multiply(BigDecimal.valueOf(order.getQuantity()));
        // BigDecimal orderTotal = BigDecimal.valueOf(67); // TODO: Fix market price calculation
        if (orderTotal.compareTo(account.getCashBalance()) > 0) {
//            return systemCancelOrder(order.getOrderId()); // TODO: Cancel order if user has not enough money

            throw new ResponseStatusException(HttpStatus.BAD_REQUEST, "Not enough money");
        }
        account.setCashBalance(account.getCashBalance().subtract(orderTotal));

        Holding holding = new Holding();
        holding.setInstrument(order.getInstrument());
        holding.setAccount(account);
        holding.setQuantity(order.getQuantity());
        holding.setAverageCost(marketPrice);

        holdingService.addHolding(account.getAccountId(), holding);
        account = (Investor) accountRepo.getReferenceById(account.getAccountId());
        // TODO: Better way of saving the account
        accountRepo.save(account);

        OrderEvent event = new OrderEvent(order.getTradeDate(), OrderStatus.FILLED, order.getSide(), order.getQuantity(), order.getInstrument(), order.getAccount());
        event.setAmount(marketPrice);
        OrderEvent saved = orderEventRepo.save(event);
        orderRepo.delete(order);
        return saved;
    }

    private BigDecimal fetchUnitPrice(Instrument instrument) {
        return fetchUnitPrice(instrument, List.of());
    }

    private BigDecimal fetchUnitPrice(Instrument instrument, List<Instrument> heldInstruments) {
        Quote quote = priceService.getInstrumentQuote(instrument, heldInstruments);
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
