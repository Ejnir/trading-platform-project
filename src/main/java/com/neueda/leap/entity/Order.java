package com.neueda.leap.entity;

import com.neueda.leap.enums.OrderStatus;
import com.neueda.leap.enums.Side;
import jakarta.persistence.Entity;
import jakarta.persistence.EnumType;
import jakarta.persistence.Enumerated;
import jakarta.persistence.Id;
import jakarta.persistence.Table;
import lombok.Data;

import java.util.UUID;

@Data
@Entity
@Table(name = "orders")
public class Order {
    @Id
    private UUID orderId;
    private UUID accountId;
    private String symbol;
    @Enumerated(EnumType.STRING)
    private Side side;
    private int quantity;
    @Enumerated(EnumType.STRING)
    private OrderStatus status;
    private UUID idempotencyKey;
}
