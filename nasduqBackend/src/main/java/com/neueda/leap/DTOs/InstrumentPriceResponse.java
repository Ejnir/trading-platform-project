package com.neueda.leap.DTOs;

import java.math.BigDecimal;
import java.time.Instant;

public record InstrumentPriceResponse(
        BigDecimal price,
        String currency,
        Instant asOf
) {
}