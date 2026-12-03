package com.neueda.leap.DTOs;

import java.math.BigDecimal;

public record MarketSnapshotResponse(String symbol, String currency, BigDecimal price, BigDecimal changePercent) {
}
