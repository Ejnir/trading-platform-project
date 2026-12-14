package com.neueda.leap.service;

import com.fasterxml.jackson.databind.ObjectMapper;
import com.neueda.leap.dtos.data.Quote;
import com.neueda.leap.api.DataRetrievalService;
import com.neueda.leap.entity.Instrument;
import com.neueda.leap.entity.StockExchange;
import com.neueda.leap.enums.AssetClass;
import com.neueda.leap.enums.Currency;
import com.neueda.leap.enums.Region;
import glide.api.GlideClient;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;
import org.springframework.web.client.RestClientException;

import java.math.BigDecimal;
import java.time.Instant;
import java.util.List;
import java.util.Map;
import java.util.concurrent.CompletableFuture;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertNull;
import static org.junit.jupiter.api.Assertions.assertThrows;
import static org.junit.jupiter.api.Assertions.assertTrue;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.ArgumentMatchers.eq;
import static org.mockito.Mockito.mock;
import static org.mockito.Mockito.never;
import static org.mockito.Mockito.verify;
import static org.mockito.Mockito.when;

@ExtendWith(MockitoExtension.class)
class PriceServiceTest {

    @Mock
    private GlideClient valkey;
    @Mock
    private DataRetrievalService dataRetrievalService;
    @Mock
    private PopularSymbolProvider popularSymbolProvider;

    private ObjectMapper objectMapper;
    private PriceService priceService;

    @BeforeEach
    void setUp() {
        objectMapper = new ObjectMapper().findAndRegisterModules();
        priceService = new PriceService(valkey, dataRetrievalService, 300, objectMapper, popularSymbolProvider, true);
    }

    private Quote quote(String symbol, Instant asOf) {
        Quote quote = new Quote();
        quote.setSymbol(symbol);
        quote.setPrice(new BigDecimal("150.25"));
        quote.setAsOf(asOf);
        return quote;
    }

    @Test
    void testReformatSymbolsUsEquity() {
        assertEquals(List.of("AAPL", "MSFT"),
                priceService.reformatSymbols(List.of("AAPL", "MSFT"), Region.US, AssetClass.EQUITY, Currency.USD));
    }

    @Test
    void testReformatSymbolsUsEtf() {
        assertEquals(List.of("AAA", "AGG"),
                priceService.reformatSymbols(List.of("AAA", "AGG"), Region.US, AssetClass.ETF, Currency.USD));
    }

    @Test
    void testReformatSymbolsIndianEquity() {
        assertEquals(List.of("INFY.NS", "INFY.BO"),
                priceService.reformatSymbols(List.of("INFY"), Region.IN, AssetClass.EQUITY, Currency.INR));
        assertEquals(List.of("INFY.NS"),
            priceService.reformatSymbols(List.of("INFY.NS"), Region.IN, AssetClass.EQUITY, Currency.INR));
        assertEquals(List.of("INFY.BO"),
            priceService.reformatSymbols(List.of("INFY.BO"), Region.IN, AssetClass.EQUITY, Currency.INR));
    }

    @Test
    void testReformatSymbolsCrypto() {
        assertEquals(List.of("X:BTC-USD"),
                priceService.reformatSymbols(List.of("BTC"), Region.US, AssetClass.CRYPTO, Currency.USD));
        assertEquals(List.of("X:ADA-USD"),
            priceService.reformatSymbols(List.of("ADA-USD"), Region.US, AssetClass.CRYPTO, Currency.USD));
        assertEquals(List.of("X:ADA-USD"),
            priceService.reformatSymbols(List.of("X:ADA-USD"), Region.US, AssetClass.CRYPTO, Currency.USD));
    }

    @Test
    void testReformatSymbolsFx() {
        assertEquals(List.of("FX:EURUSD"),
                priceService.reformatSymbols(List.of("EURUSD"), Region.US, AssetClass.FX, Currency.USD));
        assertEquals(List.of("FX:AUDUSD"),
            priceService.reformatSymbols(List.of("FX:AUDUSD"), Region.FX, AssetClass.FX, Currency.USD));
    }

