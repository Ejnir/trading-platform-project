package com.neueda.leap.dtos;

import com.neueda.leap.entity.Account;
import com.neueda.leap.entity.Admin;
import com.neueda.leap.entity.Analyst;
import com.neueda.leap.entity.Investor;
import com.neueda.leap.entity.TradingHead;
import com.neueda.leap.entity.User;
import com.neueda.leap.enums.AccountStatus;
import org.junit.jupiter.api.Test;
import org.springframework.test.util.ReflectionTestUtils;

import java.math.BigDecimal;
import java.util.UUID;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertNull;
import static org.junit.jupiter.api.Assertions.assertThrows;

class AccountResponseTest {

    private final UUID accountId = new UUID(7, 6);
    private final UUID userId = new UUID(6, 7);

    private <T extends Account> T account(T account) {
        ReflectionTestUtils.setField(account, "accountId", accountId);
        account.setAccountName("main");
        account.setUser(new User(userId, "username", "pw", "email"));
        return account;
    }

    @Test
    void testInvestorExposesCashAndUsesItAsDefaultBuyingPower() {
        Investor investor = account(new Investor());
        investor.setCashBalance(new BigDecimal("125.50"));

        AccountResponse response = AccountResponse.from(investor);

        assertEquals(new AccountResponse(accountId, "main", AccountStatus.ACTIVE, "INVESTOR", userId,
                new BigDecimal("125.50"), new BigDecimal("125.50")), response);
    }

    @Test
    void testExplicitBuyingPowerOverridesCashBalance() {
        Investor investor = account(new Investor());
        investor.setCashBalance(new BigDecimal("100"));

        AccountResponse response = AccountResponse.from(investor, new BigDecimal("40"));

        assertEquals(new BigDecimal("100"), response.cashBalance());
        assertEquals(new BigDecimal("40"), response.buyingPower());
    }

    @Test
    void testAccountStatusIsReported() {
        Investor investor = account(new Investor());
        investor.setAccountStatus(AccountStatus.FROZEN);

        assertEquals(AccountStatus.FROZEN, AccountResponse.from(investor).accountStatus());
    }

    @Test
    void testNonInvestorAccountsHaveNoCashOrBuyingPower() {
        AccountResponse analyst = AccountResponse.from(account(new Analyst()));
        AccountResponse head = AccountResponse.from(account(new TradingHead()));
        AccountResponse admin = AccountResponse.from(account(new Admin()));

        assertEquals("ANALYST", analyst.role());
        assertEquals("TRADING_HEAD", head.role());
        assertEquals("ADMIN", admin.role());
        for (AccountResponse response : new AccountResponse[] {analyst, head, admin}) {
            assertNull(response.cashBalance());
            assertNull(response.buyingPower());
            assertEquals(userId, response.userId());
        }
    }

    @Test
    void testUnknownAccountTypeIsRejected() {
        Account unknown = account(new Account() { });

        assertThrows(IllegalArgumentException.class, () -> AccountResponse.from(unknown));
    }
}
