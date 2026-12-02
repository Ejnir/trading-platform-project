package com.neueda.leap.DTOs.data;

import com.fasterxml.jackson.annotation.JsonIgnoreProperties;

import java.util.List;

// Upstream envelope shared by fauxnance /v1/candles and the yfinance /candles route.
@JsonIgnoreProperties(ignoreUnknown = true)
public record CandleResponse(Data data) {

    @JsonIgnoreProperties(ignoreUnknown = true)
    public record Data(String symbol, String interval, String currency, List<Candle> candles) {
    }
}