    @Test
    void testReformatSymbolsUkEquity() {
        assertEquals(List.of("HSBA.L", "BP.L"),
                priceService.reformatSymbols(List.of("HSBA", "BP"), Region.UK, AssetClass.EQUITY, Currency.GBP));
    }

    @Test
    void testReformatSymbolsMultipleCryptoAndFx() {
        assertEquals(List.of("X:BTC-INR", "X:ETH-INR"),
                priceService.reformatSymbols(List.of("BTC", "ETH"), Region.US, AssetClass.CRYPTO, Currency.INR));
        assertEquals(List.of("FX:EURUSD", "FX:GBPUSD"),
                priceService.reformatSymbols(List.of("EURUSD", "GBPUSD"), Region.US, AssetClass.FX, Currency.USD));
    }

    @Test
    void testReformatSymbolsUsEquityReturnsIndependentList() {
        List<String> input = new java.util.ArrayList<>(List.of("AAPL"));
        List<String> result = priceService.reformatSymbols(input, Region.US, AssetClass.EQUITY, Currency.USD);
        result.add("MSFT");
        assertEquals(List.of("AAPL"), input);
    }

    @Test
    void testReformatSymbolsInvalidRegion() {
        List<String> symbols = List.of("AAPL");
        assertThrows(IllegalArgumentException.class,
                () -> priceService.reformatSymbols(symbols, null, AssetClass.EQUITY, Currency.USD));
    }

    @Test
    void testReformatSymbolsInvalidAssetClass() {
        List<String> symbols = List.of("AAPL");
        assertThrows(IllegalArgumentException.class,
                () -> priceService.reformatSymbols(symbols, Region.US, null, Currency.USD));
    }

    private String apiJson(String... entries) {
        return "{\"data\":{\"quotes\":[" + String.join(",", entries) + "]}}";
    }

    private String apiEntry(String resultSymbol, Quote quote) throws Exception {
        String symbol = resultSymbol == null ? "null" : "\"" + resultSymbol + "\"";
        return "{\"symbol\":" + symbol + ",\"quote\":" + objectMapper.writeValueAsString(quote) + "}";
    }

    private void mockMget(String... jsons) {
        when(valkey.mget(any(String[].class))).thenReturn(CompletableFuture.completedFuture(jsons));
    }

    private void mockSet() {
        when(valkey.set(any(String.class), any(String.class), any()))
                .thenReturn(CompletableFuture.completedFuture("OK"));
    }

    @Test
    void testGetStockInfoUncachedFetchesAndCaches() throws Exception {
        mockMget((String) null);
        when(dataRetrievalService.getItems(any()))
                .thenReturn(apiJson(apiEntry("AAPL", quote("AAPL", Instant.now()))));
        mockSet();

        Map<String, Quote> quotes = priceService.getStockInfo(
                new String[] {"AAPL"}, Region.US, AssetClass.EQUITY, Currency.USD);

        assertEquals(new BigDecimal("150.25"), quotes.get("AAPL").getPrice());
        verify(valkey).set(eq("AAPL"), any(String.class), any());
    }

    @Test
    void testGetStockInfoUkEquityUsesUkSource() throws Exception {
        mockMget((String) null);
        when(dataRetrievalService.getUkItems(any()))
                .thenReturn(apiJson(apiEntry("HSBA.L", quote("HSBA.L", Instant.now()))));
        mockSet();

        Map<String, Quote> quotes = priceService.getStockInfo(
                new String[] {"HSBA"}, Region.UK, AssetClass.EQUITY, Currency.GBP);

        assertTrue(quotes.containsKey("HSBA.L"));
        verify(dataRetrievalService).getUkItems(new String[] {"HSBA.L"});
        verify(dataRetrievalService, never()).getItems(any());
    }

