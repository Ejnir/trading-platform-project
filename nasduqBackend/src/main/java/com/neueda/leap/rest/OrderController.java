package com.neueda.leap.rest;

import com.neueda.leap.DTOs.OrderCreateRequest;
import com.neueda.leap.DTOs.OrderResponse;
import com.neueda.leap.entity.Order;
import com.neueda.leap.entity.OrderEvent;
import jakarta.validation.Valid;
import com.neueda.leap.repo.OrderRepo;
import com.neueda.leap.service.OrderService;
import lombok.AllArgsConstructor;
import org.springframework.http.HttpStatus;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.web.bind.annotation.*;
import org.springframework.web.server.ResponseStatusException;

import java.time.Instant;
import java.util.List;
import java.util.UUID;

@RestController
@RequestMapping("/accounts/{accountId}/orders")
@AllArgsConstructor
public class OrderController {

    private final OrderService orderService;

    @GetMapping
    public List<OrderResponse> getOrdersByAccountId(@PathVariable("accountId") UUID accountId) {
        return orderService.findByAccountAccountId(accountId).map(OrderResponse::from).toList();
    }

    @GetMapping("/{orderId}")
    public OrderResponse getOrderById(@PathVariable("orderId") UUID id) {
        return OrderResponse.from(orderService.getOrderById(id));
    }

    @PostMapping
    public OrderResponse placeOrder(@PathVariable("accountId") UUID accountId,
                                    @Valid @RequestBody OrderCreateRequest request) {
        // We don't know the account and instrument from the given ids exist yet
        // Rather than checking that they exist in the repo here, we use a no-args constructor
        // And set the fields we know for sure, then pass the validation logic to the service
        Order order = new Order();
        order.setSide(request.side());
        order.setQuantity(request.quantity());
        order.setTradeDate(Instant.now());
        return OrderResponse.from(orderService.placeOrder(accountId, request.instrumentId(), order));
    }

    @DeleteMapping("/{orderId}")
    @Transactional
    public OrderEvent cancelOrder(@PathVariable("orderId") UUID orderId) {
        return orderService.userCancelOrder(orderId);
    }
}
