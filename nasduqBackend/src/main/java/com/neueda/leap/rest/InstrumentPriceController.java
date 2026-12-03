package com.neueda.leap.rest;

import com.neueda.leap.dtos.InstrumentPriceResponse;
import com.neueda.leap.service.InstrumentPriceService;
import lombok.AllArgsConstructor;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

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
}