package com.neueda.leap.service;

import com.neueda.leap.dtos.InstrumentPriceResponse;
import com.neueda.leap.dtos.data.Quote;
import com.neueda.leap.entity.Instrument;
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
import java.util.UUID;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertThrows;
import static org.mockito.Mockito.when;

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
