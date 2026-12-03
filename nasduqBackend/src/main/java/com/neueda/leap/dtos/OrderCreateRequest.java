package com.neueda.leap.dtos;

import com.neueda.leap.enums.Side;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Positive;

import java.util.UUID;

public record OrderCreateRequest(
        @NotNull UUID instrumentId,
        @NotNull Side side,
        @Positive int quantity
) {
}
