package com.neueda.leap.service;

import com.fasterxml.jackson.databind.ObjectMapper;
import com.neueda.leap.dtos.CandleHistory;
import com.neueda.leap.dtos.data.Candle;
import com.neueda.leap.api.DataRetrievalService;
import com.neueda.leap.entity.Instrument;
import com.neueda.leap.entity.StockExchange;
import com.neueda.leap.enums.AssetClass;
import com.neueda.leap.enums.Currency;
import com.neueda.leap.enums.Region;
import com.neueda.leap.repo.InstrumentRepo;
import glide.api.GlideClient;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;
import org.springframework.http.HttpStatus;
import org.springframework.web.client.RestClientException;
import org.springframework.web.server.ResponseStatusException;

import java.time.LocalDate;
import java.time.ZoneOffset;
import java.util.List;
import java.util.Optional;
import java.util.UUID;
import java.util.concurrent.CompletableFuture;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertThrows;
import static org.junit.jupiter.api.Assertions.assertTrue;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.ArgumentMatchers.eq;
import static org.mockito.Mockito.mock;
import static org.mockito.Mockito.never;
import static org.mockito.Mockito.verify;
import static org.mockito.Mockito.when;

@ExtendWith(MockitoExtension.class)
class CandleServiceTest {

    private static final String TODAY = LocalDate.now(ZoneOffset.UTC).toString();
    private static final String BODY =
            "{\"data\":{\"symbol\":\"AAPL\",\"interval\":\"1d\",\"currency\":\"USD\",\"candles\":"
                    + "[{\"date\":\"2026-12-01\",\"close\":150.5}]}}";

    @Mock
    private GlideClient valkey;
    @Mock
    private DataRetrievalService dataRetrievalService;
    @Mock
    private PriceService priceService;
    @Mock
    private InstrumentRepo instrumentRepo;

    private ObjectMapper objectMapper;
    private CandleService candleService;

    @BeforeEach
    void setUp() {
        objectMapper = new ObjectMapper().findAndRegisterModules();
        candleService = new CandleService(valkey, dataRetrievalService, priceService, instrumentRepo, objectMapper, 300);
    }

    private Instrument instrument(String symbol, Region region, AssetClass assetClass, String exchangeName) {
        StockExchange exchange = new StockExchange();
        exchange.setRegion(region);
        exchange.setName(exchangeName);
        Instrument instrument = new Instrument();
        instrument.setSymbol(symbol);
        instrument.setExchange(exchange);
        instrument.setAssetClass(assetClass);
        instrument.setCurrency(Currency.USD);
        return instrument;
    }

    private Instrument usInstrument() {
        Instrument instrument = instrument("AAPL", Region.US, AssetClass.EQUITY, "NASDAQ");
        when(priceService.reformatSymbols(List.of("AAPL"), Region.US, AssetClass.EQUITY, Currency.USD))
                .thenReturn(List.of("AAPL"));
        return instrument;
    }

    private CandleHistory history(String cachedOn) {
        return new CandleHistory("AAPL", "USD", cachedOn,
                List.of(new Candle("2026-11-30", null, null, null, 149.0, null, null, null)));
    }

    private void mockCached(CandleHistory cached) throws Exception {
        String json = cached == null ? null : objectMapper.writeValueAsString(cached);
        when(valkey.get("candles:AAPL")).thenReturn(CompletableFuture.completedFuture(json));
    }

    private void mockSet() {
        when(valkey.set(any(String.class), any(String.class), any()))
                .thenReturn(CompletableFuture.completedFuture("OK"));
    }

    @Test
    void testFreshCacheSkipsSource() throws Exception {
        CandleHistory cached = history(TODAY);
        mockCached(cached);

        assertEquals(cached, candleService.getCandles(usInstrument()));
        verify(dataRetrievalService, never()).getCandles(any());
    }

    @Test
    void testMissingCacheFetchesAndCaches() throws Exception {
        mockCached(null);
        when(dataRetrievalService.getCandles("AAPL")).thenReturn(BODY);
        mockSet();

        CandleHistory result = candleService.getCandles(usInstrument());

        assertEquals("AAPL", result.symbol());
        assertEquals("USD", result.currency());
        assertEquals(TODAY, result.cachedOn());
        assertEquals(1, result.candles().size());
        verify(valkey).set(eq("candles:AAPL"), any(String.class), any());
    }

    @Test
    void testStaleCacheIsRefreshed() throws Exception {
        mockCached(history("2000-01-01"));
        when(dataRetrievalService.getCandles("AAPL")).thenReturn(BODY);
        mockSet();

        assertEquals(TODAY, candleService.getCandles(usInstrument()).cachedOn());
    }

