package com.neueda.leap.entity;

import com.fasterxml.jackson.annotation.JsonIgnore;
import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.GeneratedValue;
import jakarta.persistence.GenerationType;
import jakarta.persistence.Id;
import jakarta.persistence.JoinColumn;
import jakarta.persistence.ManyToOne;
import jakarta.persistence.Table;
import lombok.Data;
import lombok.Getter;
import lombok.Setter;

import java.math.BigDecimal;
import java.util.UUID;

@Data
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
    @JsonIgnore
    private Instrument instrument;

    @Setter 
    @ManyToOne 
    @JoinColumn(name = "account_id", nullable = false)
    @JsonIgnore
    private Account account;

    @Setter 
    @Column(nullable = false)
    private int quantity;

    @Setter 
    @Column(nullable = false)
    private BigDecimal averageCost;
}
