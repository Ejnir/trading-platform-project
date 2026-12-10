package com.neueda.leap.service;

import lombok.extern.slf4j.Slf4j;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.kafka.core.KafkaTemplate;
import org.springframework.stereotype.Component;
import org.springframework.transaction.support.TransactionSynchronization;
import org.springframework.transaction.support.TransactionSynchronizationManager;

import java.util.UUID;

// Publishes an order-submitted event once the placing transaction has committed.
@Slf4j
@Component
public class OrderSubmittedPublisher {
    private final KafkaTemplate<String, String> kafkaTemplate;
    private final String topic;

    public OrderSubmittedPublisher(KafkaTemplate<String, String> kafkaTemplate,
                                   @Value("${order.submitted.topic:order-submitted}") String topic) {
        this.kafkaTemplate = kafkaTemplate;
        this.topic = topic;
    }

    public void publish(UUID orderId) {
        if (TransactionSynchronizationManager.isSynchronizationActive()) {
            TransactionSynchronizationManager.registerSynchronization(new TransactionSynchronization() {
                @Override
                public void afterCommit() {
                    send(orderId);
                }
            });
        } else {
            send(orderId);
        }
    }

    private void send(UUID orderId) {
        String id = orderId.toString();
        kafkaTemplate.send(topic, id, id).whenComplete((result, ex) -> {
            if (ex != null) {
                log.error("Could not publish order-submitted event for {}", id, ex);
            }
        });
    }
}
