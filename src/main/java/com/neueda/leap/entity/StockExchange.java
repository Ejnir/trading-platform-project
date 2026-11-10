package com.neueda.leap.entity;

import com.neueda.leap.enums.Currency;
import com.neueda.leap.enums.Region;

import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.EnumType;
import jakarta.persistence.Enumerated;
import jakarta.persistence.GeneratedValue;
import jakarta.persistence.GenerationType;
import jakarta.persistence.Id;
import jakarta.persistence.JoinColumn;
import jakarta.persistence.ManyToOne;
import jakarta.persistence.Table;
import lombok.Getter;
import lombok.Setter;

import java.util.UUID;

@Getter 
@Entity 
@Table(name = "stock_exchanges")
public class StockExchange {
    @Id 
    @GeneratedValue(strategy = GenerationType.UUID)
    private UUID exchangeId;

    @Setter 
    @ManyToOne 
    @JoinColumn(name = "market_id", nullable = false)
    private Market market;

    @Setter 
    @Column(nullable = false)
    private String name;

    @Setter 
    @Column(nullable = false)
    @Enumerated(EnumType.STRING)
    private Region region;

    @Setter 
    @Column(nullable = false)
    @Enumerated(EnumType.STRING)
    private Currency currency;   

}
