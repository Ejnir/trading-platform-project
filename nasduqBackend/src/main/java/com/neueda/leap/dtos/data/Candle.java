package com.neueda.leap.dtos.data;

import com.fasterxml.jackson.annotation.JsonIgnoreProperties;

@JsonIgnoreProperties(ignoreUnknown = true)
public record Candle(
        String date,
        Double open,
        Double high,
        Double low,
        Double close,
        Double adjclose,
        Long volume,
        Boolean synthetic
) {
}
