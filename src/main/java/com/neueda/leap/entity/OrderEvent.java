package com.neueda.leap.entity;

import com.neueda.leap.enums.OrderStatus;

import java.math.BigDecimal;
import java.time.Instant;
import java.util.UUID;

public class OrderEvent {
    private UUID eventId;
    private Instant tradeDate;
    private Instant settlementDate;
    private OrderStatus status;
    private UUID accountId;
    private String symbol;
    private int quantity;
}
