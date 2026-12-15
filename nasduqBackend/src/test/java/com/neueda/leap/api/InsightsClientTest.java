package com.neueda.leap.api;

import com.sun.net.httpserver.HttpServer;
import org.junit.jupiter.api.AfterEach;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.springframework.web.client.HttpServerErrorException;
import org.springframework.web.client.RestClient;

import java.io.IOException;
import java.net.InetSocketAddress;
import java.nio.charset.StandardCharsets;
import java.util.concurrent.atomic.AtomicReference;

import static org.junit.jupiter.api.Assertions.assertArrayEquals;
import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertThrows;

class InsightsClientTest {

    private HttpServer server;
    private InsightsClient client;
    private final AtomicReference<String> requestedUri = new AtomicReference<>();
    private volatile int responseStatus = 200;
    private volatile byte[] responseBody = new byte[0];

    @BeforeEach
    void startServer() throws IOException {
        server = HttpServer.create(new InetSocketAddress("127.0.0.1", 0), 0);
        server.createContext("/", exchange -> {
            requestedUri.set(exchange.getRequestURI().toString());
            exchange.sendResponseHeaders(responseStatus, responseBody.length == 0 ? -1 : responseBody.length);
            if (responseBody.length > 0) {
                exchange.getResponseBody().write(responseBody);
            }
            exchange.close();
        });
        server.start();
        client = new InsightsClient(RestClient.builder(), "http://127.0.0.1:" + server.getAddress().getPort());
    }

    @AfterEach
    void stopServer() {
        server.stop(0);
    }

    @Test
    void testGetDailyVolumeWithoutSymbolOmitsSymbolParam() {
        responseBody = "{\"labels\":[]}".getBytes(StandardCharsets.UTF_8);

        assertEquals("{\"labels\":[]}", client.getDailyVolume(30, null));
        assertEquals("/insights/daily-volume?days=30", requestedUri.get());
    }

    @Test
    void testGetFreshness() {
        responseBody = "{\"lastSuccessfulSync\":null}".getBytes(StandardCharsets.UTF_8);

        assertEquals("{\"lastSuccessfulSync\":null}", client.getFreshness());
        assertEquals("/insights/freshness", requestedUri.get());
    }

    @Test
    void testGetDailyVolumeBlankSymbolIsTreatedAsAll() {
        client.getDailyVolume(7, "  ");

        assertEquals("/insights/daily-volume?days=7", requestedUri.get());
    }

    @Test
    void testGetDailyVolumeSendsSymbol() {
        client.getDailyVolume(7, "AAPL");

        assertEquals("/insights/daily-volume?days=7&symbol=AAPL", requestedUri.get());
    }

    @Test
    void testGetBuyerTypesSendsDaysAndSymbol() {
        responseBody = "{\"newCustomers\":[1]}".getBytes(StandardCharsets.UTF_8);

        assertEquals("{\"newCustomers\":[1]}", client.getBuyerTypes(90, "HSBA"));
        assertEquals("/insights/buyer-types?days=90&symbol=HSBA", requestedUri.get());
    }

    @Test
    void testGetBuyerTypesOmitsMissingOrBlankSymbol() {
        client.getBuyerTypes(90, null);
        assertEquals("/insights/buyer-types?days=90", requestedUri.get());

        client.getBuyerTypes(90, " ");
        assertEquals("/insights/buyer-types?days=90", requestedUri.get());
    }

    @Test
    void testGetTradingHoursSendsMarketOnlyWhenGiven() {
        client.getTradingHours(30, "IN");
        assertEquals("/insights/trading-hours?days=30&market=IN", requestedUri.get());

        client.getTradingHours(30, "");
        assertEquals("/insights/trading-hours?days=30", requestedUri.get());

        client.getTradingHours(30, null);
        assertEquals("/insights/trading-hours?days=30", requestedUri.get());
    }

    @Test
    void testGetDailyVolumePngReturnsRawBytes() {
        byte[] png = {(byte) 0x89, 'P', 'N', 'G', 0, 1, 2};
        responseBody = png;

        assertArrayEquals(png, client.getDailyVolumePng(14));
        assertEquals("/insights/daily-volume.png?days=14", requestedUri.get());
    }

    @Test
    void testServiceErrorIsPropagated() {
        responseStatus = 500;

        assertThrows(HttpServerErrorException.class, () -> client.getBuyerTypes(30, null));
    }
}
