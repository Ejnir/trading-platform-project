package com.neueda.leap.dtos;

import com.neueda.leap.entity.Order;
import com.neueda.leap.enums.OrderStatus;
import com.neueda.leap.enums.Side;

import java.math.BigDecimal;
import java.time.Instant;
import java.util.List;
import java.util.UUID;

public record OrderResponse(
        UUID orderId,
        UUID accountId,
        String accountName,
        UUID instrumentId,
        String instrumentSymbol,
        Side side,
        int quantity,
        OrderStatus status,
        Instant tradeDate,
        BigDecimal price,
        List<StatusChange> statusHistory
) {
    public static OrderResponse from(Order order) {
        return from(order, null, List.of());
    }

    public static OrderResponse from(Order order, BigDecimal price, List<StatusChange> statusHistory) {
        return new OrderResponse(
                order.getOrderId(),
                order.getAccount().getAccountId(),
                order.getAccount().getAccountName(),
                order.getInstrument().getInstrumentId(),
                order.getInstrument().getSymbol(),
                order.getSide(),
                order.getQuantity(),
                order.getStatus(),
                order.getTradeDate(),
                price,
                statusHistory
        );
    }
}
