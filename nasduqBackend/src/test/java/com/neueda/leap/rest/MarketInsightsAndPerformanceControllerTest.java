package com.neueda.leap.rest;

import com.neueda.leap.dtos.MarketSnapshotResponse;
import com.neueda.leap.dtos.NewsResponse;
import com.neueda.leap.service.CurrentUserProvider;
import com.neueda.leap.service.MarketInsightsService;
import com.neueda.leap.service.PortfolioPerformanceService;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.webmvc.test.autoconfigure.WebMvcTest;
import org.springframework.http.HttpStatus;
import org.springframework.test.context.bean.override.mockito.MockitoBean;
import org.springframework.test.web.servlet.MockMvc;
import org.springframework.web.server.ResponseStatusException;

import java.math.BigDecimal;
import java.time.Instant;
import java.util.List;
import java.util.UUID;

import com.neueda.leap.dtos.PerformancePointResponse;

import static org.mockito.Mockito.verify;
import static org.mockito.Mockito.when;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

@WebMvcTest({MarketInsightsController.class, PerformanceController.class})
class MarketInsightsAndPerformanceControllerTest {

    private final UUID userId = new UUID(6, 7);
    private final UUID accountId = new UUID(7, 6);

    @Autowired
    private MockMvc mockMvc;
    @MockitoBean
    private MarketInsightsService marketInsightsService;
    @MockitoBean
    private PortfolioPerformanceService performanceService;
    @MockitoBean
    private CurrentUserProvider currentUserProvider;

    @BeforeEach
    void setUp() {
        when(currentUserProvider.getCurrentUserId()).thenReturn(userId);
    }

    @Test
    void testSnapshot() throws Exception {
        when(marketInsightsService.getSnapshot()).thenReturn(List.of(
                new MarketSnapshotResponse("AAPL", "USD", new BigDecimal("110"), new BigDecimal("10.00"))));

        mockMvc.perform(get("/markets/snapshot"))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$[0].symbol").value("AAPL"))
                .andExpect(jsonPath("$[0].changePercent").value(10.00));
    }

    @Test
    void testHeadlinesDefaultToTen() throws Exception {
        when(marketInsightsService.getNews(10)).thenReturn(List.of(
                new NewsResponse(new UUID(1, 1), "Markets rally", "Reuters", Instant.parse("2026-12-01T10:00:00Z"),
                        "https://example.com")));

        mockMvc.perform(get("/markets/headlines"))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$[0].headline").value("Markets rally"));
    }

    @Test
    void testHeadlinesPassTheRequestedLimit() throws Exception {
        mockMvc.perform(get("/markets/headlines").param("limit", "25")).andExpect(status().isOk());

        verify(marketInsightsService).getNews(25);
    }

    @Test
    void testHeadlinesRejectNonNumericLimit() throws Exception {
        mockMvc.perform(get("/markets/headlines").param("limit", "many")).andExpect(status().isBadRequest());
    }

    @Test
    void testPerformanceDefaultsToWeekAndUsesCurrentUser() throws Exception {
        when(performanceService.getPerformance(accountId, userId, "week", com.neueda.leap.enums.Currency.USD)).thenReturn(List.of(
                new PerformancePointResponse("2026-12-01", new BigDecimal("1100.50"))));

        mockMvc.perform(get("/accounts/" + accountId + "/performance"))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$[0].date").value("2026-12-01"))
                .andExpect(jsonPath("$[0].value").value(1100.50));
    }

    @Test
    void testPerformancePassesRange() throws Exception {
        mockMvc.perform(get("/accounts/" + accountId + "/performance").param("range", "year"))
                .andExpect(status().isOk());

        verify(performanceService).getPerformance(accountId, userId, "year", com.neueda.leap.enums.Currency.USD);
    }

    @Test
    void testPerformanceErrorsArePropagated() throws Exception {
        when(performanceService.getPerformance(accountId, userId, "decade", com.neueda.leap.enums.Currency.USD))
                .thenThrow(new ResponseStatusException(HttpStatus.BAD_REQUEST));

        mockMvc.perform(get("/accounts/" + accountId + "/performance").param("range", "decade"))
                .andExpect(status().isBadRequest());
    }
}
