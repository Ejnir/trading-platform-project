package com.neueda.leap.entity;

import java.math.BigDecimal;

import java.util.UUID;

public class Holding {
    private UUID accountId;
    private Holding holding;
    private int quantity;
    private BigDecimal averageCost;
}
