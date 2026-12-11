package com.neueda.leap.service;

import com.neueda.leap.dtos.InstrumentPriceResponse;
import com.neueda.leap.dtos.data.Quote;
import com.neueda.leap.entity.Instrument;
import com.neueda.leap.entity.StockExchange;
import com.neueda.leap.enums.AssetClass;
import com.neueda.leap.enums.Currency;
import com.neueda.leap.enums.Region;
import com.neueda.leap.repo.InstrumentRepo;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;
import org.springframework.http.HttpStatus;
import org.springframework.web.server.ResponseStatusException;

import java.math.BigDecimal;
import java.time.Instant;
import java.util.Optional;
import java.util.List;
import java.util.Map;
import java.util.UUID;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertThrows;
import static org.mockito.Mockito.when;
import static org.mockito.Mockito.times;
import static org.mockito.Mockito.verify;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.ArgumentMatchers.anyMap;
import static org.mockito.ArgumentMatchers.eq;

@ExtendWith(MockitoExtension.class)
class InstrumentPriceServiceTest {

    private final UUID instrumentId = new UUID(6767, 6767);
    private final UUID wrongInstrumentId = new UUID(67, 7);
    private final UUID marketId = new UUID(7, 6);
    private final UUID otherMarketId = new UUID(6, 7);

    @Mock
    private InstrumentRepo instrumentRepo;
    @Mock
    private PriceService priceService;
    @Mock
    private HoldingService holdingService;
    @Mock
    private CurrentUserProvider currentUserProvider;

    private Instrument instrument;
    private InstrumentPriceService instrumentPriceService;

    @BeforeEach
    void setUp() {
        instrument = new Instrument();
        instrument.setInstrumentId(instrumentId);
        instrumentPriceService = new InstrumentPriceService(
            instrumentRepo, priceService, holdingService, currentUserProvider);
    }

    private HttpStatus statusOf(UUID id) {
        ResponseStatusException e = assertThrows(ResponseStatusException.class,
                () -> instrumentPriceService.getPrice(marketId, id));
        return HttpStatus.valueOf(e.getStatusCode().value());
    }

    @Test
    void testGetPrice() {
        Instant asOf = Instant.parse("2026-01-01T00:00:00Z");
        Quote quote = new Quote();
        quote.setPrice(new BigDecimal("150.25"));
        quote.setCurrency("USD");
        quote.setAsOf(asOf);
        when(instrumentRepo.findByInstrumentIdAndExchange_Market_MarketId(instrumentId, marketId)).thenReturn(Optional.of(instrument));
        when(priceService.getInstrumentQuote(org.mockito.ArgumentMatchers.eq(instrument),
            org.mockito.ArgumentMatchers.anyCollection())).thenReturn(quote);

        assertEquals(new InstrumentPriceResponse(new BigDecimal("150.25"), "USD", asOf),
                instrumentPriceService.getPrice(marketId, instrumentId));
        assertEquals(HttpStatus.NOT_FOUND, statusOf(wrongInstrumentId));
    }

    @Test
    void testGetPriceUnavailableWhenQuoteMissing() {
        when(instrumentRepo.findByInstrumentIdAndExchange_Market_MarketId(instrumentId, marketId)).thenReturn(Optional.of(instrument));
        when(priceService.getInstrumentQuote(org.mockito.ArgumentMatchers.eq(instrument),
            org.mockito.ArgumentMatchers.anyCollection())).thenReturn(null);

        assertEquals(HttpStatus.SERVICE_UNAVAILABLE, statusOf(instrumentId));
    }

        @Test
        void testInstrumentMustBelongToRequestedMarket() {
        when(instrumentRepo.findByInstrumentIdAndExchange_Market_MarketId(instrumentId, otherMarketId))
            .thenReturn(Optional.empty());

        ResponseStatusException exception = assertThrows(ResponseStatusException.class,
            () -> instrumentPriceService.getPrice(otherMarketId, instrumentId));

        assertEquals(HttpStatus.NOT_FOUND, HttpStatus.valueOf(exception.getStatusCode().value()));
        }

    @Test
    void testGetPriceUnavailableWhenQuoteHasNoPrice() {
        when(instrumentRepo.findByInstrumentIdAndExchange_Market_MarketId(instrumentId, marketId)).thenReturn(Optional.of(instrument));
        when(priceService.getInstrumentQuote(org.mockito.ArgumentMatchers.eq(instrument),
            org.mockito.ArgumentMatchers.anyCollection())).thenReturn(new Quote());

        assertEquals(HttpStatus.SERVICE_UNAVAILABLE, statusOf(instrumentId));
    }

    @Test
    void testGetPriceUnavailableWhenPriceServiceFails() {
        when(instrumentRepo.findByInstrumentIdAndExchange_Market_MarketId(instrumentId, marketId)).thenReturn(Optional.of(instrument));
        when(priceService.getInstrumentQuote(org.mockito.ArgumentMatchers.eq(instrument),
            org.mockito.ArgumentMatchers.anyCollection())).thenThrow(new IllegalStateException("valkey down"));

        assertEquals(HttpStatus.SERVICE_UNAVAILABLE, statusOf(instrumentId));
    }

