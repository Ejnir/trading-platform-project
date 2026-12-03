package com.neueda.leap.service;

import com.neueda.leap.DTOs.InstrumentPriceResponse;
import com.neueda.leap.DTOs.data.Quote;
import com.neueda.leap.entity.Instrument;
import com.neueda.leap.repo.InstrumentRepo;
import lombok.AllArgsConstructor;
import org.springframework.http.HttpStatus;
import org.springframework.stereotype.Service;
import org.springframework.web.server.ResponseStatusException;

import java.util.List;
import java.util.UUID;

@Service
@AllArgsConstructor
public class InstrumentPriceService {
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
}