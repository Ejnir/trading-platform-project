package com.neueda.leap.service;

import org.apache.kafka.clients.consumer.ConsumerRecord;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.kafka.annotation.KafkaListener;
import org.springframework.stereotype.Component;

import java.time.Duration;
import java.time.Instant;
import java.util.UUID;

// Validates submitted orders once the (artificial) validation delay has elapsed since the event was published.
@Component
public class OrderProcessor {
    private final OrderService orderService;
    private final Duration validationDelay;

    public OrderProcessor(OrderService orderService,
                          @Value("${order.validation.delay-seconds:30}") long delaySeconds) {
        this.orderService = orderService;
        this.validationDelay = Duration.ofSeconds(delaySeconds);
    }

    @KafkaListener(topics = "${order.submitted.topic:order-submitted}", groupId = "order-processor")
    public void onOrderSubmitted(ConsumerRecord<String, String> record) throws InterruptedException {
        Duration remaining = Duration.between(Instant.now(), Instant.ofEpochMilli(record.timestamp()).plus(validationDelay));
        if (remaining.isPositive()) {
            Thread.sleep(remaining.toMillis());
        }
        // A failure propagates so the error handler retries it, e.g. when the price feed is down
        orderService.processOrder(UUID.fromString(record.value()));
    }
}