    @Test
    void testServesStaleCacheWhenSourceFails() throws Exception {
        CandleHistory stale = history("2000-01-01");
        mockCached(stale);
        when(dataRetrievalService.getCandles("AAPL")).thenThrow(new RestClientException("down"));

        assertEquals(stale, candleService.getCandles(usInstrument()));
        verify(valkey, never()).set(any(String.class), any(String.class), any());
    }

    @Test
    void testRethrowsWhenSourceFailsAndNoCache() throws Exception {
        mockCached(null);
        when(dataRetrievalService.getCandles("AAPL")).thenThrow(new RestClientException("down"));
        Instrument instrument = usInstrument();

        assertThrows(RestClientException.class, () -> candleService.getCandles(instrument));
    }

    @Test
    void testIncompleteResponse() throws Exception {
        mockCached(null);
        when(dataRetrievalService.getCandles("AAPL")).thenReturn("{\"data\":{}}");
        Instrument instrument = usInstrument();

        assertThrows(IllegalStateException.class, () -> candleService.getCandles(instrument));
    }

    @Test
    void testUkEquityUsesUkSource() {
        Instrument instrument = instrument("HSBA", Region.UK, AssetClass.EQUITY, "LSE");
        when(priceService.reformatSymbols(List.of("HSBA"), Region.UK, AssetClass.EQUITY, Currency.USD))
                .thenReturn(List.of("HSBA.L"));
        when(valkey.get("candles:HSBA.L")).thenReturn(CompletableFuture.completedFuture(null));
        when(dataRetrievalService.getUkCandles("HSBA.L")).thenReturn(BODY);
        mockSet();

        assertEquals("HSBA.L", candleService.getCandles(instrument).symbol());
        verify(dataRetrievalService, never()).getCandles(any());
    }

    @Test
    void testIndianEquityPicksSuffixMatchingExchange() {
        Instrument bse = instrument("INFY", Region.IN, AssetClass.EQUITY, "BSE India");
        when(priceService.reformatSymbols(List.of("INFY"), Region.IN, AssetClass.EQUITY, Currency.USD))
                .thenReturn(List.of("INFY.NS", "INFY.BO"));
        when(valkey.get("candles:INFY.BO")).thenReturn(CompletableFuture.completedFuture(null));
        when(dataRetrievalService.getCandles("INFY.BO")).thenReturn(BODY);
        mockSet();

        assertEquals("INFY.BO", candleService.getCandles(bse).symbol());
    }

    @Test
    void testIndianEquityUnknownExchangeUsesFirstSymbol() {
        Instrument other = instrument("INFY", Region.IN, AssetClass.EQUITY, "Other");
        when(priceService.reformatSymbols(List.of("INFY"), Region.IN, AssetClass.EQUITY, Currency.USD))
                .thenReturn(List.of("INFY.NS", "INFY.BO"));
        when(valkey.get("candles:INFY.NS")).thenReturn(CompletableFuture.completedFuture(null));
        when(dataRetrievalService.getCandles("INFY.NS")).thenReturn(BODY);
        mockSet();

        assertEquals("INFY.NS", candleService.getCandles(other).symbol());
    }

    @Test
    void testValkeyFailure() {
        when(valkey.get("candles:AAPL")).thenReturn(CompletableFuture.failedFuture(new RuntimeException("boom")));
        Instrument instrument = usInstrument();

        assertThrows(IllegalStateException.class, () -> candleService.getCandles(instrument));
    }

    @Test
    void testUnknownInstrumentIsNotFound() {
        UUID marketId = UUID.randomUUID();
        UUID instrumentId = UUID.randomUUID();
        when(instrumentRepo.findByInstrumentIdAndExchange_Market_MarketId(instrumentId, marketId))
                .thenReturn(Optional.empty());

        ResponseStatusException e = assertThrows(ResponseStatusException.class,
                () -> candleService.getCandles(marketId, instrumentId));
        assertEquals(HttpStatus.NOT_FOUND, e.getStatusCode());
    }

    @Test
    void testRuntimeFailureBecomesServiceUnavailable() throws Exception {
        UUID marketId = UUID.randomUUID();
        UUID instrumentId = UUID.randomUUID();
        mockCached(null);
        Instrument instrument = usInstrument();
        when(instrumentRepo.findByInstrumentIdAndExchange_Market_MarketId(instrumentId, marketId))
                .thenReturn(Optional.of(instrument));
        when(dataRetrievalService.getCandles("AAPL")).thenThrow(new RestClientException("down"));

        ResponseStatusException e = assertThrows(ResponseStatusException.class,
                () -> candleService.getCandles(marketId, instrumentId));
        assertEquals(HttpStatus.SERVICE_UNAVAILABLE, e.getStatusCode());
    }

