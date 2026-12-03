package com.neueda.leap.dtos;

import com.neueda.leap.entity.Holding;

import java.math.BigDecimal;
import java.util.UUID;

public record HoldingResponse (
    UUID holdingId,
    UUID instrumentId,
    UUID marketId,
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
                holding.getInstrument().getExchange().getMarket().getMarketId(),
                holding.getInstrument().getSymbol(),
                holding.getInstrument().getExchange().getName(),
                holding.getAccount().getAccountName(),
                holding.getQuantity(),
                holding.getAverageCost()
        );
    }
}
