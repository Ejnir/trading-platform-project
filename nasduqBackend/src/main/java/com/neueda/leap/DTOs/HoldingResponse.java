package com.neueda.leap.DTOs;

import com.neueda.leap.entity.Holding;

import java.math.BigDecimal;
import java.util.UUID;

public record HoldingResponse (
    UUID holdingId,
    UUID instrumentId,
    String instrumentSymbol,
    String exchangeName,
    String accountName,
    int quantity,
    BigDecimal averageCost
) {
    public static HoldingResponse from(Holding holding) {
        return new HoldingResponse(
                holding.getHoldingId(),
                holding.getInstrument().getInstrumentId(),
                holding.getInstrument().getSymbol(),
                holding.getInstrument().getExchange().getName(),
                holding.getAccount().getAccountName(),
                holding.getQuantity(),
                holding.getAverageCost()
        );
    }
}
