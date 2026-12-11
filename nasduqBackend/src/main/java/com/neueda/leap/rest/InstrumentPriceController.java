package com.neueda.leap.rest;

import com.neueda.leap.dtos.InstrumentPriceResponse;
import com.neueda.leap.service.InstrumentPriceService;
import lombok.AllArgsConstructor;
import org.springframework.http.HttpStatus;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;
import org.springframework.web.server.ResponseStatusException;

import java.math.BigDecimal;
import java.util.List;
import java.util.Map;
import java.util.UUID;

@RestController
@RequestMapping("/markets/{marketId}/instruments")
@AllArgsConstructor
public class InstrumentPriceController {
    private final InstrumentPriceService instrumentPriceService;

    @GetMapping("/{instrumentId}/price")
    public InstrumentPriceResponse getPrice(@PathVariable UUID marketId, @PathVariable UUID instrumentId) {
        return instrumentPriceService.getPrice(marketId, instrumentId);
    }

    @GetMapping("/prices")
    public Map<UUID, BigDecimal> getPrices(
            @PathVariable UUID marketId,
            @RequestParam List<UUID> instrumentIds) {
        if (instrumentIds.isEmpty() || instrumentIds.size() > 25) {
            throw new ResponseStatusException(HttpStatus.BAD_REQUEST, "Provide between 1 and 25 instrumentIds");
        }
        return instrumentPriceService.getPrices(marketId, instrumentIds);
    }
}