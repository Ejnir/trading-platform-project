package com.neueda.leap.service;

import com.neueda.leap.DTOs.OrderResponse;
import com.neueda.leap.entity.Account;
import com.neueda.leap.entity.Instrument;
import com.neueda.leap.entity.Order;
import com.neueda.leap.repo.AccountRepo;
import com.neueda.leap.repo.InstrumentsRepo;
import com.neueda.leap.entity.OrderEvent;
import com.neueda.leap.enums.OrderStatus;
import com.neueda.leap.repo.OrderEventRepo;
import com.neueda.leap.repo.OrderRepo;
import org.springframework.http.HttpStatus;
import org.springframework.stereotype.Service;
import org.springframework.web.server.ResponseStatusException;

import java.util.List;
import java.util.UUID;
import java.util.stream.Stream;

@Service
public class OrderService {
    private final OrderRepo orderRepo;
    private final InstrumentsRepo instrumentsRepo;
    private final AccountRepo accountRepo;
    private final OrderEventRepo orderEventRepo;

    public OrderService(OrderRepo orderRepo, OrderEventRepo orderEventRepo,
                        InstrumentsRepo instrumentsRepo, AccountRepo accountRepo) {
        this.orderRepo = orderRepo;
        this.orderEventRepo = orderEventRepo;
        this.instrumentsRepo = instrumentsRepo;
        this.accountRepo = accountRepo;
    }

    public Stream<Order> findByAccountAccountId(UUID accountId) {
        return orderRepo.findByAccountAccountId(accountId).stream();
    }

    public Order getOrderById(UUID id) {
        return orderRepo.findById(id)
                .orElseThrow(() -> new ResponseStatusException(HttpStatus.NOT_FOUND, "Order not found: " + id));
    }

    public Order placeOrder(UUID accountId, UUID instrumentId, Order order) {
        Account account = accountRepo.findById(accountId)
                .orElseThrow(() -> new ResponseStatusException(HttpStatus.NOT_FOUND, "Account not found: " + accountId));
        Instrument instrument = instrumentsRepo.findById(instrumentId)
                .orElseThrow(() -> new ResponseStatusException(HttpStatus.NOT_FOUND, "Instrument not found: " + instrumentId));
        order.setAccount(account);
        order.setInstrument(instrument);
        return placeOrder(order);
    }

    public Order placeOrder(Order order) {
        Order finishedOrder = orderRepo.save(order);
        // Automatically execute the order since it has been validated (not how this works irl)
        executeOrder(order);
        return finishedOrder;
    }

    public OrderEvent executeOrder(Order order) {
        OrderEvent event = new OrderEvent(order.getTradeDate(), OrderStatus.FILLED, order.getSide(), order.getQuantity(), order.getInstrument());

        OrderEvent saved = orderEventRepo.save(event);
        orderRepo.delete(order);
        return saved;
    }

    public OrderEvent userCancelOrder(UUID orderId) {
        Order order = orderRepo.findById(orderId)
                .orElseThrow(() -> new ResponseStatusException(HttpStatus.NOT_FOUND, "Order not found"));

        OrderEvent event = new OrderEvent(order.getTradeDate(), OrderStatus.USER_CANCELLED, order.getSide(), order.getQuantity(), order.getInstrument());

        OrderEvent saved = orderEventRepo.save(event);
        orderRepo.delete(order);
        return saved;
    }
}
