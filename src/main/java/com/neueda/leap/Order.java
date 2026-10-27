package com.neueda.leap;

import java.math.BigInteger;
import java.util.UUID;

public class Order {

    /** Order ID */
    private final UUID orderId;
    /** Account ID that placed the order */
    private final BigInteger accountId;
    /** Stock symbol (PK for market prices) */
    private final String symbol;
    /** Side (BUY or SELL) */
    private final String side;
    /** Quantity */
    private final int quantity;
    /** Status (SUBMITTED, ACCEPTED, FILLED, REJECTED) */
    private final String status;
    /** Idempotency Key */
    private final UUID idempotencyKey;

    public Order(UUID orderId, BigInteger accountId, String symbol, String side, int quantity, String status, UUID idempotencyKey) {
        this.orderId = orderId;
        this.accountId = accountId;
        this.symbol = symbol;
        this.side = side;
        this.quantity = quantity;
        this.status = status;
        this.idempotencyKey = idempotencyKey;
    }

}
