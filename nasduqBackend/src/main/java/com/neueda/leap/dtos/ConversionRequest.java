package com.neueda.leap.dtos;

import com.neueda.leap.enums.Currency;
import jakarta.validation.constraints.DecimalMin;
import jakarta.validation.constraints.Digits;
import jakarta.validation.constraints.NotNull;

import java.math.BigDecimal;

// amount is in the `from` currency
public record ConversionRequest(
        @NotNull Currency from,
        @NotNull Currency to,
        @NotNull @DecimalMin("0.01") @Digits(integer = 12, fraction = 2) BigDecimal amount
) {
}
