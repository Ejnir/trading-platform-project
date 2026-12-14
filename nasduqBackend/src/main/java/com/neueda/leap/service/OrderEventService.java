package com.neueda.leap.service;

import com.neueda.leap.entity.OrderEvent;
import com.neueda.leap.repo.OrderEventRepo;
import lombok.AllArgsConstructor;
import org.springframework.stereotype.Service;

import java.util.List;

@Service
@AllArgsConstructor
public class OrderEventService {

    private final OrderEventRepo orderEventRepo;
    private final OrderStatusHistoryService historyService;

    public List<OrderEvent> getAllOrderEvents() {
        return orderEventRepo.findAll();
    }

    public List<OrderEvent> getAllOrderEventsNewestFirst() {
        return historyService.attachHistory(orderEventRepo.findAllByOrderByTradeDateDesc());
    }

    public List<OrderEvent> getOrderEventsByAccountId(java.util.UUID accountId) {
        return historyService.attachHistory(orderEventRepo.findByAccountAccountIdOrderByTradeDateDesc(accountId));
    }
}