    @Test
    void testGetStockInfoServesStaleCacheWhenSourceFails() throws Exception {
        Quote stale = quote("AAPL", Instant.now().minusSeconds(3600));
        mockMget(objectMapper.writeValueAsString(stale));
        when(dataRetrievalService.getItems(any())).thenThrow(new RestClientException("down"));

        Map<String, Quote> quotes = priceService.getStockInfo(
                new String[] {"AAPL"}, Region.US, AssetClass.EQUITY, Currency.USD);

        assertEquals(stale, quotes.get("AAPL"));
    }

    @Test
    void testGetStockInfoRethrowsWhenSourceFailsAndNoCache() {
        mockMget((String) null);
        when(dataRetrievalService.getItems(any())).thenThrow(new RestClientException("down"));
        String[] symbols = {"AAPL"};

        assertThrows(RestClientException.class,
                () -> priceService.getStockInfo(symbols, Region.US, AssetClass.EQUITY, Currency.USD));
    }

    @Test
    void testGetStockInfoIncompleteResponse() {
        mockMget((String) null);
        when(dataRetrievalService.getItems(any())).thenReturn("{\"data\":{}}");
        String[] symbols = {"AAPL"};

        assertThrows(IllegalStateException.class,
                () -> priceService.getStockInfo(symbols, Region.US, AssetClass.EQUITY, Currency.USD));
    }

    @Test
    void testGetStockInfoFallsBackToResultSymbolAndSkipsUnknown() throws Exception {
        mockMget((String) null);
        // Quote symbol is missing, so the result symbol is the cache key; OTHER was never fetched.
        when(dataRetrievalService.getItems(any())).thenReturn(apiJson(
                apiEntry("AAPL", quote(null, Instant.now())),
                apiEntry("OTHER", quote("OTHER", Instant.now())),
                "null",
                "{\"symbol\":\"AAPL\",\"quote\":null}"));
        mockSet();

        Map<String, Quote> quotes = priceService.getStockInfo(
                new String[] {"AAPL"}, Region.US, AssetClass.EQUITY, Currency.USD);

        assertEquals(1, quotes.size());
        assertTrue(quotes.containsKey("AAPL"));
        verify(valkey, never()).set(eq("OTHER"), any(String.class), any());
    }

    @Test
    void testGetStockInfoFillerIsCachedButNotReturned() throws Exception {
        mockMget(null, null);
        when(dataRetrievalService.getItems(any())).thenReturn(apiJson(
                apiEntry("AAPL", quote("AAPL", Instant.now())),
                apiEntry("MSFT", quote("MSFT", Instant.now()))));
        mockSet();

        Map<String, Quote> quotes = priceService.getStockInfo(
                new String[] {"AAPL"}, Region.US, AssetClass.EQUITY, Currency.USD, List.of("AAPL", "MSFT"));

        verify(dataRetrievalService).getItems(new String[] {"AAPL", "MSFT"});
        verify(valkey).set(eq("MSFT"), any(String.class), any());
        assertEquals(1, quotes.size());
        assertNull(quotes.get("MSFT"));
    }

    @Test
    void testGetStockInfoFreshFillerIsNotRefetched() throws Exception {
        mockMget(null, objectMapper.writeValueAsString(quote("MSFT", Instant.now())));
        when(dataRetrievalService.getItems(any()))
                .thenReturn(apiJson(apiEntry("AAPL", quote("AAPL", Instant.now()))));
        mockSet();

        priceService.getStockInfo(
                new String[] {"AAPL"}, Region.US, AssetClass.EQUITY, Currency.USD, List.of("MSFT"));

        verify(dataRetrievalService).getItems(new String[] {"AAPL"});
    }

    @Test
    void testGetStockInfoFillerCappedAtMaxSymbolsPerRequest() {
        List<String> filler = new java.util.ArrayList<>();
        String[] cached = new String[31];
        for (int i = 0; i < 30; i++) {
            filler.add("F" + i);
        }
        when(valkey.mget(any(String[].class))).thenReturn(CompletableFuture.completedFuture(cached));
        when(dataRetrievalService.getItems(any())).thenReturn(apiJson());

        priceService.getStockInfo(new String[] {"AAPL"}, Region.US, AssetClass.EQUITY, Currency.USD, filler);

        org.mockito.ArgumentCaptor<String[]> captor = org.mockito.ArgumentCaptor.forClass(String[].class);
        verify(dataRetrievalService).getItems(captor.capture());
        assertEquals(25, captor.getValue().length);
    }

