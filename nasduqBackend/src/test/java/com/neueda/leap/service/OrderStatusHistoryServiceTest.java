package com.neueda.leap.service;

import com.neueda.leap.dtos.StatusChange;
import com.neueda.leap.entity.OrderStatusHistory;
import com.neueda.leap.enums.OrderStatus;
import com.neueda.leap.repo.OrderStatusHistoryRepo;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.ArgumentCaptor;
import org.mockito.InjectMocks;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;

import java.time.Instant;
import java.util.List;
import java.util.Map;
import java.util.UUID;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertTrue;
import static org.mockito.Mockito.never;
import static org.mockito.Mockito.verify;
import static org.mockito.Mockito.when;

@ExtendWith(MockitoExtension.class)
class OrderStatusHistoryServiceTest {
    private final UUID orderId = new UUID(1, 2);

    @Mock
    private OrderStatusHistoryRepo repo;
    @InjectMocks
    private OrderStatusHistoryService service;

    @Test
    void recordsStatusWithTimestamp() {
        Instant before = Instant.now();
        service.recordOrderStatus(orderId, OrderStatus.SUBMITTED);

        ArgumentCaptor<OrderStatusHistory> captor = ArgumentCaptor.forClass(OrderStatusHistory.class);
        verify(repo).save(captor.capture());
        assertEquals(orderId, captor.getValue().getOrderId());
        assertEquals(OrderStatus.SUBMITTED, captor.getValue().getStatus());
        assertTrue(!captor.getValue().getChangedAt().isBefore(before));
    }

    @Test
    void groupsHistoryByOrderInChronologicalOrder() {
        Instant t1 = Instant.parse("2026-01-01T00:00:00Z");
        Instant t2 = Instant.parse("2026-01-01T00:00:30Z");
        when(repo.findByOrderIdInOrderByChangedAtAsc(List.of(orderId))).thenReturn(List.of(
                new OrderStatusHistory(orderId, OrderStatus.SUBMITTED, t1),
                new OrderStatusHistory(orderId, OrderStatus.USER_CANCELLED, t2)));

        Map<UUID, List<StatusChange>> result = service.historyByOrder(List.of(orderId));

        assertEquals(List.of(new StatusChange(OrderStatus.SUBMITTED, t1),
                new StatusChange(OrderStatus.USER_CANCELLED, t2)), result.get(orderId));
    }

    @Test
    void skipsQueryWhenThereAreNoOrders() {
        assertTrue(service.historyByOrder(List.of()).isEmpty());
        verify(repo, never()).findByOrderIdInOrderByChangedAtAsc(List.of());
    }
}
