package com.neueda.leap.entity;

import java.util.UUID;

public class CashMovement {
    private UUID movementId;
    private UUID accountId;
    private String movementType;
    private double amount;
    private UUID orderId;
}
