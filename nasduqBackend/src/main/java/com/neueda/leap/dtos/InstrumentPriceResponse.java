package com.neueda.leap.dtos;

import java.math.BigDecimal;
import java.time.Instant;

public record InstrumentPriceResponse(
        BigDecimal price,
        String currency,
        Instant asOf
) {
}