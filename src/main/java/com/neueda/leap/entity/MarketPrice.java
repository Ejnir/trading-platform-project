package com.neueda.leap.entity;

import java.math.BigDecimal;

import jakarta.persistence.Column;
import jakarta.persistence.EmbeddedId;
import jakarta.persistence.Entity;
import jakarta.persistence.JoinColumn;
import jakarta.persistence.ManyToOne;
import jakarta.persistence.MapsId;
import jakarta.persistence.Table;
import lombok.Getter;
import lombok.Setter;

@Getter 
@Entity 
@Table(name = "market_prices")
public class MarketPrice {

    @EmbeddedId 
    private MarketPriceId id;

    @ManyToOne 
    @MapsId("instrumentId")
    @JoinColumn(name = "instrument_id", nullable = false)
    private Instrument instrument;

    @Setter 
    private BigDecimal closePrice;

}
