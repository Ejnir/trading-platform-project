package com.neueda.leap.dtos;

import java.math.BigDecimal;

public record MarketSnapshotResponse(String symbol, String currency, BigDecimal price, BigDecimal changePercent) {
}
