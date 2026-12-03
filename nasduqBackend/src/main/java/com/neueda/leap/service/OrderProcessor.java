package com.neueda.leap.service;

import com.neueda.leap.entity.Order;
import com.neueda.leap.enums.OrderStatus;
import com.neueda.leap.repo.OrderRepo;
import lombok.extern.slf4j.Slf4j;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.scheduling.annotation.Scheduled;
import org.springframework.stereotype.Component;

import java.time.Duration;
import java.time.Instant;

// Validates submitted orders once the (artificial) validation delay has elapsed.
@Slf4j
@Component
public class OrderProcessor {
    private final OrderRepo orderRepo;
    private final OrderService orderService;
    private final Duration validationDelay;

    public OrderProcessor(OrderRepo orderRepo, OrderService orderService,
                          @Value("${order.validation.delay-seconds:30}") long delaySeconds) {
        this.orderRepo = orderRepo;
        this.orderService = orderService;
        this.validationDelay = Duration.ofSeconds(delaySeconds);
    }

    @Scheduled(fixedDelayString = "${order.validation.poll-millis:1000}")
    public void processDueOrders() {
        Instant cutoff = Instant.now().minus(validationDelay);
        for (Order order : orderRepo.findByStatusAndTradeDateBefore(OrderStatus.SUBMITTED, cutoff)) {
            try {
                orderService.processOrder(order.getOrderId());
            } catch (RuntimeException e) {
                // Left submitted so it is retried on the next pass, e.g. when the price feed is down
                log.warn("Could not process order {}: {}", order.getOrderId(), e.getMessage());
            }
        }
    }
}
