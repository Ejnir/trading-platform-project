package com.neueda.leap.service;

import com.neueda.leap.dtos.InstrumentResponse;
import com.neueda.leap.entity.Instrument;
import com.neueda.leap.entity.MarketPrice;
import com.neueda.leap.repo.InstrumentRepo;
import com.neueda.leap.repo.MarketRepo;
import lombok.AllArgsConstructor;
import org.springframework.http.HttpStatus;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.web.server.ResponseStatusException;

import java.util.Comparator;
import java.util.List;
import java.util.UUID;

@Service
@AllArgsConstructor
public class InstrumentService {
    private final InstrumentRepo instrumentRepo;
    private final MarketRepo marketRepo;

    @Transactional(readOnly = true)
    public List<InstrumentResponse> getTradableInstruments(UUID marketId) {
        marketRepo.findById(marketId).orElseThrow(() -> new ResponseStatusException(
                HttpStatus.NOT_FOUND,
                "Market not found: " + marketId
        ));

        List<Instrument> instruments =
                instrumentRepo.findByTradableTrueAndExchange_Market_MarketIdOrderBySymbolAsc(marketId);
        return instruments.stream()
                .map(this::toResponse)
                .toList();
    }

    private InstrumentResponse toResponse(Instrument instrument) {
        MarketPrice latestPrice = instrument.getMarketPrices().stream()
                .max(Comparator.comparing(price -> price.getId().getPriceDate()))
                .orElse(null);

        return new InstrumentResponse(
                instrument.getInstrumentId(),
                instrument.getSymbol(),
                instrument.getExchange().getName(),
                instrument.getCompany() == null ? null : instrument.getCompany().getName(),
                instrument.getAssetClass(),
                instrument.getCurrency(),
                latestPrice == null ? null : latestPrice.getClosePrice()
        );
    }
}