package com.neueda.leap.entity;

import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.GeneratedValue;
import jakarta.persistence.GenerationType;
import jakarta.persistence.Id;
import jakarta.persistence.JoinColumn;
import jakarta.persistence.ManyToOne;
import jakarta.persistence.Table;
import lombok.Getter;
import lombok.Setter;

import java.math.BigDecimal;
import java.util.UUID;

@Entity
@Getter 
@Table(name = "holdings")
public class Holding {
    @Id
    @GeneratedValue(strategy = GenerationType.UUID)
    private UUID holdingId;

    @Setter 
    @ManyToOne 
    @JoinColumn(name = "instrument_id", nullable = false)
    private Instrument instrument;

    @Setter 
    @ManyToOne 
    @JoinColumn(name = "account_id", nullable = false)
    private Account account;

    @Setter 
    @Column(nullable = false)
    private int quantity;

    @Setter 
    @Column(nullable = false)
    private BigDecimal averageCost;
}