    @Test
    void testGetStockInfoValkeyFailure() {
        when(valkey.mget(any(String[].class)))
                .thenReturn(CompletableFuture.failedFuture(new RuntimeException("boom")));
        String[] symbols = {"AAPL"};

        assertThrows(IllegalStateException.class,
                () -> priceService.getStockInfo(symbols, Region.US, AssetClass.EQUITY, Currency.USD));
    }

    @Test
    void testGetStockInfoEmptySymbols() {
        assertThrows(IllegalArgumentException.class,
                () -> priceService.getStockInfo(new String[0], Region.US, AssetClass.EQUITY, Currency.USD));
    }

    @Test
    void testGetStockInfoFreshCacheSkipsApi() throws Exception {
        Quote cached = quote("AAPL", Instant.now());
        when(valkey.mget(any(String[].class))).thenReturn(CompletableFuture.completedFuture(
            new String[] {objectMapper.writeValueAsString(cached)}));

        Map<String, Quote> quotes = priceService.getStockInfo(
                new String[] {"AAPL"}, Region.US, AssetClass.EQUITY, Currency.USD);

        assertEquals(cached, quotes.get("AAPL"));
        verify(dataRetrievalService, never()).getItems(any());
    }

    @Test
    void testGetStockInfoStaleCacheFetchesFromApi() throws Exception {
        Quote stale = quote("AAPL", Instant.now().minusSeconds(3600));
        when(valkey.mget(any(String[].class))).thenReturn(CompletableFuture.completedFuture(
            new String[] {objectMapper.writeValueAsString(stale)}));
        String apiJson = "{\"data\":{\"quotes\":[{\"symbol\":\"AAPL\",\"quote\":"
                + objectMapper.writeValueAsString(quote("AAPL", Instant.now())) + "}]}}";
        when(dataRetrievalService.getItems(any())).thenReturn(apiJson);
        when(valkey.set(any(String.class), any(String.class), any()))
                .thenReturn(CompletableFuture.completedFuture("OK"));

        Map<String, Quote> quotes = priceService.getStockInfo(
                new String[] {"AAPL"}, Region.US, AssetClass.EQUITY, Currency.USD);

        assertEquals(new BigDecimal("150.25"), quotes.get("AAPL").getPrice());
        verify(dataRetrievalService).getItems(new String[] {"AAPL"});
    }

    @Test
    void testGetInstrumentQuote() throws Exception {
        StockExchange exchange = new StockExchange();
        exchange.setRegion(Region.US);
        exchange.setName("NASDAQ");
        Instrument instrument = new Instrument();
        instrument.setSymbol("AAPL");
        instrument.setExchange(exchange);
        instrument.setAssetClass(AssetClass.EQUITY);
        instrument.setCurrency(Currency.USD);
        Quote cached = quote("AAPL", Instant.now());
        when(valkey.mget(any(String[].class))).thenReturn(CompletableFuture.completedFuture(
            new String[] {objectMapper.writeValueAsString(cached)}));

        assertEquals(cached, priceService.getInstrumentQuote(instrument));
    }

    private Instrument instrument(String symbol, Region region, String exchangeName) {
        StockExchange exchange = new StockExchange();
        exchange.setRegion(region);
        exchange.setName(exchangeName);
        Instrument instrument = new Instrument();
        instrument.setSymbol(symbol);
        instrument.setExchange(exchange);
        instrument.setAssetClass(AssetClass.EQUITY);
        instrument.setCurrency(Currency.USD);
        return instrument;
    }

