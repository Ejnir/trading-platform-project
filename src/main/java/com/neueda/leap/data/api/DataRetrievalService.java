package com.neueda.leap.data.api;

import org.springframework.stereotype.Service;
import org.springframework.web.client.RestClient;

@Service
public class DataRetrievalService {
    private static final String API_KEY =  System.getenv("API_KEY");
    private static final String BASE_STOCK_QUOTES_URI = "/v1/quotes?symbols=";
    private final RestClient restClient;

    public DataRetrievalService(RestClient.Builder builder) {
        this.restClient = builder
                .baseUrl("https://api.fauxnance.neueda.com")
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
