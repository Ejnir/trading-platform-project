package com.neueda.leap.dtos;

import com.fasterxml.jackson.annotation.JsonIgnoreProperties;
import com.neueda.leap.dtos.data.Candle;

import java.util.List;

// cachedOn is the UTC date (YYYY-MM-DD) the candles were fetched; it is also the cache freshness marker.
@JsonIgnoreProperties(ignoreUnknown = true)
public record CandleHistory(
        String symbol,
        String currency,
        String cachedOn,
        List<Candle> candles
) {
}
