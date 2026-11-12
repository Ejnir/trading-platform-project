package com.neueda.leap.service;

import com.neueda.leap.entity.Order;
import com.neueda.leap.entity.OrderEvent;
import com.neueda.leap.enums.OrderStatus;
import com.neueda.leap.repo.OrderEventsRepo;
import com.neueda.leap.repo.OrderRepo;
import org.springframework.http.HttpStatus;
import org.springframework.stereotype.Service;
import org.springframework.web.server.ResponseStatusException;

import java.util.UUID;

@Service
public class OrderService {
    private final OrderRepo orderRepo;
    private final OrderEventsRepo orderEventRepo;

    public OrderService(OrderRepo orderRepo, OrderEventsRepo orderEventRepo) {
        this.orderRepo = orderRepo;
        this.orderEventRepo = orderEventRepo;
    }

    public Order placeOrder(Order order) {
        Order finishedOrder = orderRepo.save(order);
        // Automatically execute the order since it has been validated (not how this works irl)
        executeOrder(order);
        return finishedOrder;
    }

    public OrderEvent executeOrder(Order order) {
        OrderEvent event = new OrderEvent(order.getOrderId(), order.getTradeDate(), OrderStatus.FILLED, order.getSide(), order.getQuantity(), order.getInstrumentId());

        OrderEvent saved = orderEventRepo.save(event);
        orderRepo.delete(order);
        return saved;
    }

    public OrderEvent userCancelOrder(Order order) {
        OrderEvent event = new OrderEvent(order.getOrderId(), order.getTradeDate(), OrderStatus.USER_CANCELLED, order.getSide(), order.getQuantity(), order.getInstrumentId());

        OrderEvent saved = orderEventRepo.save(event);
        orderRepo.delete(order);
        return saved;
    }
}
