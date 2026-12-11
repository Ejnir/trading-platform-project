package com.neueda.leap.service;

import com.neueda.leap.dtos.InstrumentPriceResponse;
import com.neueda.leap.dtos.data.Quote;
import com.neueda.leap.entity.Instrument;
import com.neueda.leap.enums.AssetClass;
import com.neueda.leap.enums.Region;
import com.neueda.leap.repo.InstrumentRepo;
import lombok.AllArgsConstructor;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.http.HttpStatus;
import org.springframework.stereotype.Service;
import org.springframework.web.server.ResponseStatusException;

import java.util.List;
import java.util.UUID;
import java.util.Map;
import java.util.HashMap;
import java.math.BigDecimal;
import java.util.stream.Collectors;

@Service
@AllArgsConstructor
public class InstrumentPriceService {
    private static final Logger log = LoggerFactory.getLogger(InstrumentPriceService.class);
    private static final int MAX_API_SYMBOLS_PER_REQUEST = 25;
    private static final int MAX_INDIAN_EQUITIES_PER_REQUEST = MAX_API_SYMBOLS_PER_REQUEST / 2;

    private final InstrumentRepo instrumentRepo;
    private final PriceService priceService;
    private final HoldingService holdingService;
    private final CurrentUserProvider currentUserProvider;

    // Filler is best-effort, so a missing user or holdings lookup failure must not fail the price request.
    private List<Instrument> heldInstruments() {
        try {
            return holdingService.getHeldInstrumentsForUser(currentUserProvider.getCurrentUserId());
        } catch (RuntimeException e) {
            return List.of();
        }
    }

    public InstrumentPriceResponse getPrice(UUID marketId, UUID instrumentId) {
        Instrument instrument = instrumentRepo.findByInstrumentIdAndExchange_Market_MarketId(instrumentId, marketId)
                .orElseThrow(() -> new ResponseStatusException(
                        HttpStatus.NOT_FOUND, "Instrument not found in market: " + instrumentId));

        try {
            Quote quote = priceService.getInstrumentQuote(instrument, heldInstruments());
            if (quote == null || quote.getPrice() == null) {
                throw new ResponseStatusException(HttpStatus.SERVICE_UNAVAILABLE, "Price is unavailable");
            }
            return new InstrumentPriceResponse(quote.getPrice(), quote.getCurrency(), quote.getAsOf());
        } catch (ResponseStatusException exception) {
            throw exception;
        } catch (RuntimeException exception) {
            throw new ResponseStatusException(HttpStatus.SERVICE_UNAVAILABLE, "Price service is unavailable", exception);
        }
    }

    public Map<UUID, BigDecimal> getPrices(UUID marketId, List<UUID> instrumentIds) {
        List<Instrument> instruments = instrumentRepo
                .findByInstrumentIdInAndExchange_Market_MarketId(instrumentIds, marketId);
        Map<UUID, BigDecimal> prices = new HashMap<>();
        Map<List<Object>, List<Instrument>> groups = instruments.stream()
                .collect(Collectors.groupingBy(i -> List.of(
                        i.getExchange().getRegion(), i.getAssetClass(), i.getCurrency())));

        for (List<Instrument> group : groups.values()) {
            Instrument first = group.get(0);
                int batchSize = first.getExchange().getRegion() == Region.IN
                    && first.getAssetClass() == AssetClass.EQUITY
                    ? MAX_INDIAN_EQUITIES_PER_REQUEST
                    : MAX_API_SYMBOLS_PER_REQUEST;
                List<String> symbols = group.stream().map(Instrument::getSymbol).distinct().toList();
                for (int start = 0; start < symbols.size(); start += batchSize) {
                List<String> batchSymbols = symbols.subList(start, Math.min(start + batchSize, symbols.size()));
                List<Instrument> batch = group.stream().filter(i -> batchSymbols.contains(i.getSymbol())).toList();
                try {
                    Map<String, Quote> quotes = priceService.getStockInfo(
                        batchSymbols.toArray(String[]::new),
                            first.getExchange().getRegion(), first.getAssetClass(), first.getCurrency());
                    int resolved = 0;
                    for (Instrument instrument : batch) {
                        Quote quote = priceService.pickQuote(instrument, quotes);
                        if (quote != null && quote.getPrice() != null) {
                            prices.put(instrument.getInstrumentId(), quote.getPrice());
                            resolved++;
                        }
                    }
                    if (resolved == 0) {
                        log.warn("No live quotes resolved for batch: region={}, assetClass={}, currency={}, symbols={}",
                            first.getExchange().getRegion(), first.getAssetClass(), first.getCurrency(), batchSymbols);
                    }
                } catch (RuntimeException ignored) {
                    // Live prices are best-effort; the instrument list keeps its stored close when a quote source fails.
                        log.warn("Live quote batch failed: region={}, assetClass={}, currency={}, symbols={}, cause={}",
                            first.getExchange().getRegion(), first.getAssetClass(), first.getCurrency(),
                            batchSymbols, ignored.getClass().getSimpleName());
                }
            }
        }
        return prices;
    }
}