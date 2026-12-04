package com.neueda.leap.rest;

import com.neueda.leap.dtos.CandleHistory;
import com.neueda.leap.dtos.data.Candle;
import com.neueda.leap.service.CandleService;
import com.neueda.leap.service.CurrentUserProvider;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.webmvc.test.autoconfigure.WebMvcTest;
import org.springframework.http.HttpStatus;
import org.springframework.test.context.bean.override.mockito.MockitoBean;
import org.springframework.test.web.servlet.MockMvc;
import org.springframework.web.server.ResponseStatusException;

import java.util.List;
import java.util.UUID;

import static org.mockito.Mockito.when;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

@WebMvcTest(CandleController.class)
class CandleControllerTest {

    private final UUID marketId = new UUID(1, 1);
    private final UUID instrumentId = new UUID(2, 2);

    @Autowired
    private MockMvc mockMvc;
    @MockitoBean
    private CandleService candleService;
    @MockitoBean
    private CurrentUserProvider currentUserProvider;

    @BeforeEach
    void setUp() {
        when(currentUserProvider.getCurrentUserId()).thenReturn(new UUID(6, 7));
    }

    private String url() {
        return "/markets/" + marketId + "/instruments/" + instrumentId + "/candles";
    }

    @Test
    void testOnlyDateAndAdjustedCloseAreReturned() throws Exception {
        when(candleService.getCandles(marketId, instrumentId)).thenReturn(new CandleHistory("AAPL", "USD", "2026-12-03",
                List.of(new Candle("2026-12-01", 1.0, 2.0, 0.5, 1.5, 1.4, 1000L, false),
                        new Candle("2026-12-02", 1.5, 2.5, 1.0, 2.0, 1.9, 2000L, false))));

        mockMvc.perform(get(url()))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.length()").value(2))
                .andExpect(jsonPath("$[0].date").value("2026-12-01"))
                .andExpect(jsonPath("$[0].adjclose").value(1.4))
                .andExpect(jsonPath("$[1].adjclose").value(1.9))
                .andExpect(jsonPath("$[0].close").doesNotExist())
                .andExpect(jsonPath("$[0].volume").doesNotExist());
    }

    @Test
    void testNoCandlesGivesAnEmptyList() throws Exception {
        when(candleService.getCandles(marketId, instrumentId))
                .thenReturn(new CandleHistory("AAPL", "USD", "2026-12-03", List.of()));

        mockMvc.perform(get(url()))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.length()").value(0));
    }

    @Test
    void testUnknownInstrumentIsNotFound() throws Exception {
        when(candleService.getCandles(marketId, instrumentId))
                .thenThrow(new ResponseStatusException(HttpStatus.NOT_FOUND));

        mockMvc.perform(get(url())).andExpect(status().isNotFound());
    }

    @Test
    void testMalformedIdsAreABadRequest() throws Exception {
        mockMvc.perform(get("/markets/not-a-uuid/instruments/" + instrumentId + "/candles"))
                .andExpect(status().isBadRequest());
    }
}
