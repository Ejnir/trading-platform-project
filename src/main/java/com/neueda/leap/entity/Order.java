package com.neueda.leap.entity;

import com.neueda.leap.enums.OrderStatus;
import com.neueda.leap.enums.Side;
import jakarta.persistence.*;
import lombok.Data;
import lombok.Getter;
import lombok.Setter;

import java.util.UUID;

@Data
@Entity
@Table(name = "orders")
public class Order {
    @Id
    @Getter
    @GeneratedValue(strategy = GenerationType.UUID)
    private UUID orderId;
    @Getter
    private UUID accountId;
    @Getter
    @Enumerated(EnumType.STRING)
    private Side side;
    @Getter
    private int quantity;
    @Getter 
    private UUID instrumentId;
    @Enumerated(EnumType.STRING)
    @Getter
    @Setter
    private OrderStatus status = OrderStatus.SUBMITTED;
}
