package com.neueda.leap.entity;

import com.neueda.leap.enums.Currency;
import org.junit.jupiter.api.Test;

import java.math.BigDecimal;
import java.util.List;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertNotEquals;
import static org.junit.jupiter.api.Assertions.assertTrue;

class InvestorTest {

    @Test
    void testNewInvestorStartsWithNoCashOrHoldings() {
        Investor investor = new Investor();

        assertEquals(BigDecimal.ZERO, investor.getBalance(Currency.USD));
        assertTrue(investor.getHoldings().isEmpty());
        assertTrue(investor.getCashMovements().isEmpty());
    }

    @Test
    void testAccountsDefaultToActive() {
        assertEquals(com.neueda.leap.enums.AccountStatus.ACTIVE, new Investor().getAccountStatus());
    }

    @Test
    void testEqualsIsReflexiveAndRejectsOtherTypes() {
        Investor investor = new Investor();

        assertEquals(investor, investor);
        assertNotEquals(null, investor);
        assertNotEquals(new Analyst(), investor);
        assertNotEquals("investor", investor);
    }

    @Test
    void testHashCodeIsStableForTheSameInvestorAndTracksItsBalance() {
        Investor investor = new Investor();
        int before = investor.hashCode();

        assertEquals(before, investor.hashCode());
        investor.setBalance(Currency.USD, new BigDecimal("10"));
        assertNotEquals(before, investor.hashCode());
        investor.setHoldings(List.of());
        assertEquals(investor.hashCode(), investor.hashCode());
    }
}
