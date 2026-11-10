package com.neueda.leap.rest;

import com.neueda.leap.entity.Order;
import com.neueda.leap.entity.OrderEvent;
import com.neueda.leap.enums.OrderStatus;
import com.neueda.leap.repo.OrderRepo;
import com.neueda.leap.service.OrderService;
import org.springframework.http.HttpStatus;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.web.bind.annotation.*;
import org.springframework.web.server.ResponseStatusException;

import java.util.List;
import java.util.Optional;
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
    public List<Order> getOrdersByAccountId(@PathVariable("accountId") UUID accountId) {
        return orderRepo.findByAccountId(accountId);
    }

    @GetMapping("/{orderId}")
    public Optional<Order> getOrderById(@PathVariable("orderId") UUID id) { return orderRepo.findById(id); }

    @PostMapping
    public Order placeOrder(@RequestBody Order order) {
        return orderService.placeOrder(order);
    }

    @DeleteMapping("/{orderId}")
    @Transactional
    public OrderEvent cancelOrder(@PathVariable("orderId") UUID orderId) {
        Order order = orderRepo.findById(orderId)
                .orElseThrow(() -> new ResponseStatusException(HttpStatus.NOT_FOUND, "Order not found"));
        return orderService.userCancelOrder(order);
    }
}
