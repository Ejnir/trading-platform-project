package com.neueda.leap.entity;

import com.neueda.leap.enums.Currency;
import jakarta.persistence.*;
import lombok.Builder;
import lombok.Data;
import lombok.Getter;
import lombok.Setter;

import java.math.BigDecimal;
import java.util.ArrayList;
import java.util.EnumMap;
import java.util.List;
import java.util.Map;
import java.util.Objects;

@Data
@Entity
@DiscriminatorValue("INVESTOR")
public class Investor extends Account {
    @Getter
    @Setter
    @OneToMany(mappedBy = "account")
    private List<Holding> holdings = new ArrayList<Holding>();

    @Getter
    @ElementCollection(fetch = FetchType.EAGER)
    @CollectionTable(name = "account_balances", joinColumns = @JoinColumn(name = "account_id"))
    @MapKeyColumn(name = "currency")
    @MapKeyEnumerated(EnumType.STRING)
    @Column(name = "amount", nullable = false)
    private Map<Currency, BigDecimal> balances = new EnumMap<>(Currency.class);

    public BigDecimal getBalance(Currency currency) {
        BigDecimal balance = balances.get(currency);
        return balance == null ? BigDecimal.ZERO : balance;
    }

    public void setBalance(Currency currency, BigDecimal amount) {
        balances.put(currency, amount);
    }

    @Getter
    @OneToMany(mappedBy = "account")
    private List<CashMovement> cashMovements = new ArrayList<CashMovement>();

    @Override
    public boolean equals(Object o) {
        if (!(o instanceof Investor investor)) return false;
        if (!super.equals(o)) return false;
        return Objects.equals(getHoldings(), investor.getHoldings()) && Objects.equals(getBalances(), investor.getBalances());
    }

    @Override
    public int hashCode() {
        return Objects.hash(super.hashCode(), getHoldings(), getBalances());
    }
}
