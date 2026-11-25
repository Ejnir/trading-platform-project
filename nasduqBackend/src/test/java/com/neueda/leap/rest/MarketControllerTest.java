package com.neueda.leap.rest;

import com.neueda.leap.DTOs.MarketResponse;
import com.neueda.leap.service.CurrentUserProvider;
import com.neueda.leap.service.MarketService;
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

@WebMvcTest(MarketController.class)
class MarketControllerTest {

    @Autowired
    private MockMvc mockMvc;
    @MockitoBean
    private MarketService marketService;
    @MockitoBean
    private CurrentUserProvider currentUserProvider;

    @BeforeEach
    void setUp() {
        when(currentUserProvider.getCurrentUserId()).thenReturn(new UUID(6, 7));
    }

    @Test
    void testGetMarkets() throws Exception {
        when(marketService.getMarkets()).thenReturn(List.of(
                new MarketResponse(new UUID(1, 1), "NASDAQ"),
                new MarketResponse(new UUID(2, 2), "NYSE")));

        mockMvc.perform(get("/markets"))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.length()").value(2))
                .andExpect(jsonPath("$[0].marketSymbol").value("NASDAQ"))
                .andExpect(jsonPath("$[1].marketSymbol").value("NYSE"));
    }

    @Test
    void testUnauthorized() throws Exception {
        when(currentUserProvider.getCurrentUserId())
                .thenThrow(new ResponseStatusException(HttpStatus.UNAUTHORIZED));

        mockMvc.perform(get("/markets")).andExpect(status().isUnauthorized());
    }
}
