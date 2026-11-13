package com.neueda.leap.data.api;

import org.springframework.beans.factory.annotation.Value;
import org.springframework.stereotype.Service;
import org.springframework.web.client.RestClient;

@Service
public class DataRetrievalService {
    private final String API_KEY;
    private final String API_URL;

    private static final String BASE_STOCK_QUOTES_URI = "/v1/quotes";
    private final RestClient restClient;

    public DataRetrievalService(
            RestClient.Builder builder,
            @Value("${stock.api.key}") String API_KEY,
            @Value("${stock.api.url}") String API_URL
    ) {
        this.API_KEY = API_KEY;
        this.API_URL = API_URL;
        this.restClient = builder
                .baseUrl(API_URL)
                .defaultHeader("X-Api-Key", API_KEY)
                .build();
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
