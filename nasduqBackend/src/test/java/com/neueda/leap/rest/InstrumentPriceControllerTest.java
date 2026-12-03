package com.neueda.leap.rest;

import com.neueda.leap.dtos.InstrumentPriceResponse;
import com.neueda.leap.service.CurrentUserProvider;
import com.neueda.leap.service.InstrumentPriceService;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.webmvc.test.autoconfigure.WebMvcTest;
import org.springframework.http.HttpStatus;
import org.springframework.test.context.bean.override.mockito.MockitoBean;
import org.springframework.test.web.servlet.MockMvc;
import org.springframework.web.server.ResponseStatusException;

import java.math.BigDecimal;
import java.time.Instant;
import java.util.UUID;

import static org.mockito.Mockito.when;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

@WebMvcTest(InstrumentPriceController.class)
class InstrumentPriceControllerTest {

    private final UUID INSTRUMENT = new UUID(6767, 6767);
    private final UUID WRONG_INSTRUMENT = new UUID(67, 7);
        private final UUID MARKET = new UUID(7, 6);

    @Autowired
    private MockMvc mockMvc;
    @MockitoBean
    private InstrumentPriceService instrumentPriceService;
    @MockitoBean
    private CurrentUserProvider currentUserProvider;

    @Test
    void testGetPrice() throws Exception {
        when(instrumentPriceService.getPrice(MARKET, INSTRUMENT)).thenReturn(
                new InstrumentPriceResponse(new BigDecimal("150.25"), "USD", Instant.parse("2026-01-01T00:00:00Z")));

        mockMvc.perform(get("/markets/" + MARKET + "/instruments/" + INSTRUMENT + "/price"))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.price").value(150.25))
                .andExpect(jsonPath("$.currency").value("USD"));
    }

    @Test
    void testGetPriceUnknownInstrument() throws Exception {
        when(instrumentPriceService.getPrice(MARKET, WRONG_INSTRUMENT))
                .thenThrow(new ResponseStatusException(HttpStatus.NOT_FOUND));

        mockMvc.perform(get("/markets/" + MARKET + "/instruments/" + WRONG_INSTRUMENT + "/price"))
                .andExpect(status().isNotFound());
    }

    @Test
    void testGetPriceUnavailable() throws Exception {
        when(instrumentPriceService.getPrice(MARKET, INSTRUMENT))
                .thenThrow(new ResponseStatusException(HttpStatus.SERVICE_UNAVAILABLE));

        mockMvc.perform(get("/markets/" + MARKET + "/instruments/" + INSTRUMENT + "/price"))
                .andExpect(status().isServiceUnavailable());
    }
}
