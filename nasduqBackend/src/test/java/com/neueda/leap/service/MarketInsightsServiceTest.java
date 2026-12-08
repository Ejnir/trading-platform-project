package com.neueda.leap.service;

import com.neueda.leap.DTOs.MarketSnapshotResponse;
import com.neueda.leap.DTOs.data.Quote;
import com.neueda.leap.enums.AssetClass;
import com.neueda.leap.enums.Currency;
import com.neueda.leap.enums.Region;
import com.neueda.leap.repo.MarketPriceRepo;
import com.neueda.leap.repo.NewsRepo;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;

import java.math.BigDecimal;
import java.util.List;
import java.util.Map;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.ArgumentMatchers.eq;
import static org.mockito.Mockito.mock;
import static org.mockito.Mockito.when;

@ExtendWith(MockitoExtension.class)
class MarketInsightsServiceTest {

    @Mock
    private MarketPriceRepo marketPriceRepo;
    @Mock
    private NewsRepo newsRepo;
    @Mock
    private PriceService priceService;

    @Test
    void usesStoredPreviousCloseWhenLiveQuoteOmitsChangeData() {
        MarketPriceRepo.PriceMove move = mock(MarketPriceRepo.PriceMove.class);
        when(move.getSymbol()).thenReturn("GOOGL");
        when(move.getPreviousClose()).thenReturn(new BigDecimal("100.00"));
        when(marketPriceRepo.findLatestMoves()).thenReturn(List.of(move));

        Quote quote = new Quote();
        quote.setPrice(new BigDecimal("110.00"));
        quote.setCurrency("USD");
        when(priceService.getStockInfo(any(String[].class), eq(Region.US), eq(AssetClass.EQUITY), eq(Currency.USD)))
            .thenReturn(Map.of("GOOGL", quote));

        MarketInsightsService service = new MarketInsightsService(marketPriceRepo, newsRepo, priceService);

        assertEquals(List.of(new MarketSnapshotResponse(
                "GOOGL", "USD", new BigDecimal("110.00"), new BigDecimal("10.00"))),
                service.getSnapshot());
    }
}