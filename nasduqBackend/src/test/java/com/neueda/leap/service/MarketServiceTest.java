package com.neueda.leap.service;

import com.neueda.leap.DTOs.MarketResponse;
import com.neueda.leap.entity.Market;
import com.neueda.leap.repo.MarketRepo;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;
import org.springframework.test.util.ReflectionTestUtils;

import java.util.List;
import java.util.UUID;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertTrue;
import static org.mockito.Mockito.when;

@ExtendWith(MockitoExtension.class)
public class MarketServiceTest {

    private final UUID MARKET_1 = new UUID(1, 1);
    private final UUID MARKET_2 = new UUID(2, 2);

    @Mock
    private MarketRepo marketRepo;

    private Market market1;
    private Market market2;
    private MarketService marketService;

    @BeforeEach
    void setUp() {
        market1 = new Market();
        ReflectionTestUtils.setField(market1, "marketId", MARKET_1);
        market1.setMarketSymbol("NASDAQ");
        market2 = new Market();
        ReflectionTestUtils.setField(market2, "marketId", MARKET_2);
        market2.setMarketSymbol("NYSE");
        marketService = new MarketService(marketRepo);
    }

    @Test
    void testGetMarkets() {
        when(marketRepo.findAllByOrderByMarketSymbolAsc()).thenReturn(List.of(market1, market2));

        assertEquals(
                List.of(new MarketResponse(MARKET_1, "NASDAQ"), new MarketResponse(MARKET_2, "NYSE")),
                marketService.getMarkets());
    }

    @Test
    void testGetMarketsEmpty() {
        when(marketRepo.findAllByOrderByMarketSymbolAsc()).thenReturn(List.of());

        assertTrue(marketService.getMarkets().isEmpty());
    }
}
