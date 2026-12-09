package com.neueda.leap.service;

import com.neueda.leap.enums.Currency;
import com.neueda.leap.dtos.PerformancePointResponse;
import com.neueda.leap.entity.Analyst;
import com.neueda.leap.entity.Investor;
import com.neueda.leap.repo.MarketPriceRepo;
import com.neueda.leap.repo.MarketPriceRepo.DailyHoldingsValue;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.junit.jupiter.params.ParameterizedTest;
import org.junit.jupiter.params.provider.CsvSource;
import org.junit.jupiter.params.provider.NullSource;
import org.mockito.ArgumentCaptor;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;
import org.springframework.http.HttpStatus;
import org.springframework.web.server.ResponseStatusException;

import java.math.BigDecimal;
import java.time.Duration;
import java.time.Instant;
import java.util.List;
import java.util.Map;
import java.util.UUID;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertThrows;
import static org.junit.jupiter.api.Assertions.assertTrue;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.Mockito.lenient;
import static org.mockito.Mockito.never;
import static org.mockito.Mockito.verify;
import static org.mockito.Mockito.when;

@ExtendWith(MockitoExtension.class)
class PortfolioPerformanceServiceTest {

    private final UUID accountId = new UUID(7, 6);
    private final UUID userId = new UUID(6, 7);

    @Mock
    private AccountService accountService;
    @Mock
    private MarketPriceRepo marketPriceRepo;

    @Mock
    private FxService fxService;

    private PortfolioPerformanceService service;

    @BeforeEach
    void setUp() {
        service = new PortfolioPerformanceService(accountService, marketPriceRepo, fxService);
        lenient().when(fxService.getRatesTo(Currency.USD)).thenReturn(Map.of(
                Currency.USD, BigDecimal.ONE, Currency.GBP, new BigDecimal("1.25"), Currency.INR, new BigDecimal("0.01")));
    }

    private static DailyHoldingsValue day(String day, String value) {
        return day(day, value, "USD");
    }

    private static DailyHoldingsValue day(String day, String value, String currency) {
        return new DailyHoldingsValue() {
            @Override
            public String getCurrency() {
                return currency;
            }

            @Override
            public String getDay() {
                return day;
            }

            @Override
            public BigDecimal getHoldingsValue() {
                return new BigDecimal(value);
            }
        };
    }

    private Investor investorWithCash(String cash) {
        Investor investor = new Investor();
        if (cash != null) {
            investor.setBalance(Currency.USD, new BigDecimal(cash));
        }
        return investor;
    }

    @Test
    void testEachDayAddsCurrentCashToHoldingsValue() {
        when(accountService.getOwnedAccount(accountId, userId)).thenReturn(investorWithCash("100.50"));
        when(marketPriceRepo.findDailyHoldingsValue(any(), any()))
                .thenReturn(List.of(day("2026-12-01", "1000"), day("2026-12-02", "1010.25")));

        List<PerformancePointResponse> points = service.getPerformance(accountId, userId, "week", Currency.USD);

        assertEquals(List.of(
                new PerformancePointResponse("2026-12-01", new BigDecimal("1100.50")),
                new PerformancePointResponse("2026-12-02", new BigDecimal("1110.75"))), points);
    }

    @Test
    void testMissingCashBalanceCountsAsZero() {
        when(accountService.getOwnedAccount(accountId, userId)).thenReturn(investorWithCash(null));
        when(marketPriceRepo.findDailyHoldingsValue(any(), any())).thenReturn(List.of(day("2026-12-01", "500")));

        assertEquals(new BigDecimal("500.00"), service.getPerformance(accountId, userId, "week", Currency.USD).get(0).value());
    }

    @Test
    void testHoldingsAndCashInOtherCurrenciesAreConvertedAtCurrentRates() {
        Investor investor = investorWithCash("100");
        investor.setBalance(Currency.GBP, new BigDecimal("10"));
        when(accountService.getOwnedAccount(accountId, userId)).thenReturn(investor);
        when(marketPriceRepo.findDailyHoldingsValue(any(), any()))
                .thenReturn(List.of(day("2026-12-01", "1000"), day("2026-12-01", "100", "GBP")));

        List<PerformancePointResponse> points = service.getPerformance(accountId, userId, "week", Currency.USD);

        // 1000 + 100 * 1.25 holdings, plus 100 + 10 * 1.25 cash
        assertEquals(List.of(new PerformancePointResponse("2026-12-01", new BigDecimal("1237.50"))), points);
    }

    @Test
    void testNonInvestorAccountHasNoCash() {
        when(accountService.getOwnedAccount(accountId, userId)).thenReturn(new Analyst());
        when(marketPriceRepo.findDailyHoldingsValue(any(), any())).thenReturn(List.of(day("2026-12-01", "500")));

        assertEquals(new BigDecimal("500.00"), service.getPerformance(accountId, userId, "week", Currency.USD).get(0).value());
    }

    @Test
    void testNoPriceHistoryGivesNoPoints() {
        when(accountService.getOwnedAccount(accountId, userId)).thenReturn(investorWithCash("100"));
        when(marketPriceRepo.findDailyHoldingsValue(any(), any())).thenReturn(List.of());

        assertTrue(service.getPerformance(accountId, userId, "week", Currency.USD).isEmpty());
    }

    @ParameterizedTest
    @CsvSource({"week,7", "WEEK,7", "month,30", "Month,30", "year,365"})
    void testRangeSelectsLookbackWindow(String range, long days) {
        when(accountService.getOwnedAccount(accountId, userId)).thenReturn(investorWithCash("0"));
        when(marketPriceRepo.findDailyHoldingsValue(any(), any())).thenReturn(List.of());

        service.getPerformance(accountId, userId, range, Currency.USD);

        assertLookbackDays(days);
    }

    @ParameterizedTest
    @NullSource
    void testMissingRangeDefaultsToWeek(String range) {
        when(accountService.getOwnedAccount(accountId, userId)).thenReturn(investorWithCash("0"));
        when(marketPriceRepo.findDailyHoldingsValue(any(), any())).thenReturn(List.of());

        service.getPerformance(accountId, userId, range, Currency.USD);

        assertLookbackDays(7);
    }

    private void assertLookbackDays(long days) {
        ArgumentCaptor<Instant> since = ArgumentCaptor.forClass(Instant.class);
        verify(marketPriceRepo).findDailyHoldingsValue(any(), since.capture());
        Duration actual = Duration.between(since.getValue(), Instant.now());
        assertTrue(actual.toDays() == days || actual.minusDays(days).abs().toMinutes() < 5,
                "expected about " + days + " days but was " + actual);
    }

    @Test
    void testUnknownRangeIsRejected() {
        when(accountService.getOwnedAccount(accountId, userId)).thenReturn(investorWithCash("0"));

        ResponseStatusException e = assertThrows(ResponseStatusException.class,
                () -> service.getPerformance(accountId, userId, "decade", Currency.USD));

        assertEquals(HttpStatus.BAD_REQUEST, e.getStatusCode());
        verify(marketPriceRepo, never()).findDailyHoldingsValue(any(), any());
    }

    @Test
    void testAccountNotOwnedByUserIsNotQueried() {
        when(accountService.getOwnedAccount(accountId, userId))
                .thenThrow(new ResponseStatusException(HttpStatus.NOT_FOUND));

        assertThrows(ResponseStatusException.class, () -> service.getPerformance(accountId, userId, "week", Currency.USD));
        verify(marketPriceRepo, never()).findDailyHoldingsValue(any(), any());
    }
}
