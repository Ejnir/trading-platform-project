package com.neueda.leap.entity;

import jakarta.persistence.Entity;
import jakarta.persistence.GeneratedValue;
import jakarta.persistence.GenerationType;
import jakarta.persistence.Id;
import jakarta.persistence.Table;
import lombok.Data;

import java.math.BigDecimal;

import java.util.UUID;

@Data
@Entity
@Table(name = "holdings")
public class Holding {
    @Id
    @GeneratedValue(strategy = GenerationType.UUID)
    private UUID holdingId;
    private UUID instrumentId;
    private UUID accountId;
    private int quantity;
    private BigDecimal averageCost;
}
