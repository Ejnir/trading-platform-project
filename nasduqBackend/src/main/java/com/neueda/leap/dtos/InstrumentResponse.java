package com.neueda.leap.dtos;

import com.neueda.leap.enums.AssetClass;
import com.neueda.leap.enums.Currency;

import java.math.BigDecimal;
import java.util.UUID;

public record InstrumentResponse(
        UUID instrumentId,
        String symbol,
        String exchangeName,
        String companyName,
        AssetClass assetClass,
        Currency currency,
        BigDecimal latestPrice
) {
}