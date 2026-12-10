package com.neueda.leap.service;

import org.apache.kafka.clients.consumer.ConsumerRecord;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;

import java.util.UUID;

import static org.junit.jupiter.api.Assertions.assertThrows;
import static org.mockito.Mockito.doThrow;
import static org.mockito.Mockito.verify;

@ExtendWith(MockitoExtension.class)
class OrderProcessorTest {
    @Mock
    private OrderService orderService;

    private ConsumerRecord<String, String> recordFor(UUID id) {
        return new ConsumerRecord<>("order-submitted", 0, 0L, id.toString(), id.toString());
    }

    @Test
    void processesOrderFromEvent() throws InterruptedException {
        OrderProcessor processor = new OrderProcessor(orderService, 0);
        UUID id = new UUID(1, 1);

        processor.onOrderSubmitted(recordFor(id));

        verify(orderService).processOrder(id);
    }

    @Test
    void failurePropagatesSoTheEventIsRetried() {
        OrderProcessor processor = new OrderProcessor(orderService, 0);
        UUID id = new UUID(2, 2);
        doThrow(new IllegalStateException("price feed down")).when(orderService).processOrder(id);

        assertThrows(IllegalStateException.class, () -> processor.onOrderSubmitted(recordFor(id)));
    }
}
