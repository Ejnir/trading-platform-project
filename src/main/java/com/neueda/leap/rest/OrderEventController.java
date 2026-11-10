package com.neueda.leap.rest;

import com.neueda.leap.entity.OrderEvent;
import com.neueda.leap.repo.OrderEventRepo;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

import java.util.List;

@RestController
@RequestMapping("/order-events")
public class OrderEventController {

    private final OrderEventRepo orderEventRepo;

    public OrderEventController(OrderEventRepo orderEventRepo) {
        this.orderEventRepo = orderEventRepo;
    }

    @GetMapping
    public List<OrderEvent> getAllOrderEvents() {
        return orderEventRepo.findAll();
    }
}
