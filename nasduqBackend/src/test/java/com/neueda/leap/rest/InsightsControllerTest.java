package com.neueda.leap.rest;

import com.neueda.leap.api.InsightsClient;
import com.neueda.leap.service.CurrentUserProvider;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.webmvc.test.autoconfigure.WebMvcTest;
import org.springframework.http.HttpStatus;
import org.springframework.http.MediaType;
import org.springframework.test.context.bean.override.mockito.MockitoBean;
import org.springframework.test.web.servlet.MockMvc;
import org.springframework.web.server.ResponseStatusException;

import java.util.UUID;

import static org.mockito.Mockito.never;
import static org.mockito.Mockito.verify;
import static org.mockito.Mockito.when;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.content;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

@WebMvcTest(InsightsController.class)
class InsightsControllerTest {

    private static final String DAILY_VOLUME = "{\"labels\":[\"2026-01-01\"],\"orderCount\":[2]}";
    private static final String BUYER_TYPES = "{\"labels\":[\"2026-01-01\"],\"newCustomers\":[1]}";
    private static final String TRADING_HOURS = "{\"labels\":[\"09:00\"],\"orderCount\":[4],\"markets\":[\"US\"]}";

    @Autowired
    private MockMvc mockMvc;
    @MockitoBean
    private InsightsClient insightsClient;
    @MockitoBean
    private CurrentUserProvider currentUserProvider;

    @Test
    void testDailyVolumeDefaultsToThirtyDaysAndAllStocks() throws Exception {
        when(insightsClient.getDailyVolume(30, null)).thenReturn(DAILY_VOLUME);

        mockMvc.perform(get("/insights/daily-volume"))
                .andExpect(status().isOk())
                .andExpect(content().contentTypeCompatibleWith(MediaType.APPLICATION_JSON))
                .andExpect(content().json(DAILY_VOLUME));
    }

    @Test
    void testDailyVolumePassesDaysAndSymbol() throws Exception {
        when(insightsClient.getDailyVolume(7, "AAPL")).thenReturn(DAILY_VOLUME);

        mockMvc.perform(get("/insights/daily-volume").param("days", "7").param("symbol", "AAPL"))
                .andExpect(status().isOk())
                .andExpect(content().json(DAILY_VOLUME));
    }

    @Test
    void testBuyerTypesPassesDaysAndSymbol() throws Exception {
        when(insightsClient.getBuyerTypes(90, "HSBA")).thenReturn(BUYER_TYPES);

        mockMvc.perform(get("/insights/buyer-types").param("days", "90").param("symbol", "HSBA"))
                .andExpect(status().isOk())
                .andExpect(content().json(BUYER_TYPES));
    }

    @Test
    void testTradingHoursPassesDaysAndMarket() throws Exception {
        when(insightsClient.getTradingHours(7, "US")).thenReturn(TRADING_HOURS);

        mockMvc.perform(get("/insights/trading-hours").param("days", "7").param("market", "US"))
                .andExpect(status().isOk())
                .andExpect(content().json(TRADING_HOURS));
    }

    @Test
    void testTradingHoursDefaultsToThirtyDaysAndAllMarkets() throws Exception {
        when(insightsClient.getTradingHours(30, null)).thenReturn(TRADING_HOURS);

        mockMvc.perform(get("/insights/trading-hours"))
                .andExpect(status().isOk())
                .andExpect(content().json(TRADING_HOURS));
    }

    @Test
    void testDailyVolumePng() throws Exception {
        byte[] png = {(byte) 0x89, 'P', 'N', 'G'};
        when(insightsClient.getDailyVolumePng(14)).thenReturn(png);

        mockMvc.perform(get("/insights/daily-volume.png").param("days", "14"))
                .andExpect(status().isOk())
                .andExpect(content().contentType(MediaType.IMAGE_PNG))
                .andExpect(content().bytes(png));
    }

    @Test
    void testEndpointsRequireLogin() throws Exception {
        when(currentUserProvider.getCurrentUserId()).thenThrow(new ResponseStatusException(HttpStatus.UNAUTHORIZED));

        for (String path : new String[]{"/insights/daily-volume", "/insights/buyer-types",
                "/insights/trading-hours", "/insights/daily-volume.png"}) {
            mockMvc.perform(get(path)).andExpect(status().isUnauthorized());
        }
        verify(insightsClient, never()).getDailyVolume(30, null);
        verify(insightsClient, never()).getBuyerTypes(30, null);
        verify(insightsClient, never()).getTradingHours(30, null);
        verify(insightsClient, never()).getDailyVolumePng(30);
    }

    @Test
    void testLoginIsCheckedWithoutFilteringByUser() throws Exception {
        when(currentUserProvider.getCurrentUserId()).thenReturn(UUID.randomUUID());
        when(insightsClient.getBuyerTypes(30, null)).thenReturn(BUYER_TYPES);

        mockMvc.perform(get("/insights/buyer-types")).andExpect(status().isOk());

        verify(currentUserProvider).getCurrentUserId();
    }
}
