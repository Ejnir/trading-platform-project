package com.neueda.leap.entity;

import java.math.BigDecimal;
import java.time.Instant;
import java.util.UUID;


public class MarketPrice {
    private UUID instrumentId;
    private Instant priceDate;
    private BigDecimal closePrice;
}
