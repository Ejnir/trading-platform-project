package com.neueda.leap.service;

import com.neueda.leap.entity.OrderEvent;
import com.neueda.leap.repo.OrderEventRepo;
import com.neueda.leap.repo.OrderStatusHistoryRepo;
import com.neueda.leap.entity.OrderStatusHistory;
import com.neueda.leap.enums.OrderStatus;
import java.time.Instant;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;

import java.util.List;
import java.util.UUID;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.mockito.Mockito.when;

@ExtendWith(MockitoExtension.class)
class OrderEventServiceTest {

    private final UUID accountId = new UUID(7, 6);

    @Mock
    private OrderEventRepo orderEventRepo;
    @Mock
    private OrderStatusHistoryRepo historyRepo;

    private List<OrderEvent> events;
    private OrderEventService orderEventService;

    @BeforeEach
    void setUp() {
        events = List.of(new OrderEvent(), new OrderEvent());
        orderEventService = new OrderEventService(orderEventRepo, new OrderStatusHistoryService(historyRepo));
    }

    @Test
    void testGetAllOrderEvents() {
        when(orderEventRepo.findAll()).thenReturn(events);

        assertEquals(events, orderEventService.getAllOrderEvents());
    }

    @Test
    void testGetOrderEventsByAccountId() {
        when(orderEventRepo.findByAccountAccountIdOrderByTradeDateDesc(accountId)).thenReturn(events);

        assertEquals(events, orderEventService.getOrderEventsByAccountId(accountId));
    }

    @Test
    void testEventsCarryStatusHistory() {
        UUID orderId = new UUID(1, 2);
        Instant submitted = Instant.parse("2026-01-01T00:00:00Z");
        Instant filled = Instant.parse("2026-01-01T00:00:30Z");
        OrderEvent event = new OrderEvent();
        event.setOrderId(orderId);
        when(orderEventRepo.findByAccountAccountIdOrderByTradeDateDesc(accountId)).thenReturn(List.of(event));
        when(historyRepo.findByOrderIdInOrderByChangedAtAsc(List.of(orderId))).thenReturn(List.of(
                new OrderStatusHistory(orderId, OrderStatus.SUBMITTED, submitted),
                new OrderStatusHistory(orderId, OrderStatus.FILLED, filled)));

        OrderEvent result = orderEventService.getOrderEventsByAccountId(accountId).get(0);

        assertEquals(2, result.getStatusHistory().size());
        assertEquals(OrderStatus.SUBMITTED, result.getStatusHistory().get(0).status());
        assertEquals(filled, result.getStatusHistory().get(1).changedAt());
    }

    @Test
    void testLegacyEventsWithoutOrderIdHaveNoHistory() {
        when(orderEventRepo.findByAccountAccountIdOrderByTradeDateDesc(accountId)).thenReturn(events);

        assertEquals(null, orderEventService.getOrderEventsByAccountId(accountId).get(0).getStatusHistory());
    }
}
