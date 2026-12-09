package com.neueda.leap.service;

import com.neueda.leap.DTOs.InstrumentResponse;
import com.neueda.leap.DTOs.data.Quote;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import com.neueda.leap.entity.Instrument;
import com.neueda.leap.entity.MarketPrice;
import com.neueda.leap.repo.InstrumentRepo;
import com.neueda.leap.repo.MarketRepo;
import lombok.AllArgsConstructor;
import org.springframework.http.HttpStatus;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.web.server.ResponseStatusException;

import java.math.BigDecimal;
import java.util.Comparator;
import java.util.HashMap;
import java.util.List;
import java.util.Map;
import java.util.UUID;
import java.util.stream.Collectors;

@Service
@AllArgsConstructor
public class InstrumentService {
    private static final Logger log = LoggerFactory.getLogger(InstrumentService.class);
    private static final int BATCH_SIZE = 25;

    private final InstrumentRepo instrumentRepo;
    private final MarketRepo marketRepo;
    private final PriceService priceService;

    @Transactional(readOnly = true)
    public List<InstrumentResponse> getTradableInstruments(UUID marketId) {
        marketRepo.findById(marketId).orElseThrow(() -> new ResponseStatusException(
                HttpStatus.NOT_FOUND,
                "Market not found: " + marketId
        ));

        List<Instrument> instruments =
                instrumentRepo.findByTradableTrueAndExchange_Market_MarketIdOrderBySymbolAsc(marketId);
        Map<UUID, BigDecimal> livePrices = livePrices(instruments);
        return instruments.stream()
                .map(instrument -> toResponse(instrument, livePrices.get(instrument.getInstrumentId())))
                .toList();
    }

    // Quotes are fetched in batches; a failed batch falls back to the stored close for its instruments.
    private Map<UUID, BigDecimal> livePrices(List<Instrument> instruments) {
        Map<UUID, BigDecimal> prices = new HashMap<>();
        Map<List<Object>, List<Instrument>> groups = instruments.stream()
                .filter(i -> i.getExchange().getRegion() != null)
                .collect(Collectors.groupingBy(i -> List.of(
                        i.getExchange().getRegion(), i.getAssetClass(), i.getCurrency())));

        for (List<Instrument> group : groups.values()) {
            Instrument first = group.get(0);
            List<String> symbols = group.stream().map(Instrument::getSymbol).distinct().toList();
            Map<String, Quote> quotes = new HashMap<>();
            for (int start = 0; start < symbols.size(); start += BATCH_SIZE) {
                String[] batch = symbols.subList(start, Math.min(start + BATCH_SIZE, symbols.size()))
                        .toArray(String[]::new);
                try {
                    quotes.putAll(priceService.getStockInfo(
                            batch, first.getExchange().getRegion(), first.getAssetClass(), first.getCurrency()));
                } catch (RuntimeException e) {
                    log.warn("Live quotes unavailable for a batch ({})", e.getClass().getSimpleName());
                }
            }
            if (quotes.isEmpty()) {
                continue;
            }
            for (Instrument instrument : group) {
                Quote quote = priceService.pickQuote(instrument, quotes);
                if (quote != null && quote.getPrice() != null) {
                    prices.put(instrument.getInstrumentId(), quote.getPrice());
                }
            }
        }
        return prices;
    }

    private InstrumentResponse toResponse(Instrument instrument, BigDecimal livePrice) {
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
                livePrice != null ? livePrice : latestPrice == null ? null : latestPrice.getClosePrice()
        );
    }
}