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
import java.util.stream.Stream;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertThrows;
import static org.mockito.Mockito.when;

@ExtendWith(MockitoExtension.class)
public class HoldingServiceTest {

    private final UUID ACCOUNT = new UUID(7, 6);
    private final UUID ANALYST = new UUID(6, 7);
    private final UUID WRONG_ACCOUNT = new UUID(67, 7);
    private final UUID INSTRUMENT_1  = new UUID(6767, 6767);
    private final UUID INSTRUMENT_2 = new UUID(7676, 7676);
    private final UUID HOLDING_1 = new UUID(6776, 6776);
    private final UUID HOLDING_2 = new UUID(7667, 7667);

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
        h1.setHoldingId(HOLDING_1);
        i1.setInstrumentId(INSTRUMENT_1);
        h1.setInstrument(i1);

        h2.setAverageCost(BigDecimal.TWO);
        h2.setQuantity(7);
        h2.setAccount(account);
        h2.setHoldingId(HOLDING_2);
        i2.setInstrumentId(INSTRUMENT_2);
        h2.setInstrument(i2);

        holdings = new ArrayList<>(List.of(h1, h2));
        account.setHoldings(holdings);

        holdingService = new HoldingService(holdingRepo, accountRepo, instrumentRepo);
    }

    @Test
    void testGetHoldingsByAccountId() {
        when(accountRepo.findById(ACCOUNT)).thenReturn(Optional.of(account));
        when(accountRepo.findById(ANALYST)).thenReturn(Optional.of(analyst));
        when(holdingRepo.findByAccountAccountId(ACCOUNT)).thenReturn(holdings);

        assertEquals(holdings, holdingService.getHoldingsByAccountId(ACCOUNT).toList());
        assertThrows(ResponseStatusException.class, () -> holdingService.getHoldingsByAccountId(ANALYST));
        assertThrows(ResponseStatusException.class, () -> holdingService.getHoldingsByAccountId(WRONG_ACCOUNT));
    }

}
