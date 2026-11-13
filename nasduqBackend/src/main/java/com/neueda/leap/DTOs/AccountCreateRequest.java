package com.neueda.leap.DTOs;

import com.neueda.leap.enums.AccountType;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Size;

public record AccountCreateRequest(
        @NotBlank @Size(max = 255) String accountName,
        @NotNull AccountType role
) {
}
