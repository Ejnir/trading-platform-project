package com.neueda.leap.service;

import com.fasterxml.jackson.databind.ObjectMapper;
import com.neueda.leap.dtos.NewsArticle;
import com.sun.net.httpserver.HttpServer;
import org.junit.jupiter.api.AfterEach;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.params.ParameterizedTest;
import org.junit.jupiter.params.provider.NullSource;
import org.junit.jupiter.params.provider.ValueSource;
import org.springframework.http.HttpStatus;
import org.springframework.web.client.RestClient;
import org.springframework.web.server.ResponseStatusException;

import java.io.IOException;
import java.net.InetSocketAddress;
import java.nio.charset.StandardCharsets;
import java.time.LocalDate;
import java.time.ZoneOffset;
import java.util.List;
import java.util.concurrent.atomic.AtomicInteger;
import java.util.concurrent.atomic.AtomicReference;
import java.util.stream.Collectors;
import java.util.stream.IntStream;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertNull;
import static org.junit.jupiter.api.Assertions.assertSame;
import static org.junit.jupiter.api.Assertions.assertThrows;
import static org.junit.jupiter.api.Assertions.assertTrue;

class NewsServiceTest {

    private HttpServer server;
    private String baseUrl;
    private final AtomicInteger requests = new AtomicInteger();
    private final AtomicReference<String> requestedUri = new AtomicReference<>();
    private final AtomicReference<String> requestedToken = new AtomicReference<>();
    private volatile int responseStatus = 200;
    private volatile String responseBody = "[]";

    @BeforeEach
    void startServer() throws IOException {
        server = HttpServer.create(new InetSocketAddress("127.0.0.1", 0), 0);
        server.createContext("/", exchange -> {
            requests.incrementAndGet();
            requestedUri.set(exchange.getRequestURI().toString());
            requestedToken.set(exchange.getRequestHeaders().getFirst("X-Finnhub-Token"));
            byte[] body = responseBody.getBytes(StandardCharsets.UTF_8);
            exchange.getResponseHeaders().add("Content-Type", "application/json");
            exchange.sendResponseHeaders(responseStatus, body.length);
            exchange.getResponseBody().write(body);
            exchange.close();
        });
        server.start();
        baseUrl = "http://127.0.0.1:" + server.getAddress().getPort();
    }

    @AfterEach
    void stopServer() {
        server.stop(0);
    }

    private NewsService service(String apiKey, long cacheSeconds) {
        return new NewsService(RestClient.builder(), new ObjectMapper(), baseUrl, apiKey, cacheSeconds);
    }

    private static String article(long id, String headline, String url, String image, long datetime) {
        return "{\"id\":" + id + ",\"headline\":\"" + headline + "\",\"summary\":\"  sum  \",\"source\":\"Src\","
                + "\"url\":\"" + url + "\",\"image\":\"" + image + "\",\"datetime\":" + datetime + "}";
    }

    @Test
    void testUnconfiguredServiceIsUnavailableWithoutCallingUpstream() {
        NewsService service = service("  ", 300);

        ResponseStatusException market = assertThrows(ResponseStatusException.class, service::getMarketNews);
        ResponseStatusException company = assertThrows(ResponseStatusException.class,
                () -> service.getCompanyNews("AAPL"));

        assertEquals(HttpStatus.SERVICE_UNAVAILABLE, market.getStatusCode());
        assertEquals(HttpStatus.SERVICE_UNAVAILABLE, company.getStatusCode());
        assertEquals(0, requests.get());
    }

    @Test
    void testMarketNewsIsFilteredSortedAndSanitised() {
        responseBody = "[" + String.join(",",
                article(1, "Older", "https://example.com/1", "https://img/1.png", 100),
                article(2, "Newest", "http://example.com/2", "data:image", 300),
                article(3, "", "https://example.com/3", "", 400),
                article(4, "Bad link", "ftp://example.com/4", "", 500),
                article(5, "Middle", "https://example.com/5", "https://img/5.png", 200)) + "]";

        List<NewsArticle> articles = service("token", 300).getMarketNews();

        assertEquals(List.of("Newest", "Middle", "Older"),
                articles.stream().map(NewsArticle::headline).toList());
        assertNull(articles.get(0).imageUrl());
        assertEquals("https://img/5.png", articles.get(1).imageUrl());
        assertEquals("sum", articles.get(0).summary());
        assertEquals("/news?category=general", requestedUri.get());
        assertEquals("token", requestedToken.get());
    }

