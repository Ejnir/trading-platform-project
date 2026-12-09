package com.neueda.leap.service;

import com.neueda.leap.DTOs.MarketSnapshotResponse;
import com.neueda.leap.DTOs.NewsResponse;
import com.neueda.leap.DTOs.data.Quote;
import com.neueda.leap.enums.AssetClass;
import com.neueda.leap.enums.Currency;
import com.neueda.leap.enums.Region;
import com.neueda.leap.repo.MarketPriceRepo;
import com.neueda.leap.repo.NewsRepo;
import lombok.AllArgsConstructor;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.data.domain.PageRequest;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.math.BigDecimal;
import java.math.RoundingMode;
import java.util.Collections;
import java.util.List;
import java.util.Map;

@Service
@AllArgsConstructor
public class MarketInsightsService {
    private static final Logger log = LoggerFactory.getLogger(MarketInsightsService.class);

    private final MarketPriceRepo marketPriceRepo;
    private final NewsRepo newsRepo;
    private final PriceService priceService;

    // Live quotes (with their cached change) are preferred; stored closes are the fallback per symbol.
    @Transactional(readOnly = true)
    public List<MarketSnapshotResponse> getSnapshot() {
        List<MarketPriceRepo.PriceMove> moves = marketPriceRepo.findLatestMoves();
        Map<String, Quote> liveQuotes = liveQuotes(moves);
        return moves.stream().filter(move -> move.getPrice() != null || liveQuotes.get(move.getSymbol()) != null).map(move -> {
            Quote quote = liveQuotes.get(move.getSymbol());
            if (quote == null) {
                return new MarketSnapshotResponse(move.getSymbol(), move.getCurrency(), move.getPrice(),
                        percentChange(move.getPrice(), move.getPreviousClose()));
            }
            return new MarketSnapshotResponse(
                    move.getSymbol(),
                    quote.getCurrency() != null ? quote.getCurrency() : move.getCurrency(),
                    quote.getPrice(),
                    quotePercentChange(quote, move.getPreviousClose()));
        }).toList();
    }

    private Map<String, Quote> liveQuotes(List<MarketPriceRepo.PriceMove> moves) {
        if (moves.isEmpty()) {
            return Collections.emptyMap();
        }
        try {
            return priceService.getStockInfo(
                    moves.stream().map(MarketPriceRepo.PriceMove::getSymbol).toArray(String[]::new),
                    Region.US, AssetClass.EQUITY, Currency.USD);
        } catch (RuntimeException e) {
            log.warn("Live market snapshot unavailable ({}); serving stored closes", e.getClass().getSimpleName());
            return Collections.emptyMap();
        }
    }

    private static BigDecimal quotePercentChange(Quote quote, BigDecimal storedPreviousClose) {
        if (quote.getChangePercent() != null) {
            return BigDecimal.valueOf(quote.getChangePercent()).setScale(2, RoundingMode.HALF_UP);
        }
        if (quote.getPreviousClose() != null) {
            return percentChange(quote.getPrice(), BigDecimal.valueOf(quote.getPreviousClose()));
        }
        return percentChange(quote.getPrice(), storedPreviousClose);
    }

    @Transactional(readOnly = true)
    public List<NewsResponse> getNews(int limit) {
        int size = Math.min(Math.max(limit, 1), 50);
        return newsRepo.findAllByOrderByPublishedAtDesc(PageRequest.of(0, size)).stream()
                .map(NewsResponse::from)
                .toList();
    }

    private static BigDecimal percentChange(BigDecimal price, BigDecimal previousClose) {
        if (previousClose == null || previousClose.signum() == 0) {
            return BigDecimal.ZERO;
        }
        return price.subtract(previousClose)
                .multiply(BigDecimal.valueOf(100))
                .divide(previousClose, 2, RoundingMode.HALF_UP);
    }
}
