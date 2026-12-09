package com.neueda.leap.dtos;

import com.neueda.leap.entity.CashMovement;
import com.neueda.leap.enums.Currency;

import java.math.BigDecimal;
import java.time.Instant;
import java.util.UUID;

public record CashMovementResponse(
        UUID movementId,
        String movementType,
        BigDecimal amount,
        Instant occurredAt,
        Currency currency,
        UUID orderEventId
) {
    public static CashMovementResponse from(CashMovement movement) {
        return new CashMovementResponse(
                movement.getMovementId(),
                movement.getMovementType(),
                movement.getAmount(),
                movement.getOccurredAt(),
                movement.getCurrency(),
                movement.getOrderEvent() == null ? null : movement.getOrderEvent().getEventId()
        );
    }
}