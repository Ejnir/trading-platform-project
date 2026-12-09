package com.neueda.leap.entity;

import java.util.UUID;
import java.time.Instant;

import jakarta.persistence.Column;
import jakarta.persistence.Entity;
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

@Getter 
@Entity 
@Table(name = "cash_movements")
public class CashMovement {
    @Id 
    @GeneratedValue(strategy = GenerationType.UUID)
    private UUID movementId;

    @Setter
    @ManyToOne 
    @JoinColumn(name = "account_id", nullable = false)
    private Account account;

    @Setter 
    @Column(nullable = false)
    private String movementType;

    @Setter 
    @Column(nullable = false)
    private BigDecimal amount;

    @Setter
    @Column(name = "occurred_at")
    private Instant occurredAt;

    @Setter 
    @OneToOne 
    @JoinColumn(name = "order_event_id", unique = true)
    private OrderEvent orderEvent;
}
