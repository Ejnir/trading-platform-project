package com.neueda.leap.service;

import com.neueda.leap.entity.OrderEvent;
import com.neueda.leap.repo.OrderEventRepo;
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
public class OrderEventServiceTest {

    private final UUID ACCOUNT = new UUID(7, 6);

    @Mock
    private OrderEventRepo orderEventRepo;

    private List<OrderEvent> events;
    private OrderEventService orderEventService;

    @BeforeEach
    void setUp() {
        events = List.of(new OrderEvent(), new OrderEvent());
        orderEventService = new OrderEventService(orderEventRepo);
    }

    @Test
    void testGetAllOrderEvents() {
        when(orderEventRepo.findAll()).thenReturn(events);

        assertEquals(events, orderEventService.getAllOrderEvents());
    }

    @Test
    void testGetOrderEventsByAccountId() {
        when(orderEventRepo.findByAccountAccountIdOrderByTradeDateDesc(ACCOUNT)).thenReturn(events);

        assertEquals(events, orderEventService.getOrderEventsByAccountId(ACCOUNT));
    }
}
