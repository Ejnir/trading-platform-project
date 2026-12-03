package com.neueda.leap.api;

import com.sun.net.httpserver.HttpServer;
import org.junit.jupiter.api.AfterEach;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.params.ParameterizedTest;
import org.junit.jupiter.params.provider.NullAndEmptySource;
import org.junit.jupiter.params.provider.ValueSource;
import org.springframework.web.client.HttpServerErrorException;
import org.springframework.web.client.RestClient;

import java.io.IOException;
import java.net.InetSocketAddress;
import java.nio.charset.StandardCharsets;
import java.util.concurrent.atomic.AtomicReference;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertNull;
import static org.junit.jupiter.api.Assertions.assertThrows;

class DataRetrievalServiceTest {

    private static final String API_KEY = "secret-key";

    private HttpServer server;
    private String baseUrl;
    private DataRetrievalService service;
    private final AtomicReference<String> requestedUri = new AtomicReference<>();
    private final AtomicReference<String> requestedApiKey = new AtomicReference<>();
    private volatile int responseStatus = 200;

    @BeforeEach
    void startServer() throws IOException {
        server = HttpServer.create(new InetSocketAddress("127.0.0.1", 0), 0);
        server.createContext("/", exchange -> {
            requestedUri.set(exchange.getRequestURI().toString());
            requestedApiKey.set(exchange.getRequestHeaders().getFirst("X-Api-Key"));
            byte[] body = "{\"ok\":true}".getBytes(StandardCharsets.UTF_8);
            exchange.getResponseHeaders().add("Content-Type", "application/json");
            exchange.sendResponseHeaders(responseStatus, body.length);
            exchange.getResponseBody().write(body);
            exchange.close();
        });
        server.start();
        baseUrl = "http://127.0.0.1:" + server.getAddress().getPort();
        service = new DataRetrievalService(RestClient.builder(), API_KEY, baseUrl, baseUrl);
    }

    @AfterEach
    void stopServer() {
        server.stop(0);
    }

    @Test
    void testGetItemsJoinsSymbolsAndSendsApiKey() {
        assertEquals("{\"ok\":true}", service.getItems(new String[] {"AAPL", "MSFT"}));
        assertEquals("/v1/quotes?symbols=AAPL,MSFT", requestedUri.get());
        assertEquals(API_KEY, requestedApiKey.get());
    }

    @Test
    void testGetCandlesRequestsDailyInterval() {
        assertEquals("{\"ok\":true}", service.getCandles("AAPL"));
        assertEquals("/v1/candles/AAPL?interval=1d", requestedUri.get());
        assertEquals(API_KEY, requestedApiKey.get());
    }

    @Test
    void testGetUkItemsDoesNotSendApiKey() {
        assertEquals("{\"ok\":true}", service.getUkItems(new String[] {"HSBA.L", "BP.L"}));
        assertEquals("/quotes?symbols=HSBA.L,BP.L", requestedUri.get());
        assertNull(requestedApiKey.get());
    }

    @Test
    void testGetUkCandlesDoesNotSendApiKey() {
        assertEquals("{\"ok\":true}", service.getUkCandles("HSBA.L"));
        assertEquals("/candles?symbol=HSBA.L", requestedUri.get());
        assertNull(requestedApiKey.get());
    }

    @Test
    void testErrorResponseIsPropagated() {
        responseStatus = 500;

        assertThrows(HttpServerErrorException.class, () -> service.getCandles("AAPL"));
    }

    @ParameterizedTest
    @NullAndEmptySource
    @ValueSource(strings = {"   "})
    void testBlankApiKeyIsRejected(String apiKey) {
        RestClient.Builder builder = RestClient.builder();

        assertThrows(IllegalStateException.class, () -> new DataRetrievalService(builder, apiKey, baseUrl, baseUrl));
    }

    @ParameterizedTest
    @NullAndEmptySource
    @ValueSource(strings = {"   "})
    void testBlankApiUrlIsRejected(String apiUrl) {
        RestClient.Builder builder = RestClient.builder();

        assertThrows(IllegalStateException.class, () -> new DataRetrievalService(builder, API_KEY, apiUrl, baseUrl));
    }
}
