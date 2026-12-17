package com.neueda.leap.entity;

import com.fasterxml.jackson.annotation.JsonIgnore;
import com.fasterxml.jackson.annotation.JsonProperty;
import com.neueda.leap.enums.OrderStatus;
import com.neueda.leap.enums.Side;
import com.neueda.leap.enums.Currency;

import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.EnumType;
import jakarta.persistence.Enumerated;
import jakarta.persistence.GeneratedValue;
import jakarta.persistence.GenerationType;
import jakarta.persistence.Id;
import jakarta.persistence.JoinColumn;
import jakarta.persistence.ManyToOne;
import jakarta.persistence.OneToOne;
import jakarta.persistence.Table;
import jakarta.persistence.Transient;
import com.neueda.leap.dtos.StatusChange;
import java.util.List;
import lombok.Getter;
import lombok.Setter;
import lombok.Data;
import lombok.NoArgsConstructor;

import java.math.BigDecimal;
import java.time.Instant;
import java.util.UUID;

@Getter
@Entity
@Table(name = "order_events")
@Data
@NoArgsConstructor
public class OrderEvent {
    @Id
    @GeneratedValue(strategy = GenerationType.UUID)
    private UUID eventId;

    @Setter
    @Column(nullable = false)
    private Instant tradeDate;

    @Setter
    private Instant settlementDate;

    @Setter
    @Column(nullable = false)
    @Enumerated(EnumType.STRING)
    private OrderStatus status;

    @Setter
    @Column(nullable = false)
    private BigDecimal amount;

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
    @JsonIgnore
    private Instrument instrument;

    @Setter
    @OneToOne(mappedBy = "orderEvent")
    @JsonIgnore
    private CashMovement cashMovement;

    // Nullable so events created before accounts were tracked still load
    @Setter
    @ManyToOne
    @JoinColumn(name = "account_id")
    @JsonIgnore
    private Account account;

    // Links the event to the order (and its status history) that produced it; null for legacy events
    @Setter
    private UUID orderId;

    @Setter
    @Transient
    private List<StatusChange> statusHistory;

    @JsonProperty("accountId")
    public UUID getAccountId() {
        return account == null ? null : account.getAccountId();
    }

    @JsonProperty("accountName")
    public String getAccountName() {
        return account == null ? null : account.getAccountName();
    }

    @JsonProperty("username")
    public String getUsername() {
        return account == null || account.getUser() == null ? null : account.getUser().getUsername();
    }

    @JsonProperty("instrumentSymbol")
    public String getInstrumentSymbol() {
        return instrument == null ? null : instrument.getSymbol();
    }

    @JsonProperty("currency")
    public Currency getCurrency() {
        return instrument == null ? null : instrument.getCurrency();
    }

    @JsonProperty("instrumentId")
    public UUID getInstrumentId() {
        return instrument == null ? null : instrument.getInstrumentId();
    }

    @JsonProperty("marketId")
    public UUID getMarketId() {
        return instrument == null || instrument.getExchange() == null || instrument.getExchange().getMarket() == null
                ? null
                : instrument.getExchange().getMarket().getMarketId();
    }

    public OrderEvent(Instant tradeDate, OrderStatus status, Side side, int quantity, BigDecimal amount,
            Instrument instrument, Account account) {
        this.account = account;
        this.tradeDate = tradeDate;
        this.settlementDate = Instant.now();
        this.status = status;
        this.side = side;
        this.quantity = quantity;
        this.amount = amount;
        this.instrument = instrument;
    }
}
