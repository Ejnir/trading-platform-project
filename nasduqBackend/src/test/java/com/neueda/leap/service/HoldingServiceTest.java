package com.neueda.leap.service;

import com.neueda.leap.entity.*;
import com.neueda.leap.repo.AccountRepo;
import com.neueda.leap.repo.HoldingRepo;
import com.neueda.leap.repo.InstrumentRepo;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;
import org.springframework.web.server.ResponseStatusException;

import java.math.BigDecimal;
import java.util.ArrayList;
import java.util.List;
import java.util.Optional;
import java.util.UUID;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertSame;
import static org.junit.jupiter.api.Assertions.assertThrows;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.Mockito.never;
import static org.mockito.Mockito.verify;
import static org.mockito.Mockito.when;

@ExtendWith(MockitoExtension.class)
class HoldingServiceTest {

    private final UUID accountId = new UUID(7, 6);
    private final UUID analystId = new UUID(6, 7);
    private final UUID wrongAccountId = new UUID(67, 7);
    private final UUID instrument1Id = new UUID(6767, 6767);
    private final UUID instrument2Id = new UUID(7676, 7676);
    private final UUID holding1Id = new UUID(6776, 6776);
    private final UUID holding2Id = new UUID(7667, 7667);

    private Investor account;
    private Analyst analyst;
    private ArrayList<Holding> holdings;
    private HoldingService holdingService;

    @Mock
    private HoldingRepo holdingRepo;
    @Mock
    private AccountRepo accountRepo;
    @Mock
    private InstrumentRepo instrumentRepo;

    @BeforeEach
    void setUp() {
        account = new Investor();
        analyst = new Analyst();
        Holding h1 = new Holding();
        Holding h2 = new Holding();
        Instrument i1 = new Instrument();
        Instrument i2 = new Instrument();

        h1.setAverageCost(BigDecimal.ONE);
        h1.setQuantity(6);
        h1.setAccount(account);
        h1.setHoldingId(holding1Id);
        i1.setInstrumentId(instrument1Id);
        h1.setInstrument(i1);

        h2.setAverageCost(BigDecimal.TWO);
        h2.setQuantity(7);
        h2.setAccount(account);
        h2.setHoldingId(holding2Id);
        i2.setInstrumentId(instrument2Id);
        h2.setInstrument(i2);

        holdings = new ArrayList<>(List.of(h1, h2));
        account.setHoldings(holdings);

        holdingService = new HoldingService(holdingRepo, accountRepo, instrumentRepo);
    }

    @Test
    void testGetHoldingsByAccountId() {
        when(accountRepo.findById(accountId)).thenReturn(Optional.of(account));
        when(accountRepo.findById(analystId)).thenReturn(Optional.of(analyst));
        when(holdingRepo.findByAccountAccountId(accountId)).thenReturn(holdings);

        assertEquals(holdings, holdingService.getHoldingsByAccountId(accountId).toList());
        assertThrows(ResponseStatusException.class, () -> holdingService.getHoldingsByAccountId(analystId));
        assertThrows(ResponseStatusException.class, () -> holdingService.getHoldingsByAccountId(wrongAccountId));
    }

    private Holding purchase(UUID instrumentId, int quantity, String price) {
        Instrument instrument = new Instrument();
        instrument.setInstrumentId(instrumentId);
        Holding purchase = new Holding();
        purchase.setInstrument(instrument);
        purchase.setQuantity(quantity);
        purchase.setAverageCost(new BigDecimal(price));
        return purchase;
    }

    @Test
    void testAddHoldingNewInstrumentKeepsPurchasePrice() {
        UUID newInstrument = new UUID(1, 1);
        Holding purchase = purchase(newInstrument, 10, "25.50");
        when(accountRepo.findById(accountId)).thenReturn(Optional.of(account));
        when(instrumentRepo.findById(newInstrument)).thenReturn(Optional.of(purchase.getInstrument()));
        when(holdingRepo.save(purchase)).thenReturn(purchase);

        Holding result = holdingService.addHolding(accountId, purchase);

        assertSame(purchase, result);
        assertEquals(new BigDecimal("25.50"), result.getAverageCost());
        assertEquals(3, holdings.size());
    }

