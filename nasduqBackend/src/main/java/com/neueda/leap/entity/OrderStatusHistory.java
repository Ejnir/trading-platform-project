package com.neueda.leap.entity;

import com.neueda.leap.enums.OrderStatus;
import jakarta.persistence.*;
import lombok.Getter;
import lombok.NoArgsConstructor;

import java.time.Instant;
import java.util.UUID;

// order_id is not a foreign key: the orders row is deleted once the order is final.
@Getter
@Entity
@NoArgsConstructor
@Table(name = "order_status_history")
public class OrderStatusHistory {
    @Id
    @GeneratedValue(strategy = GenerationType.UUID)
    private UUID historyId;

    @Column(nullable = false)
    private UUID orderId;

    @Enumerated(EnumType.STRING)
    @Column(nullable = false)
    private OrderStatus status;

    @Column(nullable = false)
    private Instant changedAt;

    public OrderStatusHistory(UUID orderId, OrderStatus status, Instant changedAt) {
        this.orderId = orderId;
        this.status = status;
        this.changedAt = changedAt;
    }
}
