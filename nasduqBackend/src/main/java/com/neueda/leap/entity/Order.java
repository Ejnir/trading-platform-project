package com.neueda.leap.entity;

import com.fasterxml.jackson.annotation.JsonIgnore;
import com.neueda.leap.enums.Currency;
import com.neueda.leap.enums.OrderStatus;
import com.neueda.leap.enums.Side;
import jakarta.persistence.*;
import lombok.*;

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
    @JsonIgnore
    private Account account;

    @Setter
    @Column(nullable = false)
    @Enumerated(EnumType.STRING)
    private Side side;

    @Setter
    @Column(nullable = false)
    private int quantity;

    @ManyToOne(fetch = FetchType.LAZY)
    @JoinColumn(name = "instrument_id", nullable = false)
    @JsonIgnore
    private Instrument instrument;

    @Setter
    @Enumerated(EnumType.STRING)
    @Column(nullable = false)
    private OrderStatus status = OrderStatus.SUBMITTED;

    @Setter
    @Column(nullable = false)
    private Instant tradeDate;

    // BUY: currency a cash shortfall is converted from. SELL: currency the proceeds are converted into. Null: no conversion.
    @Setter
    @Enumerated(EnumType.STRING)
    private Currency settlementCurrency;
}
