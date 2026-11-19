package com.neueda.leap.rest;

import com.neueda.leap.DTOs.InstrumentResponse;
import com.neueda.leap.service.InstrumentService;
import lombok.AllArgsConstructor;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

import java.util.List;
import java.util.UUID;

@RestController
@RequestMapping("/markets/{marketId}/instruments")
@AllArgsConstructor
public class InstrumentController {
    private final InstrumentService instrumentService;

    @GetMapping
    public List<InstrumentResponse> getTradableInstruments(@PathVariable UUID marketId) {
        return instrumentService.getTradableInstruments(marketId);
    }
}