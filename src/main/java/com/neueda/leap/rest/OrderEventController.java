package com.neueda.leap.rest;

import com.neueda.leap.entity.OrderEvent;
import com.neueda.leap.service.OrderEventService;
import lombok.AllArgsConstructor;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

import java.util.List;

@RestController
@RequestMapping("/order-events")
@AllArgsConstructor
public class OrderEventController {

    private final OrderEventService orderEventService;

    @GetMapping
    public List<OrderEvent> getAllOrderEvents() {
        return orderEventService.getAllOrderEvents();
    }
}
