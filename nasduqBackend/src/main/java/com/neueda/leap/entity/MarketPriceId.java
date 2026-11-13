package com.neueda.leap.entity;

import java.io.Serializable;
import java.time.Instant;
import java.util.UUID;

import jakarta.persistence.Embeddable;
import lombok.AllArgsConstructor;
import lombok.Data;
import lombok.NoArgsConstructor;

@Embeddable 
@Data 
@NoArgsConstructor 
@AllArgsConstructor 
public class MarketPriceId implements Serializable {
    private UUID instrumentId;
    private Instant priceDate;
}
