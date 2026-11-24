package com.neueda.leap.DTOs;

import com.neueda.leap.entity.Order;
import com.neueda.leap.enums.OrderStatus;
import com.neueda.leap.enums.Side;

import java.math.BigDecimal;
import java.time.Instant;
import java.util.UUID;

public record OrderResponse(
        UUID orderId,
        UUID accountId,
        UUID instrumentId,
        String instrumentSymbol,
        Side side,
        int quantity,
        OrderStatus status,
        Instant tradeDate,
        BigDecimal price
) {
    public static OrderResponse from(Order order) {
        return from(order, null);
    }

    public static OrderResponse from(Order order, BigDecimal price) {
        return new OrderResponse(
                order.getOrderId(),
                order.getAccount().getAccountId(),
                order.getInstrument().getInstrumentId(),
                order.getInstrument().getSymbol(),
                order.getSide(),
                order.getQuantity(),
                order.getStatus(),
                order.getTradeDate(),
                price
        );
    }
}