    @Test
    void testMarketNewsIsCappedAtFortyNewestArticles() {
        responseBody = "[" + IntStream.rangeClosed(1, 50)
                .mapToObj(i -> article(i, "H" + i, "https://example.com/" + i, "", i))
                .collect(Collectors.joining(",")) + "]";

        List<NewsArticle> articles = service("token", 300).getMarketNews();

        assertEquals(40, articles.size());
        assertEquals(50, articles.get(0).publishedAt());
        assertEquals(11, articles.get(39).publishedAt());
    }

    @Test
    void testNonArrayResponseGivesNoArticles() {
        responseBody = "{\"error\":\"nope\"}";

        assertTrue(service("token", 300).getMarketNews().isEmpty());
    }

    @Test
    void testFreshCacheAvoidsSecondUpstreamCall() {
        responseBody = "[" + article(1, "Cached", "https://example.com/1", "", 1) + "]";
        NewsService service = service("token", 300);

        List<NewsArticle> first = service.getMarketNews();
        List<NewsArticle> second = service.getMarketNews();

        assertSame(first, second);
        assertEquals(1, requests.get());
    }

    @Test
    void testExpiredCacheIsRefetched() {
        NewsService service = service("token", 0);

        service.getMarketNews();
        service.getMarketNews();

        assertEquals(2, requests.get());
    }

    @Test
    void testCompanyNewsNormalisesSymbolAndRequestsLastWeek() {
        LocalDate today = LocalDate.now(ZoneOffset.UTC);

        service("token", 300).getCompanyNews(" aapl ");

        assertEquals("/company-news?symbol=AAPL&from=" + today.minusDays(7) + "&to=" + today, requestedUri.get());
    }

    @ParameterizedTest
    @NullSource
    @ValueSource(strings = {"", "   ", "bad symbol", "A$B", "TOOLONGSYMBOL1", "AAPL;DROP"})
    void testInvalidCompanySymbolIsRejectedWithoutCallingUpstream(String symbol) {
        NewsService service = service("token", 300);

        ResponseStatusException e = assertThrows(ResponseStatusException.class, () -> service.getCompanyNews(symbol));

        assertEquals(HttpStatus.BAD_REQUEST, e.getStatusCode());
        assertEquals(0, requests.get());
    }

    @Test
    void testCompanyNewsIsCachedPerSymbol() {
        NewsService service = service("token", 300);

        service.getCompanyNews("AAPL");
        service.getCompanyNews("aapl");
        service.getCompanyNews("MSFT");

        assertEquals(2, requests.get());
    }

    @Test
    void testUpstreamFailureWithoutCacheIsBadGateway() {
        responseStatus = 500;
        NewsService service = service("token", 300);

        ResponseStatusException e = assertThrows(ResponseStatusException.class, service::getMarketNews);

        assertEquals(HttpStatus.BAD_GATEWAY, e.getStatusCode());
    }

    @Test
    void testMalformedUpstreamBodyIsBadGateway() {
        responseBody = "not json";
        NewsService service = service("token", 300);

        ResponseStatusException e = assertThrows(ResponseStatusException.class, service::getMarketNews);

        assertEquals(HttpStatus.BAD_GATEWAY, e.getStatusCode());
    }

    @Test
    void testUpstreamFailureServesExpiredCache() {
        responseBody = "[" + article(1, "Old news", "https://example.com/1", "", 1) + "]";
        NewsService service = service("token", 0);
        List<NewsArticle> original = service.getMarketNews();
        responseStatus = 500;

        List<NewsArticle> fallback = service.getMarketNews();

        assertSame(original, fallback);
        assertEquals(2, requests.get());
    }

    @Test
    void testFullCacheEvictsCompanyEntriesButKeepsMarketNews() {
        NewsService service = service("token", 300);
        service.getMarketNews();
        for (int i = 0; i < 199; i++) {
            service.getCompanyNews("S" + i);
        }
        service.getCompanyNews("S199");
        int afterFill = requests.get();

        service.getMarketNews();
        assertEquals(afterFill, requests.get());

        service.getCompanyNews("S0");
        assertEquals(afterFill + 1, requests.get());
    }
}
