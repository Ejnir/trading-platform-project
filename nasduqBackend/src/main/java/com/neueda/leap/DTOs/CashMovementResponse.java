package com.neueda.leap.DTOs;

import com.neueda.leap.entity.CashMovement;

import java.math.BigDecimal;
import java.time.Instant;
import java.util.UUID;

public record CashMovementResponse(
        UUID movementId,
        String movementType,
        BigDecimal amount,
        Instant occurredAt,
        UUID orderEventId
) {
    public static CashMovementResponse from(CashMovement movement) {
        return new CashMovementResponse(
                movement.getMovementId(),
                movement.getMovementType(),
                movement.getAmount(),
                movement.getOccurredAt(),
                movement.getOrderEvent() == null ? null : movement.getOrderEvent().getEventId()
        );
    }
}