package com.neueda.leap.service;

import com.fasterxml.jackson.databind.ObjectMapper;
import com.neueda.leap.DTOs.data.Quote;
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

import java.math.BigDecimal;
import java.time.Instant;
import java.util.List;
import java.util.Map;
import java.util.concurrent.CompletableFuture;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertThrows;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.Mockito.never;
import static org.mockito.Mockito.verify;
import static org.mockito.Mockito.when;

@ExtendWith(MockitoExtension.class)
public class PriceServiceTest {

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
    void testReformatSymbolsIndianEquity() {
        assertEquals(List.of("INFY.NS", "INFY.BO"),
                priceService.reformatSymbols(List.of("INFY"), Region.IN, AssetClass.EQUITY, Currency.INR));
    }

    @Test
    void testReformatSymbolsCrypto() {
        assertEquals(List.of("X:BTC-USD"),
                priceService.reformatSymbols(List.of("BTC"), Region.US, AssetClass.CRYPTO, Currency.USD));
    }

    @Test
    void testReformatSymbolsFx() {
        assertEquals(List.of("FX:EURUSD"),
                priceService.reformatSymbols(List.of("EURUSD"), Region.US, AssetClass.FX, Currency.USD));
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
}
