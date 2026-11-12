package com.neueda.leap.rest;

import com.neueda.leap.DTOs.OrderCreateRequest;
import com.neueda.leap.DTOs.OrderResponse;
import com.neueda.leap.entity.Order;
import com.neueda.leap.entity.OrderEvent;
import jakarta.validation.Valid;
import com.neueda.leap.repo.OrderRepo;
import com.neueda.leap.service.OrderService;
import org.springframework.http.HttpStatus;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.web.bind.annotation.*;
import org.springframework.web.server.ResponseStatusException;

import java.time.Instant;
import java.util.List;
import java.util.UUID;

@RestController
@RequestMapping("/accounts/{accountId}/orders")
public class OrderController {

    private final OrderRepo orderRepo;

    private final OrderService orderService;

    public OrderController(OrderRepo orderRepo, OrderService orderService) {
        this.orderRepo = orderRepo;
        this.orderService = orderService;
    }

    @GetMapping
    public List<OrderResponse> getOrdersByAccountId(@PathVariable("accountId") UUID accountId) {
        return orderRepo.findByAccountAccountId(accountId).stream()
                .map(OrderResponse::from)
                .toList();
    }

    @GetMapping("/{orderId}")
    public OrderResponse getOrderById(@PathVariable("orderId") UUID id) {
        Order order = orderRepo.findById(id)
                .orElseThrow(() -> new ResponseStatusException(HttpStatus.NOT_FOUND, "Order not found: " + id));
        return OrderResponse.from(order);
    }

    @PostMapping
    public OrderResponse placeOrder(@PathVariable("accountId") UUID accountId,
                                    @Valid @RequestBody OrderCreateRequest request) {
        Order order = new Order();
        order.setSide(request.side());
        order.setQuantity(request.quantity());
        order.setTradeDate(Instant.now());
        return OrderResponse.from(orderService.placeOrder(accountId, request.instrumentId(), order));
    }

    @DeleteMapping("/{orderId}")
    @Transactional
    public OrderEvent cancelOrder(@PathVariable("orderId") UUID orderId) {
        Order order = orderRepo.findById(orderId)
                .orElseThrow(() -> new ResponseStatusException(HttpStatus.NOT_FOUND, "Order not found"));
        return orderService.userCancelOrder(order);
    }
}
