package com.neueda.leap.DTOs;

import com.neueda.leap.enums.OrderStatus;

import java.time.Instant;

public record StatusChange(OrderStatus status, Instant changedAt) {
}
