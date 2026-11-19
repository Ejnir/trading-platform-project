package com.neueda.leap.rest;

import com.neueda.leap.entity.OrderEvent;
import com.neueda.leap.service.OrderEventService;
import lombok.AllArgsConstructor;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;

import java.util.List;
import java.util.UUID;

@RestController
@RequestMapping("/order-events")
@AllArgsConstructor
public class OrderEventController {

    private final OrderEventService orderEventService;

    @GetMapping
    public List<OrderEvent> getAllOrderEvents(@RequestParam(name = "accountId", required = false) UUID accountId) {
        if (accountId != null) {
            return orderEventService.getOrderEventsByAccountId(accountId);
        }
        return orderEventService.getAllOrderEvents();
    }
}