    private void assertIndianQuoteSymbol(String exchangeName, String expectedSymbol) throws Exception {
        mockMget(objectMapper.writeValueAsString(quote("INFY.NS", Instant.now())),
                objectMapper.writeValueAsString(quote("INFY.BO", Instant.now())));

        Quote result = priceService.getInstrumentQuote(instrument("INFY", Region.IN, exchangeName));

        assertEquals(expectedSymbol, result.getSymbol());
    }

    @Test
    void testGetInstrumentQuoteIndianPrefersBse() throws Exception {
        assertIndianQuoteSymbol("BSE India", "INFY.BO");
    }

    @Test
    void testGetInstrumentQuoteIndianPrefersNse() throws Exception {
        assertIndianQuoteSymbol("nse", "INFY.NS");
    }

    @Test
    void testGetInstrumentQuoteIndianSuffixedSymbolDoesNotGetSuffixAppendedAgain() throws Exception {
        mockMget(objectMapper.writeValueAsString(quote("INFY.NS", Instant.now())));
        Instrument instrument = instrument("INFY.NS", Region.IN, "NSE");

        Quote result = priceService.getInstrumentQuote(instrument);

        assertEquals("INFY.NS", result.getSymbol());
        verify(dataRetrievalService, never()).getItems(any());
    }

    @Test
    void testGetInstrumentQuoteIndianUnknownExchangeUsesFirst() throws Exception {
        assertIndianQuoteSymbol("Other", "INFY.NS");
    }

    @Test
    void testGetInstrumentQuoteFallsBackToOtherIndianListing() throws Exception {
        mockMget(objectMapper.writeValueAsString(quote("INFY.NS", Instant.now())), null);
        when(dataRetrievalService.getItems(any())).thenReturn(apiJson());

        assertEquals("INFY.NS", priceService.getInstrumentQuote(instrument("INFY", Region.IN, "BSE")).getSymbol());
    }

    @Test
    void testGetInstrumentQuoteReturnsNullWhenNoQuote() {
        mockMget((String) null);
        when(dataRetrievalService.getItems(any())).thenReturn(apiJson());

        assertNull(priceService.getInstrumentQuote(instrument("AAPL", Region.US, "NASDAQ")));
    }

    @Test
    void testGetInstrumentQuoteUsesMatchingHeldInstrumentsAsFiller() throws Exception {
        mockMget(null, null);
        when(dataRetrievalService.getItems(any()))
                .thenReturn(apiJson(apiEntry("AAPL", quote("AAPL", Instant.now()))));
        mockSet();
        Instrument held = instrument("MSFT", Region.US, "NASDAQ");
        Instrument otherRegion = instrument("INFY", Region.IN, "NSE");

        priceService.getInstrumentQuote(instrument("AAPL", Region.US, "NASDAQ"), List.of(held, otherRegion));

        verify(dataRetrievalService).getItems(new String[] {"AAPL", "MSFT"});
    }

    @Test
    void testGetStockInfoMergesFreshAndStaleWhenSourceFails() throws Exception {
        Quote fresh = quote("AAPL", Instant.now());
        Quote stale = quote("MSFT", Instant.now().minusSeconds(3600));
        mockMget(objectMapper.writeValueAsString(fresh), objectMapper.writeValueAsString(stale));
        when(dataRetrievalService.getItems(any())).thenThrow(new RestClientException("down"));

        Map<String, Quote> quotes = priceService.getStockInfo(
                new String[] {"AAPL", "MSFT"}, Region.US, AssetClass.EQUITY, Currency.USD);

        assertEquals(fresh, quotes.get("AAPL"));
        assertEquals(stale, quotes.get("MSFT"));
    }

    @Test
    void testGetStockInfoKeepsStaleQuoteMissingFromResponse() throws Exception {
        Quote stale = quote("MSFT", Instant.now().minusSeconds(3600));
        mockMget(null, objectMapper.writeValueAsString(stale));
        when(dataRetrievalService.getItems(any()))
                .thenReturn(apiJson(apiEntry("AAPL", quote("AAPL", Instant.now()))));
        mockSet();

        Map<String, Quote> quotes = priceService.getStockInfo(
                new String[] {"AAPL", "MSFT"}, Region.US, AssetClass.EQUITY, Currency.USD);

        assertEquals(stale, quotes.get("MSFT"));
        assertEquals(new BigDecimal("150.25"), quotes.get("AAPL").getPrice());
    }

