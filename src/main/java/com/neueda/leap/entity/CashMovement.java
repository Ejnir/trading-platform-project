package com.neueda.leap.entity;

import java.util.UUID;
import java.math.BigDecimal;

public class CashMovement {
    private UUID movementId;
    private UUID accountId;
    private String movementType;
    private BigDecimal amount;
    private UUID orderId;
}
