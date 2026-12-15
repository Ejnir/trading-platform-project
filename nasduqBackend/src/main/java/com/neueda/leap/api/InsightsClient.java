package com.neueda.leap.api;

import java.time.Duration;
import java.util.Optional;

import org.springframework.beans.factory.annotation.Value;
import org.springframework.http.client.SimpleClientHttpRequestFactory;
import org.springframework.stereotype.Service;
import org.springframework.web.client.RestClient;

@Service
public class InsightsClient {
    private final RestClient restClient;

    public InsightsClient(RestClient.Builder builder, @Value("${insights.service.url}") String insightsUrl) {
        SimpleClientHttpRequestFactory factory = new SimpleClientHttpRequestFactory();
        factory.setConnectTimeout(Duration.ofSeconds(3));
        factory.setReadTimeout(Duration.ofSeconds(30));
        this.restClient = builder.clone()
                .baseUrl(insightsUrl)
                .requestFactory(factory)
                .build();
    }

    public String getDailyVolume(int days, String symbol) {
        return restClient.get()
                .uri(uriBuilder -> uriBuilder
                        .path("/insights/daily-volume")
                        .queryParam("days", days)
                        .queryParamIfPresent("symbol", Optional.ofNullable(symbol).filter(s -> !s.isBlank()))
                        .build())
                .retrieve()
                .body(String.class);
    }

        public String getFreshness() {
                return restClient.get()
                                .uri("/insights/freshness")
                                .retrieve()
                                .body(String.class);
        }

    public String getBuyerTypes(int days, String symbol) {
        return restClient.get()
                .uri(uriBuilder -> uriBuilder
                        .path("/insights/buyer-types")
                        .queryParam("days", days)
                        .queryParamIfPresent("symbol", Optional.ofNullable(symbol).filter(s -> !s.isBlank()))
                        .build())
                .retrieve()
                .body(String.class);
    }

    public String getTradingHours(int days, String market) {
        return restClient.get()
                .uri(uriBuilder -> uriBuilder
                        .path("/insights/trading-hours")
                        .queryParam("days", days)
                        .queryParamIfPresent("market", Optional.ofNullable(market).filter(m -> !m.isBlank()))
                        .build())
                .retrieve()
                .body(String.class);
    }

    public byte[] getDailyVolumePng(int days) {
        return restClient.get()
                .uri(uriBuilder -> uriBuilder
                        .path("/insights/daily-volume.png")
                        .queryParam("days", days)
                        .build())
                .retrieve()
                .body(byte[].class);
    }
}
