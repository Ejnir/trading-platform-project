package com.neueda.leap.entity;

import com.neueda.leap.enums.OrderStatus;
import com.neueda.leap.enums.Side;
import jakarta.persistence.*;
import lombok.Data;
import lombok.Getter;
import lombok.Setter;

import java.time.Instant;
import java.util.UUID;

@Data
@Entity
@Getter 
@Table(name = "orders")
public class Order {
    @Id
    @GeneratedValue(strategy = GenerationType.UUID)
    private UUID orderId;

    @Setter 
    @ManyToOne 
    @JoinColumn(name = "account_id", nullable = false)
    private Account account;

    @Setter
    @Column(nullable = false)
    @Enumerated(EnumType.STRING)
    private Side side;

    @Setter
    @Column(nullable = false)
    private int quantity;

    @Setter
    @ManyToOne 
    @JoinColumn(name = "instrument_id", nullable = false)
    private Instrument instrument;

    @Setter
    @Enumerated(EnumType.STRING)
    @Column(nullable = false)
    private OrderStatus status = OrderStatus.SUBMITTED;

    @Setter 
    @OneToOne(mappedBy = "order")
    private OrderEvent orderEvent;

    @Setter 
    @OneToOne(mappedBy = "order") 
    private CashMovement cashMovement ;

    @Setter 
    @Column(nullable = false)
    private Instant tradeDate;
}
