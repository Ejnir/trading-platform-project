package com.neueda.leap.DTOs;

import com.neueda.leap.enums.OrderStatus;
import com.neueda.leap.enums.Side;

import java.math.BigInteger;
import java.util.Objects;
import java.util.UUID;

public class OrderDTO {

    /** Order ID */
    private final UUID orderId;
    /** User ID that placed the order */
    private final BigInteger userId;
    /** Instrument (PK for market prices) */
    private final InstrumentDTO instrument;
    /** Side (BUY or SELL) */
    private final Side side;
    /** Quantity */
    private final int quantity;
    /** Status (SUBMITTED, ACCEPTED, FILLED, REJECTED) */
    private final OrderStatus status;
    /** Idempotency Key */
    private final UUID idempotencyKey;

    public OrderDTO(UUID orderId, BigInteger userId, InstrumentDTO instrument, Side side, int quantity, OrderStatus status, UUID idempotencyKey) {
        this.orderId = orderId;
        this.userId = userId;
        this.instrument = instrument;
        this.side = side;
        this.quantity = quantity;
        this.status = status;
        this.idempotencyKey = idempotencyKey;
    }

    public UUID getOrderId() {
        return orderId;
    }

    public BigInteger getUserId() {
        return userId;
    }

    public InstrumentDTO getInstrument() {
        return instrument;
    }

    public Side getSide() {
        return side;
    }

    public int getQuantity() {
        return quantity;
    }

    public OrderStatus getStatus() {
        return status;
    }

    public UUID getIdempotencyKey() {
        return idempotencyKey;
    }

    @Override
    public boolean equals(Object o) {
        if (!(o instanceof OrderDTO orderDTO)) return false;
        return getQuantity() == orderDTO.getQuantity() && Objects.equals(getOrderId(), orderDTO.getOrderId()) && Objects.equals(getUserId(), orderDTO.getUserId()) && Objects.equals(getInstrument(), orderDTO.getInstrument()) && getSide() == orderDTO.getSide() && getStatus() == orderDTO.getStatus() && Objects.equals(getIdempotencyKey(), orderDTO.getIdempotencyKey());
    }

    @Override
    public int hashCode() {
        return Objects.hash(getOrderId(), getUserId(), getInstrument(), getSide(), getQuantity(), getStatus(), getIdempotencyKey());
    }


}
