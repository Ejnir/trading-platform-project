package com.neueda.leap.service;

import com.neueda.leap.dtos.MarketSnapshotResponse;
import com.neueda.leap.dtos.NewsResponse;
import com.neueda.leap.dtos.data.Quote;
import com.neueda.leap.entity.NewsArticle;
import com.neueda.leap.enums.AssetClass;
import com.neueda.leap.enums.Currency;
import com.neueda.leap.enums.Region;
import com.neueda.leap.repo.MarketPriceRepo;
import com.neueda.leap.repo.MarketPriceRepo.PriceMove;
import com.neueda.leap.repo.NewsRepo;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.junit.jupiter.params.ParameterizedTest;
import org.junit.jupiter.params.provider.CsvSource;
import org.mockito.ArgumentCaptor;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;
import org.springframework.data.domain.Pageable;
import org.springframework.test.util.ReflectionTestUtils;

import java.math.BigDecimal;
import java.time.Instant;
import java.util.List;
import java.util.Map;
import java.util.UUID;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.ArgumentMatchers.eq;
import static org.mockito.Mockito.mock;
import static org.mockito.Mockito.verify;
import static org.mockito.Mockito.when;

@ExtendWith(MockitoExtension.class)
class MarketInsightsServiceTest {
    @Mock
    private MarketPriceRepo marketPriceRepo;
    @Mock
    private NewsRepo newsRepo;
    @Mock
    private PriceService priceService;

    private MarketInsightsService service;

    @BeforeEach
    void setUp() {
        service = new MarketInsightsService(marketPriceRepo, newsRepo, priceService);
    }

    @Test
    void usesStoredPreviousCloseWhenLiveQuoteOmitsChangeData() {
        PriceMove move = mock(PriceMove.class);
        when(move.getSymbol()).thenReturn("GOOGL");
        when(move.getPreviousClose()).thenReturn(new BigDecimal("100.00"));
        when(marketPriceRepo.findLatestMoves()).thenReturn(List.of(move));

        Quote quote = new Quote();
        quote.setPrice(new BigDecimal("110.00"));
        quote.setCurrency("USD");
        when(priceService.getStockInfo(any(String[].class), eq(Region.US), eq(AssetClass.EQUITY), eq(Currency.USD)))
                .thenReturn(Map.of("GOOGL", quote));

        assertEquals(List.of(new MarketSnapshotResponse(
                        "GOOGL", "USD", new BigDecimal("110.00"), new BigDecimal("10.00"))),
                service.getSnapshot());
    }

    private static PriceMove move(String symbol, String price, String previousClose) {
        return new PriceMove() {
            @Override
            public String getSymbol() {
                return symbol;
            }

            @Override
            public String getCurrency() {
                return "USD";
            }

            @Override
            public BigDecimal getPrice() {
                return new BigDecimal(price);
            }

            @Override
            public BigDecimal getPreviousClose() {
                return previousClose == null ? null : new BigDecimal(previousClose);
            }
        };
    }

    @ParameterizedTest
    @CsvSource({"110, 100, 10.00", "90, 100, -10.00", "100, 100, 0.00", "100, 3, 3233.33", "1.5, 1.2, 25.00"})
    void calculatesStoredPriceChangeToTwoPlaces(String price, String previous, String expected) {
        when(marketPriceRepo.findLatestMoves()).thenReturn(List.of(move("AAPL", price, previous)));

        assertEquals(new BigDecimal(expected), service.getSnapshot().get(0).changePercent());
    }

    @Test
    void missingOrZeroPreviousCloseGivesZeroChange() {
        when(marketPriceRepo.findLatestMoves()).thenReturn(List.of(move("AAA", "10", null), move("BBB", "10", "0")));

        List<MarketSnapshotResponse> snapshot = service.getSnapshot();

        assertEquals(BigDecimal.ZERO, snapshot.get(0).changePercent());
        assertEquals(BigDecimal.ZERO, snapshot.get(1).changePercent());
    }

    @Test
    void testSnapshotKeepsSymbolCurrencyAndPrice() {
        when(marketPriceRepo.findLatestMoves()).thenReturn(List.of(move("AAPL", "110", "100")));

        assertEquals(new MarketSnapshotResponse("AAPL", "USD", new BigDecimal("110"), new BigDecimal("10.00")),
                service.getSnapshot().get(0));
    }

    @ParameterizedTest
    @CsvSource({"-5, 1", "0, 1", "1, 1", "10, 10", "50, 50", "51, 50", "1000, 50"})
    void clampsNewsLimitBetweenOneAndFifty(int limit, int expectedSize) {
        when(newsRepo.findAllByOrderByPublishedAtDesc(any(Pageable.class))).thenReturn(List.of());

        service.getNews(limit);

        ArgumentCaptor<Pageable> pageable = ArgumentCaptor.forClass(Pageable.class);
        verify(newsRepo).findAllByOrderByPublishedAtDesc(pageable.capture());
        assertEquals(0, pageable.getValue().getPageNumber());
        assertEquals(expectedSize, pageable.getValue().getPageSize());
    }

    @Test
    void mapsNewsArticlesToResponses() {
        UUID id = new UUID(1, 1);
        Instant published = Instant.parse("2026-12-01T10:00:00Z");
        NewsArticle article = new NewsArticle();
        ReflectionTestUtils.setField(article, "newsId", id);
        article.setHeadline("Markets rally");
        article.setSource("Reuters");
        article.setPublishedAt(published);
        article.setUrl("https://example.com/rally");
        when(newsRepo.findAllByOrderByPublishedAtDesc(any(Pageable.class))).thenReturn(List.of(article));

        assertEquals(List.of(new NewsResponse(id, "Markets rally", "Reuters", published, "https://example.com/rally")),
                service.getNews(10));
    }
}
