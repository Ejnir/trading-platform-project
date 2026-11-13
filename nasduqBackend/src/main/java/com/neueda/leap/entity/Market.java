package com.neueda.leap.entity;

import java.util.List;
import java.util.UUID;

import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.GeneratedValue;
import jakarta.persistence.GenerationType;
import jakarta.persistence.Id;
import jakarta.persistence.JoinColumn;
import jakarta.persistence.OneToMany;
import jakarta.persistence.Table;
import jakarta.validation.constraints.NotNull;
import lombok.Getter;
import lombok.Setter;

@Entity
@Getter  
@Table(name = "markets")
public class Market {
    @Id 
    @GeneratedValue(strategy = GenerationType.UUID)
    private UUID marketId;

    @Setter 
    @Column(nullable = false)
    private String marketSymbol;

    @Setter 
    @OneToMany(mappedBy = "market") 
    private List<Company> company;

    @Setter 
    @OneToMany(mappedBy = "market")
    private List<StockExchange> stockExchanges;

    @Setter 
    @OneToMany(mappedBy = "market")
    private List<Instrument> instruments;
}