    @Test
    void testKnownInstrumentReturnsCandles() throws Exception {
        UUID marketId = UUID.randomUUID();
        UUID instrumentId = UUID.randomUUID();
        CandleHistory cached = history(TODAY);
        mockCached(cached);
        Instrument instrument = usInstrument();
        when(instrumentRepo.findByInstrumentIdAndExchange_Market_MarketId(instrumentId, marketId))
                .thenReturn(Optional.of(instrument));

        assertEquals(cached, candleService.getCandles(marketId, instrumentId));
    }

    @Test
    void testResponseStatusExceptionPassesThrough() {
        UUID marketId = UUID.randomUUID();
        UUID instrumentId = UUID.randomUUID();
        Instrument instrument = instrument("AAPL", Region.US, AssetClass.EQUITY, "NASDAQ");
        when(instrumentRepo.findByInstrumentIdAndExchange_Market_MarketId(instrumentId, marketId))
                .thenReturn(Optional.of(instrument));
        when(priceService.reformatSymbols(any(), any(), any(), any()))
                .thenThrow(new ResponseStatusException(HttpStatus.BAD_REQUEST));

        ResponseStatusException e = assertThrows(ResponseStatusException.class,
                () -> candleService.getCandles(marketId, instrumentId));

        assertEquals(HttpStatus.BAD_REQUEST, e.getStatusCode());
    }

    @Test
    @SuppressWarnings("unchecked")
    void testInterruptedWhileContactingValkey() throws Exception {
        CompletableFuture<String> future = mock(CompletableFuture.class);
        when(future.get()).thenThrow(new InterruptedException());
        when(valkey.get("candles:AAPL")).thenReturn(future);
        Instrument instrument = usInstrument();

        assertThrows(IllegalStateException.class, () -> candleService.getCandles(instrument));
        assertTrue(Thread.interrupted());
    }

    @Test
    void testMalformedCachedJson() {
        when(valkey.get("candles:AAPL")).thenReturn(CompletableFuture.completedFuture("not json"));
        Instrument instrument = usInstrument();

        IllegalStateException e = assertThrows(IllegalStateException.class,
                () -> candleService.getCandles(instrument));

        assertTrue(e.getMessage().startsWith("Could not process candle data"));
    }

    @Test
    void testIndianEquityPicksNseSuffixRegardlessOfOrder() {
        Instrument nse = instrument("INFY", Region.IN, AssetClass.EQUITY, "NSE India");
        when(priceService.reformatSymbols(List.of("INFY"), Region.IN, AssetClass.EQUITY, Currency.USD))
                .thenReturn(List.of("INFY.BO", "INFY.NS"));
        when(valkey.get("candles:INFY.NS")).thenReturn(CompletableFuture.completedFuture(null));
        when(dataRetrievalService.getCandles("INFY.NS")).thenReturn(BODY);
        mockSet();

        assertEquals("INFY.NS", candleService.getCandles(nse).symbol());
    }

    @Test
    void testUkCryptoDoesNotUseYfinance() {
        Instrument crypto = instrument("BTC", Region.UK, AssetClass.CRYPTO, "LSE");
        when(priceService.reformatSymbols(List.of("BTC"), Region.UK, AssetClass.CRYPTO, Currency.USD))
                .thenReturn(List.of("X:BTC-USD"));
        when(valkey.get("candles:X:BTC-USD")).thenReturn(CompletableFuture.completedFuture(null));
        when(dataRetrievalService.getCandles("X:BTC-USD")).thenReturn(BODY);
        mockSet();

        assertEquals("X:BTC-USD", candleService.getCandles(crypto).symbol());
        verify(dataRetrievalService, never()).getUkCandles(any());
    }

    @Test
    void testIndianCryptoUsesFirstSymbol() {
        Instrument crypto = instrument("BTC", Region.IN, AssetClass.CRYPTO, "NSE India");
        when(priceService.reformatSymbols(List.of("BTC"), Region.IN, AssetClass.CRYPTO, Currency.USD))
                .thenReturn(List.of("X:BTC-USD"));
        when(valkey.get("candles:X:BTC-USD")).thenReturn(CompletableFuture.completedFuture(null));
        when(dataRetrievalService.getCandles("X:BTC-USD")).thenReturn(BODY);
        mockSet();

        assertEquals("X:BTC-USD", candleService.getCandles(crypto).symbol());
    }

    @org.junit.jupiter.params.ParameterizedTest
    @org.junit.jupiter.params.provider.ValueSource(strings = {"null", "{}"})
    void testMissingCandleDataIsAnIncompleteResponse(String body) {
        mockCachedNothing();
        when(dataRetrievalService.getCandles("AAPL")).thenReturn(body);
        Instrument instrument = usInstrument();

        assertThrows(IllegalStateException.class, () -> candleService.getCandles(instrument));
    }

    private void mockCachedNothing() {
        when(valkey.get("candles:AAPL")).thenReturn(CompletableFuture.completedFuture(null));
    }
}
