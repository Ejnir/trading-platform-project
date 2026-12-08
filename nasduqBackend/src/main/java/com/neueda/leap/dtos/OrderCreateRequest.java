package com.neueda.leap.dtos;

import com.neueda.leap.enums.Currency;
import com.neueda.leap.enums.Side;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Positive;

import java.util.UUID;

public record OrderCreateRequest(
        @NotNull UUID instrumentId,
        @NotNull Side side,
        @Positive int quantity,
        // BUY: currency to convert a cash shortfall from. SELL: currency to receive proceeds in. Null: no conversion.
        Currency settlementCurrency
) {
}
