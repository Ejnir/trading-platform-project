package com.neueda.leap.service;

import com.neueda.leap.dtos.StatusChange;
import com.neueda.leap.entity.OrderEvent;
import com.neueda.leap.entity.OrderStatusHistory;
import com.neueda.leap.enums.OrderStatus;
import com.neueda.leap.repo.OrderStatusHistoryRepo;
import lombok.AllArgsConstructor;
import org.springframework.stereotype.Service;

import java.time.Instant;
import java.util.Collection;
import java.util.HashMap;
import java.util.List;
import java.util.Map;
import java.util.UUID;

@Service
@AllArgsConstructor
public class OrderStatusHistoryService {
    private final OrderStatusHistoryRepo historyRepo;

    public void recordOrderStatus(UUID orderId, OrderStatus status) {
        historyRepo.save(new OrderStatusHistory(orderId, status, Instant.now()));
    }

    public Map<UUID, List<StatusChange>> historyByOrder(Collection<UUID> orderIds) {
        Map<UUID, List<StatusChange>> result = new HashMap<>();
        if (orderIds.isEmpty()) {
            return result;
        }
        for (OrderStatusHistory entry : historyRepo.findByOrderIdInOrderByChangedAtAsc(orderIds)) {
            result.computeIfAbsent(entry.getOrderId(), k -> new java.util.ArrayList<>())
                    .add(new StatusChange(entry.getStatus(), entry.getChangedAt()));
        }
        return result;
    }

    public List<OrderEvent> attachHistory(List<OrderEvent> events) {
        Map<UUID, List<StatusChange>> history = historyByOrder(events.stream()
                .map(OrderEvent::getOrderId).filter(java.util.Objects::nonNull).toList());
        for (OrderEvent event : events) {
            event.setStatusHistory(history.get(event.getOrderId()));
        }
        return events;
    }
}
