package com.neueda.leap.api;

import java.time.Duration;

import org.springframework.beans.factory.annotation.Value;
import org.springframework.http.client.SimpleClientHttpRequestFactory;
import org.springframework.stereotype.Service;
import org.springframework.web.client.RestClient;

@Service
public class DataRetrievalService {
    private final String API_KEY;
    private final String API_URL;

    private static final String BASE_STOCK_QUOTES_URI = "/v1/quotes";
    private static final String BASE_CANDLES_URI = "/v1/candles";
    private final RestClient restClient;
    private final RestClient candleRestClient;
    private final RestClient ukRestClient;

    public DataRetrievalService(
            RestClient.Builder builder,
            @Value("${stock.api.key}") String API_KEY,
            @Value("${stock.api.url}") String API_URL,
            @Value("${yfinance.service.url}") String yfinanceUrl
    ) {
        if (API_KEY == null || API_KEY.isBlank()) {
            throw new IllegalStateException("API_KEY must be set and non-blank");
        }
        if (API_URL == null || API_URL.isBlank()) {
            throw new IllegalStateException("API_URL must be set and non-blank");
        }
        this.API_KEY = API_KEY;
        this.API_URL = API_URL;
        // Cloned before the API key header is added below so the key is not sent to the yfinance service.
        SimpleClientHttpRequestFactory factory = new SimpleClientHttpRequestFactory();
        factory.setConnectTimeout(Duration.ofSeconds(3));
        factory.setReadTimeout(Duration.ofSeconds(30));
        this.ukRestClient = builder.clone()
                .baseUrl(yfinanceUrl)
                .requestFactory(factory)
                .build();
        this.candleRestClient = builder.clone()
                .baseUrl(API_URL)
                .defaultHeader("X-Api-Key", API_KEY)
                .requestFactory(factory)
                .build();
        this.restClient = builder
                .baseUrl(API_URL)
                .defaultHeader("X-Api-Key", API_KEY)
                .build();
    }

    // Symbols must already carry the .L suffix; response has the same shape as getItems().
    public String getUkItems(String[] symbols) {
        String queryParamSymbols = String.join(",", symbols);
        return ukRestClient.get()
                .uri(uriBuilder -> uriBuilder
                        .path("/quotes")
                        .queryParam("symbols", queryParamSymbols)
                        .build())
                .retrieve()
                .body(String.class);
    }

    // Defaults to the year ending today; the response is large so the read timeout is raised.
    public String getCandles(String symbol) {
        return candleRestClient.get()
                .uri(uriBuilder -> uriBuilder
                        .path(BASE_CANDLES_URI + "/{symbol}")
                        .queryParam("interval", "1d")
                        .build(symbol))
                .retrieve()
                .body(String.class);
    }

    // Symbol must already carry the .L suffix.
    public String getUkCandles(String symbol) {
        return ukRestClient.get()
                .uri(uriBuilder -> uriBuilder
                        .path("/candles")
                        .queryParam("symbol", symbol)
                        .build())
                .retrieve()
                .body(String.class);
    }

    public String getItems(String[] symbols) {
        String queryParamSymbols = String.join(",", symbols);
        return restClient.get()
                .uri(uriBuilder -> uriBuilder
                        .path(BASE_STOCK_QUOTES_URI)
                        .queryParam("symbols", queryParamSymbols)
                        .build())
                .retrieve()
                .body(String.class);
    }
}
