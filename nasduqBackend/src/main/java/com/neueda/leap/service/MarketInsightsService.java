package com.neueda.leap.service;

import com.neueda.leap.DTOs.MarketSnapshotResponse;
import com.neueda.leap.DTOs.NewsResponse;
import com.neueda.leap.repo.MarketPriceRepo;
import com.neueda.leap.repo.NewsRepo;
import lombok.AllArgsConstructor;
import org.springframework.data.domain.PageRequest;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.math.BigDecimal;
import java.math.RoundingMode;
import java.util.List;

@Service
@AllArgsConstructor
public class MarketInsightsService {
    private final MarketPriceRepo marketPriceRepo;
    private final NewsRepo newsRepo;

    @Transactional(readOnly = true)
    public List<MarketSnapshotResponse> getSnapshot() {
        return marketPriceRepo.findLatestMoves().stream()
                .map(move -> new MarketSnapshotResponse(
                        move.getSymbol(),
                        move.getCurrency(),
                        move.getPrice(),
                        percentChange(move.getPrice(), move.getPreviousClose())))
                .toList();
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