    @Test
    void testGetStockInfoMalformedCachedJson() {
        mockMget("not json");
        String[] symbols = {"AAPL"};

        RuntimeException e = assertThrows(RuntimeException.class,
                () -> priceService.getStockInfo(symbols, Region.US, AssetClass.EQUITY, Currency.USD));

        assertTrue(e.getMessage().startsWith("Symbol does not exist"));
    }

    @Test
    @SuppressWarnings("unchecked")
    void testGetStockInfoInterruptedWhileContactingValkey() throws Exception {
        CompletableFuture<String[]> future = mock(CompletableFuture.class);
        when(future.get()).thenThrow(new InterruptedException());
        when(valkey.mget(any(String[].class))).thenReturn(future);
        String[] symbols = {"AAPL"};

        assertThrows(IllegalStateException.class,
                () -> priceService.getStockInfo(symbols, Region.US, AssetClass.EQUITY, Currency.USD));
        assertTrue(Thread.interrupted());
    }

    @Test
    void testGetStockInfoMalformedFillerCacheIsRefetched() throws Exception {
        mockMget(null, "not json");
        when(dataRetrievalService.getItems(any()))
                .thenReturn(apiJson(apiEntry("AAPL", quote("AAPL", Instant.now()))));
        mockSet();

        priceService.getStockInfo(
                new String[] {"AAPL"}, Region.US, AssetClass.EQUITY, Currency.USD, List.of("MSFT"));

        verify(dataRetrievalService).getItems(new String[] {"AAPL", "MSFT"});
    }

    @Test
    void testGetStockInfoCachedQuoteWithoutTimestampIsStale() throws Exception {
        mockMget(objectMapper.writeValueAsString(quote("AAPL", null)));
        when(dataRetrievalService.getItems(any()))
                .thenReturn(apiJson(apiEntry("AAPL", quote("AAPL", Instant.now()))));
        mockSet();

        priceService.getStockInfo(new String[] {"AAPL"}, Region.US, AssetClass.EQUITY, Currency.USD);

        verify(dataRetrievalService).getItems(new String[] {"AAPL"});
    }

    @Test
    void testGetStockInfoNullCachedEntryIsRefetched() throws Exception {
        mockMget("null");
        when(dataRetrievalService.getItems(any()))
                .thenReturn(apiJson(apiEntry("AAPL", quote("AAPL", Instant.now()))));
        mockSet();

        Map<String, Quote> quotes = priceService.getStockInfo(
                new String[] {"AAPL"}, Region.US, AssetClass.EQUITY, Currency.USD);

        assertEquals(new BigDecimal("150.25"), quotes.get("AAPL").getPrice());
    }

    @Test
    void testGetStockInfoFutureDatedCachedQuoteIsNotFresh() throws Exception {
        mockMget(objectMapper.writeValueAsString(quote("AAPL", Instant.now().plusSeconds(3600))));
        when(dataRetrievalService.getItems(any()))
                .thenReturn(apiJson(apiEntry("AAPL", quote("AAPL", Instant.now()))));
        mockSet();

        priceService.getStockInfo(new String[] {"AAPL"}, Region.US, AssetClass.EQUITY, Currency.USD);

        verify(dataRetrievalService).getItems(new String[] {"AAPL"});
    }

    @org.junit.jupiter.params.ParameterizedTest
    @org.junit.jupiter.params.provider.ValueSource(strings = {"null", "{}", "{\"data\":{}}"})
    void testGetStockInfoIncompleteResponses(String body) {
        mockMget((String) null);
        when(dataRetrievalService.getItems(any())).thenReturn(body);
        String[] symbols = {"AAPL"};

        assertThrows(IllegalStateException.class,
                () -> priceService.getStockInfo(symbols, Region.US, AssetClass.EQUITY, Currency.USD));
    }

