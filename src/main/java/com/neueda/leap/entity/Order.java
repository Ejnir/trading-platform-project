package com.neueda.leap.entity;

import com.neueda.leap.enums.OrderStatus;
import com.neueda.leap.enums.Side;

import java.util.UUID;

public class Order {
    private UUID orderId;
    private UUID accountId;
    private String symbol;
    private Side side;
    private int quantity;
    private OrderStatus status;
    private UUID idempotencyKey;
}
