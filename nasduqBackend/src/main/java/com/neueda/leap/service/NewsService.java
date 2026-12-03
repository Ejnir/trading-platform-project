package com.neueda.leap.service;

import com.fasterxml.jackson.databind.JsonNode;
import com.fasterxml.jackson.databind.ObjectMapper;
import com.neueda.leap.DTOs.NewsArticle;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.http.HttpStatus;
import org.springframework.http.client.SimpleClientHttpRequestFactory;
import org.springframework.stereotype.Service;
import org.springframework.web.client.RestClient;
import org.springframework.web.server.ResponseStatusException;

import java.time.Duration;
import java.time.LocalDate;
import java.time.ZoneOffset;
import java.util.ArrayList;
import java.util.List;
import java.util.Locale;
import java.util.Map;
import java.util.concurrent.ConcurrentHashMap;
import java.util.regex.Pattern;

/** Finnhub market and company news, cached in memory so the API key and rate limit stay protected. */
@Service
public class NewsService {
    private static final Logger log = LoggerFactory.getLogger(NewsService.class);
    private static final Pattern SYMBOL = Pattern.compile("^[A-Z0-9.\\-]{1,12}$");
    private static final int MAX_ARTICLES = 40;
    private static final int MAX_CACHE_ENTRIES = 200;
    private static final int COMPANY_LOOKBACK_DAYS = 7;

    private record Cached(List<NewsArticle> articles, long fetchedAtMillis) {
    }

    private final RestClient client;
    private final ObjectMapper objectMapper;
    private final boolean configured;
    private final long ttlMillis;
    private final Map<String, Cached> cache = new ConcurrentHashMap<>();

    public NewsService(
            RestClient.Builder builder,
            ObjectMapper objectMapper,
            @Value("${finnhub.api.url}") String apiUrl,
            @Value("${finnhub.api.key:}") String apiKey,
            @Value("${finnhub.news.cache-seconds:300}") long cacheSeconds) {
        SimpleClientHttpRequestFactory factory = new SimpleClientHttpRequestFactory();
        factory.setConnectTimeout(Duration.ofSeconds(3));
        factory.setReadTimeout(Duration.ofSeconds(10));
        this.client = builder.clone()
                .baseUrl(apiUrl)
                .defaultHeader("X-Finnhub-Token", apiKey)
                .requestFactory(factory)
                .build();
        this.objectMapper = objectMapper;
        this.configured = apiKey != null && !apiKey.isBlank();
        this.ttlMillis = cacheSeconds * 1000;
    }

    public List<NewsArticle> getMarketNews() {
        return cached("market", () -> client.get()
                .uri(uri -> uri.path("/news").queryParam("category", "general").build())
                .retrieve()
                .body(String.class));
    }

    public List<NewsArticle> getCompanyNews(String symbol) {
        String normalized = symbol == null ? "" : symbol.trim().toUpperCase(Locale.ROOT);
        if (!SYMBOL.matcher(normalized).matches()) {
            throw new ResponseStatusException(HttpStatus.BAD_REQUEST);
        }
        LocalDate today = LocalDate.now(ZoneOffset.UTC);
        return cached("company:" + normalized, () -> client.get()
                .uri(uri -> uri.path("/company-news")
                        .queryParam("symbol", normalized)
                        .queryParam("from", today.minusDays(COMPANY_LOOKBACK_DAYS))
                        .queryParam("to", today)
                        .build())
                .retrieve()
                .body(String.class));
    }

    private List<NewsArticle> cached(String key, java.util.function.Supplier<String> fetch) {
        if (!configured) {
            throw new ResponseStatusException(HttpStatus.SERVICE_UNAVAILABLE);
        }
        long now = System.currentTimeMillis();
        Cached hit = cache.get(key);
        if (hit != null && now - hit.fetchedAtMillis() < ttlMillis) {
            return hit.articles();
        }
        try {
            List<NewsArticle> articles = parse(fetch.get());
            if (cache.size() >= MAX_CACHE_ENTRIES) {
                cache.keySet().removeIf(k -> !k.equals("market") && !k.equals(key));
            }
            cache.put(key, new Cached(articles, now));
            return articles;
        } catch (Exception e) {
            log.warn("Finnhub news fetch failed for {}: {}", key, e.getMessage());
            if (hit != null) {
                return hit.articles();
            }
            throw new ResponseStatusException(HttpStatus.BAD_GATEWAY);
        }
    }

    private List<NewsArticle> parse(String body) throws java.io.IOException {
        JsonNode root = objectMapper.readTree(body);
        List<NewsArticle> articles = new ArrayList<>();
        if (root == null || !root.isArray()) {
            return articles;
        }
        for (JsonNode n : root) {
            String headline = n.path("headline").asText("").trim();
            String url = n.path("url").asText("");
            if (headline.isEmpty() || !url.startsWith("https://") && !url.startsWith("http://")) {
                continue;
            }
            String image = n.path("image").asText("");
            articles.add(new NewsArticle(
                    n.path("id").asLong(),
                    headline,
                    n.path("summary").asText("").trim(),
                    n.path("source").asText(""),
                    url,
                    image.startsWith("http") ? image : null,
                    n.path("datetime").asLong()));
        }
        articles.sort((a, b) -> Long.compare(b.publishedAt(), a.publishedAt()));
        return articles.size() > MAX_ARTICLES ? List.copyOf(articles.subList(0, MAX_ARTICLES)) : List.copyOf(articles);
    }
}
