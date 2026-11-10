package com.neueda.leap.entity;

import com.fasterxml.jackson.annotation.JsonSubTypes;
import com.fasterxml.jackson.annotation.JsonTypeInfo;
import com.neueda.leap.enums.AccountStatus;
import jakarta.persistence.*;
import lombok.Getter;
import lombok.Setter;

import java.math.BigDecimal;

import java.util.List;
import java.util.UUID;

@Entity
@Getter 
@Table(name = "accounts")
@JsonTypeInfo(use = JsonTypeInfo.Id.NAME, include = JsonTypeInfo.As.PROPERTY, property = "role")
@JsonSubTypes({
        @JsonSubTypes.Type(value = Investor.class, name = "INVESTOR"),
        @JsonSubTypes.Type(value = Analyst.class, name = "ANALYST"),
        @JsonSubTypes.Type(value = TradingHead.class, name = "TRADING_HEAD"),
        @JsonSubTypes.Type(value = Admin.class, name = "ADMIN")
})
@DiscriminatorColumn(name = "role", discriminatorType = DiscriminatorType.STRING)
@Inheritance(strategy = InheritanceType.SINGLE_TABLE)
public abstract class Account {
    @Id
    @GeneratedValue(strategy = GenerationType.UUID)
    private UUID accountId;

    @Setter
    @ManyToOne 
    @JoinColumn(name = "user_id", nullable = false)
    private User user;

    @Setter
    @Column(nullable = false)
    private String accountName;

    @Setter
    @Enumerated(EnumType.STRING)
    @Column(name = "status", nullable = false)
    private AccountStatus accountStatus;

    @Setter
    private BigDecimal cashBalance;

    @Setter 
    @OneToMany(mappedBy = "account")
    private List<Holding> holdings; 

    @Setter 
    @OneToMany(mappedBy = "account") 
    private List<CashMovement> cashMovements;
}
