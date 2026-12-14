package com.neueda.leap.entity;

import java.util.List;
import java.util.UUID;

import com.fasterxml.jackson.annotation.JsonIgnore;
import com.neueda.leap.enums.AssetClass;
import com.neueda.leap.enums.Currency;

import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.EnumType;
import jakarta.persistence.Enumerated;
import jakarta.persistence.GeneratedValue;
import jakarta.persistence.GenerationType;
import jakarta.persistence.Id;
import jakarta.persistence.JoinColumn;
import jakarta.persistence.ManyToOne;
import jakarta.persistence.OneToMany;
import jakarta.persistence.Table;
import lombok.Data;
import lombok.Getter;
import lombok.Setter;

@Data
@Entity 
@Getter 
@Table(name = "instruments")
public class Instrument {
    @Id 
    @GeneratedValue(strategy = GenerationType.UUID)
    private UUID instrumentId;
    
    @Setter 
    @Column(nullable = false)
    private String symbol;

    @Setter 
    @Column(name = "asset_class", nullable = false)
    @Enumerated(EnumType.STRING)
    private AssetClass assetClass;
    
    @Setter 
    @ManyToOne
    @JoinColumn(name = "company_id")
    @JsonIgnore
    private Company company;

    @Setter 
    @ManyToOne 
    @JoinColumn(name = "exchange_id", nullable = false)
    private StockExchange exchange;

    @Setter 
    @Column(name = "currency", nullable = false)
    @Enumerated(EnumType.STRING)
    private Currency currency;
    
    @Setter 
    @Column(nullable = false)
    private boolean tradable;

    @Setter
    @OneToMany(mappedBy = "instrument") 
    private List<Holding> holdings;

    @Setter 
    @OneToMany(mappedBy = "instrument")
    private List<Order> orders;

    @Setter 
    @OneToMany(mappedBy = "instrument")
    private List<OrderEvent> orderEvents;

    @Setter 
    @OneToMany(mappedBy = "instrument")
    private List<MarketPrice> marketPrices;
}
