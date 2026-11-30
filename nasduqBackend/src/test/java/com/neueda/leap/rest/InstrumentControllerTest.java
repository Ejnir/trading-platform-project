package com.neueda.leap.rest;

import com.neueda.leap.DTOs.InstrumentResponse;
import com.neueda.leap.enums.AssetClass;
import com.neueda.leap.enums.Currency;
import com.neueda.leap.service.CurrentUserProvider;
import com.neueda.leap.service.InstrumentService;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.webmvc.test.autoconfigure.WebMvcTest;
import org.springframework.http.HttpStatus;
import org.springframework.test.context.bean.override.mockito.MockitoBean;
import org.springframework.test.web.servlet.MockMvc;
import org.springframework.web.server.ResponseStatusException;

import java.math.BigDecimal;
import java.util.List;
import java.util.UUID;

import static org.mockito.Mockito.when;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

@WebMvcTest(InstrumentController.class)
class InstrumentControllerTest {

    private final UUID MARKET = new UUID(1, 1);
    private final UUID WRONG_MARKET = new UUID(67, 7);
    private final UUID INSTRUMENT = new UUID(6767, 6767);

    @Autowired
    private MockMvc mockMvc;
    @MockitoBean
    private InstrumentService instrumentService;
    @MockitoBean
    private CurrentUserProvider currentUserProvider;

    @BeforeEach
    void setUp() {
        when(currentUserProvider.getCurrentUserId()).thenReturn(new UUID(6, 7));
    }

    @Test
    void testGetTradableInstruments() throws Exception {
        when(instrumentService.getTradableInstruments(MARKET)).thenReturn(List.of(
                new InstrumentResponse(INSTRUMENT, "AAPL", "NASDAQ", "Apple",
                        AssetClass.EQUITY, Currency.USD, new BigDecimal("120"))));

        mockMvc.perform(get("/markets/" + MARKET + "/instruments"))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$[0].symbol").value("AAPL"))
                .andExpect(jsonPath("$[0].companyName").value("Apple"))
                .andExpect(jsonPath("$[0].latestPrice").value(120));
    }

    @Test
    void testUnknownMarket() throws Exception {
        when(instrumentService.getTradableInstruments(WRONG_MARKET))
                .thenThrow(new ResponseStatusException(HttpStatus.NOT_FOUND));

        mockMvc.perform(get("/markets/" + WRONG_MARKET + "/instruments"))
                .andExpect(status().isNotFound());
    }
}
