package com.neueda.leap.service;

import com.neueda.leap.entity.Analyst;
import com.neueda.leap.entity.CashMovement;
import com.neueda.leap.entity.Investor;
import com.neueda.leap.entity.User;
import com.neueda.leap.enums.Currency;
import com.neueda.leap.repo.AccountRepo;
import com.neueda.leap.repo.CashMovementRepo;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.ArgumentCaptor;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;
import org.springframework.http.HttpStatus;
import org.springframework.test.util.ReflectionTestUtils;
import org.springframework.web.server.ResponseStatusException;

import java.math.BigDecimal;
import java.util.List;
import java.util.Optional;
import java.util.UUID;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertThrows;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.Mockito.never;
import static org.mockito.Mockito.times;
import static org.mockito.Mockito.verify;
import static org.mockito.Mockito.when;

@ExtendWith(MockitoExtension.class)
class CurrencyConversionServiceTest {

    private final UUID accountId = new UUID(7, 6);
    private final UUID userId = new UUID(6, 7);

    @Mock
    private AccountRepo accountRepo;
    @Mock
    private OrderService orderService;
    @Mock
    private FxService fxService;
    @Mock
    private CashMovementRepo cashMovementRepo;

    private Investor investor;
    private CurrencyConversionService service;

    @BeforeEach
    void setUp() {
        investor = new Investor();
        ReflectionTestUtils.setField(investor, "accountId", accountId);
        investor.setUser(new User(userId, "username", "pw", "email"));
        investor.setBalance(Currency.USD, new BigDecimal("100"));
        service = new CurrencyConversionService(accountRepo, orderService, fxService, new CashLedger(cashMovementRepo));
    }

    private void stubAccount() {
        when(accountRepo.findByIdForUpdate(accountId)).thenReturn(Optional.of(investor));
    }

    @Test
    void testConvertMovesFundsAndRecordsBothLegs() {
        stubAccount();
        when(orderService.getBuyingPower(investor, Currency.USD, null)).thenReturn(new BigDecimal("100"));
        when(fxService.getRate(Currency.USD, Currency.GBP)).thenReturn(new BigDecimal("0.77"));
        when(accountRepo.save(investor)).thenReturn(investor);

        service.convert(accountId, userId, Currency.USD, Currency.GBP, new BigDecimal("20"));

        assertEquals(new BigDecimal("80"), investor.getBalance(Currency.USD));
        assertEquals(new BigDecimal("15.40"), investor.getBalance(Currency.GBP));
        ArgumentCaptor<CashMovement> legs = ArgumentCaptor.forClass(CashMovement.class);
        verify(cashMovementRepo, times(2)).save(legs.capture());
        List<CashMovement> saved = legs.getAllValues();
        assertEquals(new BigDecimal("-20"), saved.get(0).getAmount());
        assertEquals(Currency.USD, saved.get(0).getCurrency());
        assertEquals(new BigDecimal("15.40"), saved.get(1).getAmount());
        assertEquals(Currency.GBP, saved.get(1).getCurrency());
        assertEquals(new BigDecimal("0.77"), saved.get(1).getFxRate());
    }

    @Test
    void testConvertRejectsMoreThanIsAvailable() {
        stubAccount();
        when(orderService.getBuyingPower(investor, Currency.USD, null)).thenReturn(new BigDecimal("10"));

        ResponseStatusException e = assertThrows(ResponseStatusException.class,
                () -> service.convert(accountId, userId, Currency.USD, Currency.GBP, new BigDecimal("20")));

        assertEquals(HttpStatus.BAD_REQUEST, e.getStatusCode());
        assertEquals(new BigDecimal("100"), investor.getBalance(Currency.USD));
        verify(cashMovementRepo, never()).save(any());
    }

    @Test
    void testConvertRejectsTheSameCurrency() {
        assertThrows(ResponseStatusException.class,
                () -> service.convert(accountId, userId, Currency.USD, Currency.USD, BigDecimal.ONE));
    }

    @Test
    void testConvertRejectsAnotherUsersAccount() {
        stubAccount();

        assertThrows(ResponseStatusException.class,
                () -> service.convert(accountId, new UUID(1, 1), Currency.USD, Currency.GBP, BigDecimal.ONE));
    }

    @Test
    void testConvertRejectsNonInvestorAccounts() {
        Analyst analyst = new Analyst();
        analyst.setUser(new User(userId, "username", "pw", "email"));
        when(accountRepo.findByIdForUpdate(accountId)).thenReturn(Optional.of(analyst));

        ResponseStatusException e = assertThrows(ResponseStatusException.class,
                () -> service.convert(accountId, userId, Currency.USD, Currency.GBP, BigDecimal.ONE));

        assertEquals(HttpStatus.FORBIDDEN, e.getStatusCode());
    }
}