        @Test
        void testGetPricesForInstrumentPage() {
        StockExchange exchange = new StockExchange();
        exchange.setName("NYSEArca");
        exchange.setRegion(Region.US);
        instrument.setSymbol("AAA");
        instrument.setAssetClass(AssetClass.ETF);
        instrument.setCurrency(Currency.USD);
        instrument.setExchange(exchange);
        Quote quote = quoteAt("101.25");
        when(instrumentRepo.findByInstrumentIdInAndExchange_Market_MarketId(List.of(instrumentId), marketId))
            .thenReturn(List.of(instrument));
        when(priceService.getStockInfo(any(String[].class), eq(Region.US), eq(AssetClass.ETF), eq(Currency.USD)))
            .thenReturn(Map.of("AAA", quote));
        when(priceService.pickQuote(eq(instrument), anyMap())).thenReturn(quote);

        assertEquals(Map.of(instrumentId, new BigDecimal("101.25")),
            instrumentPriceService.getPrices(marketId, List.of(instrumentId)));
        }

    @Test
    void testIndianEquityPageSplitsBeforeNseAndBseSymbolExpansion() {
        StockExchange exchange = new StockExchange();
        exchange.setName("NSE");
        exchange.setRegion(Region.IN);
        List<Instrument> indianInstruments = java.util.stream.IntStream.range(0, 13).mapToObj(index -> {
            Instrument item = new Instrument();
            item.setInstrumentId(UUID.randomUUID());
            item.setSymbol("IND" + index);
            item.setAssetClass(AssetClass.EQUITY);
            item.setCurrency(Currency.INR);
            item.setExchange(exchange);
            return item;
        }).toList();
        when(instrumentRepo.findByInstrumentIdInAndExchange_Market_MarketId(
                indianInstruments.stream().map(Instrument::getInstrumentId).toList(), marketId))
                .thenReturn(indianInstruments);
        when(priceService.getStockInfo(any(String[].class), eq(Region.IN), eq(AssetClass.EQUITY), eq(Currency.INR)))
                .thenAnswer(invocation -> {
                    String[] symbols = invocation.getArgument(0);
                    Map<String, Quote> quotes = new java.util.HashMap<>();
                    for (String symbol : symbols) {
                        quotes.put(symbol + ".NS", quoteAt("100"));
                        quotes.put(symbol + ".BO", quoteAt("100"));
                    }
                    return quotes;
                });
        when(priceService.pickQuote(any(Instrument.class), anyMap()))
                .thenReturn(quoteAt("100"));

        Map<UUID, BigDecimal> prices = instrumentPriceService.getPrices(
                marketId, indianInstruments.stream().map(Instrument::getInstrumentId).toList());

        assertEquals(13, prices.size());
        verify(priceService, times(2)).getStockInfo(
                any(String[].class), eq(Region.IN), eq(AssetClass.EQUITY), eq(Currency.INR));
    }

    private Quote quoteAt(String price) {
        Quote quote = new Quote();
        quote.setPrice(new BigDecimal(price));
        quote.setCurrency("USD");
        return quote;
    }

    @Test
    void testHeldInstrumentsOfTheCurrentUserAreUsedAsFiller() {
        UUID userId = new UUID(5, 5);
        Instrument held = new Instrument();
        held.setInstrumentId(new UUID(1, 1));
        when(currentUserProvider.getCurrentUserId()).thenReturn(userId);
        when(holdingService.getHeldInstrumentsForUser(userId)).thenReturn(java.util.List.of(held));
        when(instrumentRepo.findByInstrumentIdAndExchange_Market_MarketId(instrumentId, marketId))
                .thenReturn(Optional.of(instrument));
        when(priceService.getInstrumentQuote(instrument, java.util.List.of(held))).thenReturn(quoteAt("12.50"));

        assertEquals(new BigDecimal("12.50"), instrumentPriceService.getPrice(marketId, instrumentId).price());
    }

    @Test
    void testPriceIsStillReturnedWhenTheUserCannotBeIdentified() {
        when(currentUserProvider.getCurrentUserId()).thenThrow(new ResponseStatusException(HttpStatus.UNAUTHORIZED));
        when(instrumentRepo.findByInstrumentIdAndExchange_Market_MarketId(instrumentId, marketId))
                .thenReturn(Optional.of(instrument));
        when(priceService.getInstrumentQuote(instrument, java.util.List.of())).thenReturn(quoteAt("12.50"));

        assertEquals(new BigDecimal("12.50"), instrumentPriceService.getPrice(marketId, instrumentId).price());
    }

    @Test
    void testPriceIsStillReturnedWhenHoldingsCannotBeLoaded() {
        UUID userId = new UUID(5, 5);
        when(currentUserProvider.getCurrentUserId()).thenReturn(userId);
        when(holdingService.getHeldInstrumentsForUser(userId)).thenThrow(new IllegalStateException("db down"));
        when(instrumentRepo.findByInstrumentIdAndExchange_Market_MarketId(instrumentId, marketId))
                .thenReturn(Optional.of(instrument));
        when(priceService.getInstrumentQuote(instrument, java.util.List.of())).thenReturn(quoteAt("12.50"));

        assertEquals(new BigDecimal("12.50"), instrumentPriceService.getPrice(marketId, instrumentId).price());
    }
}
