package com.neueda.leap.DTOs;

import com.neueda.leap.entity.Holding;
import com.neueda.leap.enums.AssetClass;

import java.math.BigDecimal;
import java.util.UUID;

public record HoldingResponse (
    UUID holdingId,
    UUID instrumentId,
    UUID marketId,
    String instrumentSymbol,
    String exchangeName,
    String companyName,
    AssetClass assetClass,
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
                holding.getInstrument().getCompany() == null ? null : holding.getInstrument().getCompany().getName(),
                holding.getInstrument().getAssetClass(),
                holding.getAccount().getAccountName(),
                holding.getQuantity(),
                holding.getAverageCost()
        );
    }
}
