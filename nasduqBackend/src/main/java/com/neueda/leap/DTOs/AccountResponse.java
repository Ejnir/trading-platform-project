package com.neueda.leap.DTOs;

import com.neueda.leap.entity.Account;
import com.neueda.leap.entity.Admin;
import com.neueda.leap.entity.Analyst;
import com.neueda.leap.entity.Investor;
import com.neueda.leap.entity.TradingHead;
import com.neueda.leap.enums.AccountStatus;

import java.math.BigDecimal;
import java.util.UUID;

public record AccountResponse(
        UUID accountId,
        String accountName,
        AccountStatus accountStatus,
        String role,
        UUID userId,
        BigDecimal cashBalance
) {
    public static AccountResponse from(Account account) {
        return new AccountResponse(
                account.getAccountId(),
                account.getAccountName(),
                account.getAccountStatus(),
                roleOf(account),
                account.getUser().getUserId(),
                account instanceof Investor investor ? investor.getCashBalance() : null
        );
    }

    private static String roleOf(Account account) {
        if (account instanceof Investor) {
            return "INVESTOR";
        }
        if (account instanceof Analyst) {
            return "ANALYST";
        }
        if (account instanceof TradingHead) {
            return "TRADING_HEAD";
        }
        if (account instanceof Admin) {
            return "ADMIN";
        }
        throw new IllegalArgumentException("Unsupported account type: " + account.getClass().getName());
    }
}
