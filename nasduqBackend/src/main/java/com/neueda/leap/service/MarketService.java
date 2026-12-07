package com.neueda.leap.service;

import com.neueda.leap.dtos.MarketResponse;
import com.neueda.leap.repo.MarketRepo;
import lombok.AllArgsConstructor;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.util.List;

@Service
@AllArgsConstructor
public class MarketService {
    private final MarketRepo marketRepo;

    @Transactional(readOnly = true)
    public List<MarketResponse> getMarkets() {
        return marketRepo.findAllByOrderByMarketSymbolAsc().stream()
                .map(MarketResponse::from)
                .toList();
    }
}