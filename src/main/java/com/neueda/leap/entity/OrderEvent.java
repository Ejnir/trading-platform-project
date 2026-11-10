package com.neueda.leap.entity;

import com.neueda.leap.enums.OrderStatus;
import com.neueda.leap.enums.Side;

import jakarta.persistence.*;
import lombok.Data;
import lombok.NoArgsConstructor;

import java.math.BigDecimal;
import java.time.Instant;
import java.util.UUID;

@Data
@NoArgsConstructor
@Entity
@Table(name = "order_events")
public class OrderEvent {
    @Id
    @GeneratedValue(strategy = GenerationType.UUID)
    private UUID eventId;
    private UUID orderId;
    private Instant tradeDate;
    private Instant settlementDate;
    @Enumerated(EnumType.STRING)
    private OrderStatus status;
    private BigDecimal amount;
    @Enumerated(EnumType.STRING)
    private Side side;
    private int quantity;
    private UUID instrumentId;

    public OrderEvent(UUID orderId, Instant tradeDate, OrderStatus status, Side side, int quantity, UUID instrumentId) {
        this.orderId = orderId;
        this.tradeDate = tradeDate;
        this.settlementDate = Instant.now();
        this.status = status;
        // TODO: Get market price and calculate based on quantity
        this.amount = new BigDecimal("67.67");
        this.side = side;
        this.quantity = quantity;
        this.instrumentId = instrumentId;
    }
}
