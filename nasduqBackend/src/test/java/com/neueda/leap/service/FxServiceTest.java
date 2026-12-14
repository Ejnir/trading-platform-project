package com.neueda.leap.service;

import com.neueda.leap.dtos.data.Quote;
import com.neueda.leap.enums.AssetClass;
import com.neueda.leap.enums.Currency;
import com.neueda.leap.enums.Region;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.InjectMocks;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;
import org.springframework.web.server.ResponseStatusException;

import java.math.BigDecimal;
import java.util.Map;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertThrows;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.ArgumentMatchers.eq;
import static org.mockito.Mockito.never;
import static org.mockito.Mockito.verify;
import static org.mockito.Mockito.when;

@ExtendWith(MockitoExtension.class)
class FxServiceTest {

    @Mock
    private PriceService priceService;
    @InjectMocks
    private FxService fxService;

    private static Quote quote(String price) {
        Quote quote = new Quote();
        quote.setPrice(new BigDecimal(price));
        return quote;
    }

    @Test
    void testSameCurrencyNeedsNoLookup() {
        assertEquals(BigDecimal.ONE, fxService.getRate(Currency.GBP, Currency.GBP));
        verify(priceService, never()).getStockInfo(any(), any(), any(), any());
    }

    @Test
    void testRateIsTheQuotedPriceOfTheDirectPair() {
        when(priceService.getStockInfo(any(), eq(Region.US), eq(AssetClass.FX), any()))
                .thenReturn(Map.of("FX:GBPUSD", quote("1.297")));

        assertEquals(0, new BigDecimal("1.297").compareTo(fxService.getRate(Currency.GBP, Currency.USD)));
    }

    @Test
    void testInverseQuoteIsUsedWhenTheDirectPairIsMissing() {
        when(priceService.getStockInfo(any(), eq(Region.US), eq(AssetClass.FX), any()))
                .thenReturn(Map.of("FX:USDINR", quote("80")));

        assertEquals(0, new BigDecimal("80").compareTo(fxService.getRate(Currency.USD, Currency.INR)));
        assertEquals(0, new BigDecimal("0.0125").compareTo(fxService.getRate(Currency.INR, Currency.USD)));
    }

    @Test
    void testCrossRatesGoThroughUsd() {
        when(priceService.getStockInfo(any(), eq(Region.US), eq(AssetClass.FX), any()))
                .thenReturn(Map.of("FX:GBPUSD", quote("1.25"), "FX:USDINR", quote("100")));

        assertEquals(0, new BigDecimal("125").compareTo(fxService.getRate(Currency.GBP, Currency.INR)));
        assertEquals(0, new BigDecimal("0.008").compareTo(fxService.getRate(Currency.INR, Currency.GBP)));
    }

    @Test
    void testRatesIntoACurrencyIncludeItselfAtOne() {
        when(priceService.getStockInfo(any(), eq(Region.US), eq(AssetClass.FX), any()))
                .thenReturn(Map.of("FX:GBPUSD", quote("1.3"), "FX:INRUSD", quote("0.012")));

        Map<Currency, BigDecimal> rates = fxService.getRatesTo(Currency.USD);

        assertEquals(BigDecimal.ONE, rates.get(Currency.USD));
        assertEquals(0, new BigDecimal("1.3").compareTo(rates.get(Currency.GBP)));
        assertEquals(0, new BigDecimal("0.012").compareTo(rates.get(Currency.INR)));
    }

    @Test
    void testMissingQuoteIsServiceUnavailable() {
        when(priceService.getStockInfo(any(), any(), any(), any())).thenReturn(Map.of());

        assertThrows(ResponseStatusException.class, () -> fxService.getRate(Currency.GBP, Currency.USD));
    }

    @Test
    void testFeedFailureIsServiceUnavailable() {
        when(priceService.getStockInfo(any(), any(), any(), any())).thenThrow(new IllegalStateException("down"));

        assertThrows(ResponseStatusException.class, () -> fxService.getRate(Currency.GBP, Currency.USD));
    }
}