    @Test
    void testAddHoldingExistingInstrumentAveragesCost() {
        // Existing: 6 units at 1, buying 4 more at 6 -> (6 * 1 + 4 * 6) / 10 = 3
        Holding purchase = purchase(instrument1Id, 4, "6");
        when(accountRepo.findById(accountId)).thenReturn(Optional.of(account));
        when(instrumentRepo.findById(instrument1Id)).thenReturn(Optional.of(purchase.getInstrument()));
        when(holdingRepo.save(holdings.get(0))).thenAnswer(i -> i.getArgument(0));

        Holding result = holdingService.addHolding(accountId, purchase);

        assertEquals(10, result.getQuantity());
        assertEquals(0, new BigDecimal("3").compareTo(result.getAverageCost()));
        assertEquals(2, holdings.size());
    }

    @Test
    void testAddHoldingAverageCostIsRounded() {
        // Existing: 6 units at 1, buying 1 more at 2 -> 8 / 7 = 1.1429
        Holding purchase = purchase(instrument1Id, 1, "2");
        when(accountRepo.findById(accountId)).thenReturn(Optional.of(account));
        when(instrumentRepo.findById(instrument1Id)).thenReturn(Optional.of(purchase.getInstrument()));
        when(holdingRepo.save(holdings.get(0))).thenAnswer(i -> i.getArgument(0));

        Holding result = holdingService.addHolding(accountId, purchase);

        assertEquals(new BigDecimal("1.1429"), result.getAverageCost());
    }

    @Test
    void testAddHoldingUnknownInstrument() {
        Holding purchase = purchase(new UUID(9, 9), 1, "1");
        when(accountRepo.findById(accountId)).thenReturn(Optional.of(account));
        when(instrumentRepo.findById(new UUID(9, 9))).thenReturn(Optional.empty());

        assertThrows(ResponseStatusException.class, () -> holdingService.addHolding(accountId, purchase));
    }

    @Test
    void testAddHoldingNonInvestorAccount() {
        when(accountRepo.findById(analystId)).thenReturn(Optional.of(analyst));
        Holding purchase = purchase(instrument1Id, 1, "1");

        assertThrows(ResponseStatusException.class, () -> holdingService.addHolding(analystId, purchase));
    }

    @Test
    void testReduceHoldingPartially() {
        Holding h1 = holdings.get(0);
        when(holdingRepo.findForUpdateByAccountAndInstrument(accountId, instrument1Id)).thenReturn(Optional.of(h1));

        holdingService.reduceHolding(accountId, instrument1Id, 2);

        assertEquals(4, h1.getQuantity());
        assertEquals(BigDecimal.ONE, h1.getAverageCost());
        verify(holdingRepo).save(h1);
        verify(holdingRepo, never()).delete(any(Holding.class));
    }

    @Test
    void testReduceHoldingFully() {
        Holding h1 = holdings.get(0);
        when(holdingRepo.findForUpdateByAccountAndInstrument(accountId, instrument1Id)).thenReturn(Optional.of(h1));

        holdingService.reduceHolding(accountId, instrument1Id, 6);

        verify(holdingRepo).delete(h1);
        verify(holdingRepo, never()).save(any(Holding.class));
    }

    @Test
    void testReduceHoldingMoreThanOwned() {
        Holding h1 = holdings.get(0);
        when(holdingRepo.findForUpdateByAccountAndInstrument(accountId, instrument1Id)).thenReturn(Optional.of(h1));

        assertThrows(ResponseStatusException.class, () -> holdingService.reduceHolding(accountId, instrument1Id, 7));
        assertEquals(6, h1.getQuantity());
        verify(holdingRepo, never()).save(any(Holding.class));
        verify(holdingRepo, never()).delete(any(Holding.class));
    }

    @Test
    void testReduceHoldingNotOwned() {
        when(holdingRepo.findForUpdateByAccountAndInstrument(accountId, instrument2Id)).thenReturn(Optional.empty());

        assertThrows(ResponseStatusException.class, () -> holdingService.reduceHolding(accountId, instrument2Id, 1));
    }

    @Test
    void testGetHeldInstrumentsForUserListsEachInstrumentOnce() {
        UUID userId = new UUID(1, 7);
        Holding duplicate = new Holding();
        duplicate.setInstrument(holdings.get(0).getInstrument());
        when(holdingRepo.findByAccountUserUserId(userId))
                .thenReturn(List.of(holdings.get(0), duplicate, holdings.get(1)));

        assertEquals(List.of(holdings.get(0).getInstrument(), holdings.get(1).getInstrument()),
                holdingService.getHeldInstrumentsForUser(userId));
    }

    @Test
    void testGetHeldInstrumentsForUserWithoutHoldings() {
        UUID userId = new UUID(1, 7);
        when(holdingRepo.findByAccountUserUserId(userId)).thenReturn(List.of());

        assertEquals(List.of(), holdingService.getHeldInstrumentsForUser(userId));
    }
}
