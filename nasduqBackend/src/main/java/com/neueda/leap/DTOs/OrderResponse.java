package com.neueda.leap.DTOs;

import com.neueda.leap.entity.Order;
import com.neueda.leap.enums.OrderStatus;
import com.neueda.leap.enums.Side;

import java.time.Instant;
import java.util.UUID;

public record OrderResponse(
        UUID orderId,
        UUID accountId,
        UUID instrumentId,
        Side side,
        int quantity,
        OrderStatus status,
        Instant tradeDate
) {
    public static OrderResponse from(Order order) {
        return new OrderResponse(
                order.getOrderId(),
                order.getAccount().getAccountId(),
                order.getInstrument().getInstrumentId(),
                order.getSide(),
                order.getQuantity(),
                order.getStatus(),
                order.getTradeDate()
        );
    }
}
