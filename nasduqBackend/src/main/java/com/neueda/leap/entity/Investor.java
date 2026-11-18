package com.neueda.leap.entity;

import com.neueda.leap.enums.AccountStatus;
import jakarta.persistence.*;
import lombok.Builder;
import lombok.Data;
import lombok.Getter;
import lombok.Setter;

import java.math.BigDecimal;
import java.util.ArrayList;
import java.util.List;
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
    @Setter
    private BigDecimal cashBalance = BigDecimal.ZERO;

    @Getter
    @OneToMany(mappedBy = "account")
    private List<CashMovement> cashMovements = new ArrayList<CashMovement>();

    @Override
    public boolean equals(Object o) {
        if (!(o instanceof Investor investor)) return false;
        if (!super.equals(o)) return false;
        return Objects.equals(getHoldings(), investor.getHoldings()) && Objects.equals(getCashBalance(), investor.getCashBalance());
    }

    @Override
    public int hashCode() {
        return Objects.hash(super.hashCode(), getHoldings(), getCashBalance());
    }
}
