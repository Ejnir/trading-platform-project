package com.neueda.leap.rest;

import com.neueda.leap.entity.Account;
import com.neueda.leap.entity.Order;
import com.neueda.leap.entity.User;
import com.neueda.leap.repo.OrderRepo;
import org.springframework.web.bind.annotation.*;

import java.util.List;
import java.util.Optional;
import java.util.UUID;

@RestController
@RequestMapping("/accounts/{accountId}/orders")
public class OrderController {

    private final OrderRepo orderRepo;

    public OrderController(OrderRepo orderRepo) {
        this.orderRepo = orderRepo;
    }

    @GetMapping
    public List<Order> getOrdersByAccountId(@PathVariable("accountId") UUID accountId) {
        return orderRepo.findByAccountId(accountId);
    }

    @GetMapping("/{orderId}")
    public Optional<Order> getOrderById(@PathVariable("orderId") UUID id) { return orderRepo.findById(id); }

    @PostMapping
    public Order placeOrder(@RequestBody Order order) {
        System.out.println(order.getOrderId());
        return orderRepo.save(order);
    }
}
