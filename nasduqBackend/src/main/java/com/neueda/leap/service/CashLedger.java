package com.neueda.leap.service;

import com.neueda.leap.entity.CashMovement;
import com.neueda.leap.entity.Investor;
import com.neueda.leap.enums.Currency;
import com.neueda.leap.repo.CashMovementRepo;
import lombok.AllArgsConstructor;
import org.springframework.stereotype.Service;

import java.math.BigDecimal;

@Service
@AllArgsConstructor
public class CashLedger {
    private final CashMovementRepo cashMovementRepo;

    // Caller must have checked that the account holds `debit` of `from`
    public void convert(Investor account, Currency from, BigDecimal debit, Currency to, BigDecimal credit,
                        BigDecimal rate) {
        account.setBalance(from, account.getBalance(from).subtract(debit));
        account.setBalance(to, account.getBalance(to).add(credit));
        record(account, "CONVERSION", debit.negate(), from, rate);
        record(account, "CONVERSION", credit, to, rate);
    }

    public CashMovement record(Investor account, String type, BigDecimal amount, Currency currency, BigDecimal rate) {
        CashMovement movement = new CashMovement();
        movement.setAccount(account);
        movement.setMovementType(type);
        movement.setAmount(amount);
        movement.setCurrency(currency);
        movement.setFxRate(rate);
        return cashMovementRepo.save(movement);
    }
}
