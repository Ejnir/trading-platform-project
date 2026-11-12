package com.neueda.leap.rest;

import com.neueda.leap.entity.OrderEvent;
import com.neueda.leap.repo.OrderEventsRepo;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

import java.util.List;

@RestController
@RequestMapping("/order-events")
public class OrderEventController {

    private final OrderEventsRepo orderEventRepo;

    public OrderEventController(OrderEventsRepo orderEventRepo) {
        this.orderEventRepo = orderEventRepo;
    }

    @GetMapping
    public List<OrderEvent> getAllOrderEvents() {
        return orderEventRepo.findAll();
    }
}
