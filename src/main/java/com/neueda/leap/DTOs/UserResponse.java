package com.neueda.leap.DTOs;

import com.neueda.leap.entity.User;

import java.util.UUID;

public record UserResponse(UUID userId, String username, String email) {
    public static UserResponse from(User user) {
        return new UserResponse(user.getUserId(), user.getUsername(), user.getEmail());
    }
}