    @Test
    void testGetStockInfoDisabledFillerOnlyFetchesRequestedSymbols() throws Exception {
        PriceService noFiller = new PriceService(valkey, dataRetrievalService, 300, objectMapper,
                popularSymbolProvider, false);
        mockMget((String) null);
        when(dataRetrievalService.getItems(any()))
                .thenReturn(apiJson(apiEntry("AAPL", quote("AAPL", Instant.now()))));
        mockSet();

        noFiller.getStockInfo(
                new String[] {"AAPL"}, Region.US, AssetClass.EQUITY, Currency.USD, List.of("MSFT"));

        verify(dataRetrievalService).getItems(new String[] {"AAPL"});
    }

    @Test
    void testGetStockInfoUkQuotesIgnoreFiller() throws Exception {
        mockMget((String) null);
        when(dataRetrievalService.getUkItems(any()))
                .thenReturn(apiJson(apiEntry("HSBA.L", quote("HSBA.L", Instant.now()))));
        mockSet();

        priceService.getStockInfo(
                new String[] {"HSBA"}, Region.UK, AssetClass.EQUITY, Currency.GBP, List.of("BP"));

        verify(dataRetrievalService).getUkItems(new String[] {"HSBA.L"});
    }

    @Test
    void testGetStockInfoUkCryptoDoesNotUseYfinance() throws Exception {
        mockMget((String) null);
        when(dataRetrievalService.getItems(any()))
                .thenReturn(apiJson(apiEntry("X:BTC-USD", quote("X:BTC-USD", Instant.now()))));
        mockSet();

        priceService.getStockInfo(new String[] {"BTC"}, Region.UK, AssetClass.CRYPTO, Currency.USD);

        verify(dataRetrievalService).getItems(new String[] {"X:BTC-USD"});
        verify(dataRetrievalService, never()).getUkItems(any());
    }

    @Test
    void testGetStockInfoSkipsQuotesWithoutAnyUsableSymbol() throws Exception {
        mockMget((String) null);
        when(dataRetrievalService.getItems(any()))
                .thenReturn(apiJson(apiEntry(null, quote(null, Instant.now()))));

        Map<String, Quote> quotes = priceService.getStockInfo(
                new String[] {"AAPL"}, Region.US, AssetClass.EQUITY, Currency.USD);

        assertTrue(quotes.isEmpty());
        verify(valkey, never()).set(any(String.class), any(String.class), any());
    }

    @Test
    void testGetInstrumentQuoteFillerOnlyUsesHeldInstrumentsOfSameKind() throws Exception {
        mockMget(null, null);
        when(dataRetrievalService.getItems(any()))
                .thenReturn(apiJson(apiEntry("AAPL", quote("AAPL", Instant.now()))));
        mockSet();
        Instrument otherCurrency = instrument("SAP", Region.US, "NASDAQ");
        otherCurrency.setCurrency(Currency.GBP);
        Instrument otherAssetClass = instrument("BTC", Region.US, "NASDAQ");
        otherAssetClass.setAssetClass(AssetClass.CRYPTO);
        Instrument sameKind = instrument("MSFT", Region.US, "NASDAQ");

        priceService.getInstrumentQuote(instrument("AAPL", Region.US, "NASDAQ"),
                List.of(otherCurrency, otherAssetClass, sameKind));

        verify(dataRetrievalService).getItems(new String[] {"AAPL", "MSFT"});
    }

    @Test
    void testGetInstrumentQuoteIndianCryptoHasNoListingPreference() throws Exception {
        Instrument crypto = instrument("BTC", Region.IN, "NSE");
        crypto.setAssetClass(AssetClass.CRYPTO);
        Quote cached = quote("X:BTC-USD", Instant.now());
        mockMget(objectMapper.writeValueAsString(cached));

        assertEquals(cached, priceService.getInstrumentQuote(crypto));
    }
}
