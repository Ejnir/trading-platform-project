package com.neueda.leap.entity;

import com.neueda.leap.enums.OrderStatus;
import com.neueda.leap.enums.Side;

import java.math.BigDecimal;
import java.time.Instant;
import java.util.UUID;


public class OrderEvent {
    private UUID eventId;
    private UUID orderId;
    private Instant tradeDate;
    private Instant settlementDate;
    private OrderStatus status;
    private BigDecimal amount;
    private Side side;
    private int quantity;
    private UUID instrumentId;
}
