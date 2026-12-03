package com.neueda.leap.service;

import com.neueda.leap.entity.Order;
import com.neueda.leap.enums.OrderStatus;
import com.neueda.leap.repo.OrderRepo;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.ArgumentCaptor;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;
import org.springframework.test.util.ReflectionTestUtils;

import java.time.Duration;
import java.time.Instant;
import java.util.List;
import java.util.UUID;

import static org.junit.jupiter.api.Assertions.assertTrue;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.ArgumentMatchers.eq;
import static org.mockito.Mockito.doThrow;
import static org.mockito.Mockito.verify;
import static org.mockito.Mockito.when;

@ExtendWith(MockitoExtension.class)
class OrderProcessorTest {
    @Mock
    private OrderRepo orderRepo;
    @Mock
    private OrderService orderService;

    private Order orderWithId(UUID id) {
        Order order = new Order();
        ReflectionTestUtils.setField(order, "orderId", id);
        return order;
    }

    @Test
    void onlyPicksUpOrdersOlderThanTheValidationDelay() {
        OrderProcessor processor = new OrderProcessor(orderRepo, orderService, 30);
        Instant before = Instant.now();
        when(orderRepo.findByStatusAndTradeDateBefore(eq(OrderStatus.SUBMITTED), any())).thenReturn(List.of());

        processor.processDueOrders();

        ArgumentCaptor<Instant> cutoff = ArgumentCaptor.forClass(Instant.class);
        verify(orderRepo).findByStatusAndTradeDateBefore(eq(OrderStatus.SUBMITTED), cutoff.capture());
        Duration age = Duration.between(cutoff.getValue(), before);
        assertTrue(age.compareTo(Duration.ofSeconds(29)) >= 0 && age.compareTo(Duration.ofSeconds(35)) <= 0);
    }

    @Test
    void failureOnOneOrderDoesNotStopTheOthers() {
        OrderProcessor processor = new OrderProcessor(orderRepo, orderService, 30);
        UUID first = new UUID(1, 1);
        UUID second = new UUID(2, 2);
        when(orderRepo.findByStatusAndTradeDateBefore(eq(OrderStatus.SUBMITTED), any()))
                .thenReturn(List.of(orderWithId(first), orderWithId(second)));
        doThrow(new IllegalStateException("price feed down")).when(orderService).processOrder(first);

        processor.processDueOrders();

        verify(orderService).processOrder(second);
    }
}
