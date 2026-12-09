package com.neueda.leap.dtos;

import com.neueda.leap.entity.Account;
import com.neueda.leap.entity.Admin;
import com.neueda.leap.entity.Analyst;
import com.neueda.leap.entity.Investor;
import com.neueda.leap.entity.TradingHead;
import com.neueda.leap.enums.AccountStatus;
import com.neueda.leap.enums.Currency;

import java.math.BigDecimal;
import java.util.EnumMap;
import java.util.Map;
import java.util.UUID;

public record AccountResponse(
        UUID accountId,
        String accountName,
        AccountStatus accountStatus,
        String role,
        UUID userId,
        Map<Currency, BigDecimal> balances,
        Map<Currency, BigDecimal> buyingPowers
) {
    public static AccountResponse from(Account account) {
        return from(account, account instanceof Investor investor ? completeBalances(investor) : null);
    }

    public static AccountResponse from(Account account, Map<Currency, BigDecimal> buyingPowers) {
        return new AccountResponse(
                account.getAccountId(),
                account.getAccountName(),
                account.getAccountStatus(),
                roleOf(account),
                account.getUser().getUserId(),
                account instanceof Investor investor ? completeBalances(investor) : null,
                buyingPowers
        );
    }

    // Every currency is present so clients don't have to treat a missing key as zero
    private static Map<Currency, BigDecimal> completeBalances(Investor investor) {
        Map<Currency, BigDecimal> balances = new EnumMap<>(Currency.class);
        for (Currency currency : Currency.values()) {
            balances.put(currency, investor.getBalance(currency));
        }
        return balances;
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
