package com.neueda.leap.rest;

import com.neueda.leap.dtos.data.AdjustedClosePoint;
import com.neueda.leap.service.CandleService;
import lombok.AllArgsConstructor;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

import java.util.UUID;
import java.util.List;

@RestController
@RequestMapping("/markets/{marketId}/instruments")
@AllArgsConstructor
public class CandleController {
    private final CandleService candleService;

    @GetMapping("/{instrumentId}/candles")
    public List<AdjustedClosePoint> getCandles(@PathVariable UUID marketId, @PathVariable UUID instrumentId) {
        return candleService.getCandles(marketId, instrumentId).candles().stream()
                .map(candle -> new AdjustedClosePoint(candle.date(), candle.adjclose()))
                .toList();
    }
}
