package com.neueda.leap.rest;

import com.neueda.leap.api.InsightsClient;
import com.neueda.leap.entity.Analyst;
import com.neueda.leap.service.AccountService;
import com.neueda.leap.service.CurrentUserProvider;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.webmvc.test.autoconfigure.WebMvcTest;
import org.springframework.http.HttpStatus;
import org.springframework.http.MediaType;
import org.springframework.test.context.bean.override.mockito.MockitoBean;
import org.springframework.test.web.servlet.MockMvc;
import org.springframework.web.server.ResponseStatusException;

import java.util.UUID;

import static org.mockito.Mockito.verifyNoInteractions;
import static org.mockito.Mockito.when;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.content;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

@WebMvcTest(InsightsController.class)
class InsightsControllerTest {

    private static final String DAILY_VOLUME = "{\"labels\":[\"2026-01-01\"],\"orderCount\":[2]}";
    private static final String FRESHNESS = "{\"lastSuccessfulSync\":\"2026-12-14T12:00:00+00:00\"}";
    private static final String BUYER_TYPES = "{\"labels\":[\"2026-01-01\"],\"newCustomers\":[1]}";
    private static final String TRADING_HOURS = "{\"labels\":[\"09:00\"],\"orderCount\":[4],\"markets\":[\"US\"]}";

    private final UUID user = new UUID(6, 7);
    private final UUID accountId = new UUID(7, 6);

    @Autowired
    private MockMvc mockMvc;
    @MockitoBean
    private InsightsClient insightsClient;
    @MockitoBean
    private AccountService accountService;
    @MockitoBean
    private CurrentUserProvider currentUserProvider;

    @BeforeEach
    void setUp() {
        when(currentUserProvider.getCurrentUserId()).thenReturn(user);
        when(accountService.getOwnedAccount(accountId, user, Analyst.class)).thenReturn(new Analyst());
    }

    @Test
    void testDailyVolumeDefaultsToThirtyDaysAndAllStocks() throws Exception {
        when(insightsClient.getDailyVolume(30, null)).thenReturn(DAILY_VOLUME);

        mockMvc.perform(get("/insights/daily-volume").param("accountId", accountId.toString()))
                .andExpect(status().isOk())
                .andExpect(content().contentTypeCompatibleWith(MediaType.APPLICATION_JSON))
                .andExpect(content().json(DAILY_VOLUME));
    }

    @Test
    void testFreshnessRequiresAndValidatesAnalystAccount() throws Exception {
        when(insightsClient.getFreshness()).thenReturn(FRESHNESS);

        mockMvc.perform(get("/insights/freshness").param("accountId", accountId.toString()))
                .andExpect(status().isOk())
                .andExpect(content().contentTypeCompatibleWith(MediaType.APPLICATION_JSON))
                .andExpect(content().json(FRESHNESS));
    }

    @Test
    void testDailyVolumePassesDaysAndSymbol() throws Exception {
        when(insightsClient.getDailyVolume(7, "AAPL")).thenReturn(DAILY_VOLUME);

        mockMvc.perform(get("/insights/daily-volume").param("accountId", accountId.toString())
                        .param("days", "7").param("symbol", "AAPL"))
                .andExpect(status().isOk())
                .andExpect(content().json(DAILY_VOLUME));
    }

    @Test
    void testBuyerTypesPassesDaysAndSymbol() throws Exception {
        when(insightsClient.getBuyerTypes(90, "HSBA")).thenReturn(BUYER_TYPES);

        mockMvc.perform(get("/insights/buyer-types").param("accountId", accountId.toString())
                        .param("days", "90").param("symbol", "HSBA"))
                .andExpect(status().isOk())
                .andExpect(content().json(BUYER_TYPES));
    }

    @Test
    void testTradingHoursPassesDaysAndMarket() throws Exception {
        when(insightsClient.getTradingHours(7, "US")).thenReturn(TRADING_HOURS);

        mockMvc.perform(get("/insights/trading-hours").param("accountId", accountId.toString())
                        .param("days", "7").param("market", "US"))
                .andExpect(status().isOk())
                .andExpect(content().json(TRADING_HOURS));
    }

    @Test
    void testTradingHoursDefaultsToThirtyDaysAndAllMarkets() throws Exception {
        when(insightsClient.getTradingHours(30, null)).thenReturn(TRADING_HOURS);

        mockMvc.perform(get("/insights/trading-hours").param("accountId", accountId.toString()))
                .andExpect(status().isOk())
                .andExpect(content().json(TRADING_HOURS));
    }

    @Test
    void testDailyVolumePng() throws Exception {
        byte[] png = {(byte) 0x89, 'P', 'N', 'G'};
        when(insightsClient.getDailyVolumePng(14)).thenReturn(png);

        mockMvc.perform(get("/insights/daily-volume.png").param("accountId", accountId.toString()).param("days", "14"))
                .andExpect(status().isOk())
                .andExpect(content().contentType(MediaType.IMAGE_PNG))
                .andExpect(content().bytes(png));
    }

    @Test
    void testNonAnalystAccountIsForbidden() throws Exception {
        when(accountService.getOwnedAccount(accountId, user, Analyst.class))
                .thenThrow(new ResponseStatusException(HttpStatus.FORBIDDEN));

        assertEveryEndpointRejects(accountId, status().isForbidden());
    }

    @Test
    void testUnownedAccountIsNotFound() throws Exception {
        UUID other = new UUID(67, 7);
        when(accountService.getOwnedAccount(other, user, Analyst.class))
                .thenThrow(new ResponseStatusException(HttpStatus.NOT_FOUND));

        assertEveryEndpointRejects(other, status().isNotFound());
    }

    @Test
    void testNotLoggedInIsUnauthorized() throws Exception {
        when(currentUserProvider.getCurrentUserId()).thenThrow(new ResponseStatusException(HttpStatus.UNAUTHORIZED));

        assertEveryEndpointRejects(accountId, status().isUnauthorized());
    }

    @Test
    void testAccountIdIsRequired() throws Exception {
        for (String path : ENDPOINTS) {
            mockMvc.perform(get(path)).andExpect(status().isBadRequest());
        }
        verifyNoInteractions(insightsClient);
    }

    @Test
    void testInvestorAccountCannotUseAnalystAccountsId() throws Exception {
        UUID investorAccount = new UUID(5, 5);
        when(accountService.getOwnedAccount(investorAccount, user, Analyst.class))
                .thenThrow(new ResponseStatusException(HttpStatus.FORBIDDEN, "wrong type"));

        mockMvc.perform(get("/insights/buyer-types").param("accountId", investorAccount.toString()))
                .andExpect(status().isForbidden());
    }

    private static final String[] ENDPOINTS = {"/insights/freshness", "/insights/daily-volume", "/insights/buyer-types",
            "/insights/trading-hours", "/insights/daily-volume.png"};

    private void assertEveryEndpointRejects(UUID id, org.springframework.test.web.servlet.ResultMatcher expected)
            throws Exception {
        for (String path : ENDPOINTS) {
            mockMvc.perform(get(path).param("accountId", id.toString())).andExpect(expected);
        }
        verifyNoInteractions(insightsClient);
    }
}
