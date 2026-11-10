package com.neueda.leap.entity;

import com.neueda.leap.enums.OrderStatus;
import com.neueda.leap.enums.Side;

import jakarta.annotation.Generated;
import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.EnumType;
import jakarta.persistence.Enumerated;
import jakarta.persistence.GeneratedValue;
import jakarta.persistence.GenerationType;
import jakarta.persistence.Id;
import jakarta.persistence.JoinColumn;
import jakarta.persistence.ManyToOne;
import jakarta.persistence.OneToOne;
import jakarta.persistence.Table;
import lombok.Getter;
import lombok.Setter;
import lombok.Data;
import lombok.NoArgsConstructor;

import java.math.BigDecimal;
import java.time.Instant;
import java.util.UUID;

@Getter
@Entity
@Table(name = "order_events")
@Data
@NoArgsConstructor
public class OrderEvent {
    @Id
    @GeneratedValue(strategy = GenerationType.UUID)
    private UUID eventId;

    @Setter
    @OneToOne
    @JoinColumn(name = "order_id", nullable = false)
    private Order order;

    @Setter
    @Column(nullable = false)
    private Instant tradeDate;

    @Setter
    private Instant settlementDate;

    @Setter
    @Column(nullable = false)
    @Enumerated(EnumType.STRING)
    private OrderStatus status;

    @Setter
    @Column(nullable = false)
    private BigDecimal amount;

    @Setter
    @Column(nullable = false)
    @Enumerated(EnumType.STRING)
    private Side side;

    @Setter
    @Column(nullable = false)
    private int quantity;

    @Setter
    @ManyToOne
    @JoinColumn(name = "instrument_id", nullable = false)
    private Instrument instrument;

    public OrderEvent(UUID orderId, Instant tradeDate, OrderStatus status, Side side, int quantity, Instrument instrument) {
        this.orderId = orderId;
        this.tradeDate = tradeDate;
        this.settlementDate = Instant.now();
        this.status = status;
        // TODO: Get market price and calculate based on quantity
        this.amount = new BigDecimal("67.67");
        this.side = side;
        this.quantity = quantity;
        this.instrument = instrument;
    }
}
