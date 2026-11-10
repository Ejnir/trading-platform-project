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

import java.math.BigDecimal;
import java.time.Instant;
import java.util.UUID;

@Getter 
@Entity    
@Table(name = "order_events")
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
}
