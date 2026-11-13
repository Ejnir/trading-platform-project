package com.neueda.leap.DTOs;

import jakarta.validation.constraints.Email;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.Size;

public record UserCreateRequest(
        @NotBlank @Size(min = 8, max = 20) String username,
        @NotBlank @Size(min = 8, max = 128) String password,
        @NotBlank @Email String email
) {
}
