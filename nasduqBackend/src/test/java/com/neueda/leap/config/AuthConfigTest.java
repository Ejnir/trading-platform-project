package com.neueda.leap.config;

import com.neueda.leap.api.InsightsClient;
import com.neueda.leap.rest.InsightsController;
import com.neueda.leap.rest.MarketInsightsController;
import com.neueda.leap.rest.OrderEventController;
import com.neueda.leap.service.AccountService;
import com.neueda.leap.service.CurrentUserProvider;
import com.neueda.leap.service.MarketInsightsService;
import com.neueda.leap.service.OrderEventService;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.webmvc.test.autoconfigure.WebMvcTest;
import org.springframework.context.annotation.Import;
import org.springframework.http.HttpStatus;
import org.springframework.test.context.bean.override.mockito.MockitoBean;
import org.springframework.test.web.servlet.MockMvc;
import org.springframework.web.server.ResponseStatusException;

import java.util.List;

import static org.mockito.Mockito.never;
import static org.mockito.Mockito.verify;
import static org.mockito.Mockito.when;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.options;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

// MarketInsightsController never checks the user itself, so any 401 here comes from the interceptor.
@WebMvcTest({MarketInsightsController.class, InsightsController.class, OrderEventController.class})
@Import(AuthConfig.class)
class AuthConfigTest {

    @Autowired
    private MockMvc mockMvc;
    @MockitoBean
    private MarketInsightsService marketInsightsService;
    @MockitoBean
    private InsightsClient insightsClient;
    @MockitoBean
    private AccountService accountService;
    @MockitoBean
    private OrderEventService orderEventService;
    @MockitoBean
    private CurrentUserProvider currentUserProvider;

    @Test
    void testRequestWithoutValidTokenIsRejected() throws Exception {
        when(currentUserProvider.getCurrentUserId())
                .thenThrow(new ResponseStatusException(HttpStatus.UNAUTHORIZED));

        mockMvc.perform(get("/markets/snapshot")).andExpect(status().isUnauthorized());
        verify(marketInsightsService, never()).getSnapshot();
    }

    @Test
    void testInsightsRoutesAreCoveredByTheTokenCheck() throws Exception {
        when(currentUserProvider.getCurrentUserId())
                .thenThrow(new ResponseStatusException(HttpStatus.UNAUTHORIZED));

        // No accountId: without the interceptor this would fail argument binding with a 400 instead.
        for (String path : new String[]{"/insights/freshness", "/insights/daily-volume", "/insights/buyer-types",
                "/insights/trading-hours", "/insights/daily-volume.png"}) {
            mockMvc.perform(get(path)).andExpect(status().isUnauthorized());
        }
    }

    @Test
    void testRequestWithValidTokenReachesTheController() throws Exception {
        when(marketInsightsService.getSnapshot()).thenReturn(List.of());

        mockMvc.perform(get("/markets/snapshot")).andExpect(status().isOk());
        verify(currentUserProvider).getCurrentUserId();
    }

        @Test
        void testExactOrderEventsRouteIsAuthenticatedAndNotCached() throws Exception {
        when(currentUserProvider.getCurrentUserId())
            .thenThrow(new ResponseStatusException(HttpStatus.UNAUTHORIZED));

        mockMvc.perform(get("/order-events"))
            .andExpect(status().isUnauthorized())
            .andExpect(org.springframework.test.web.servlet.result.MockMvcResultMatchers.header()
                .string("Cache-Control", "private, no-store, no-cache, max-age=0, must-revalidate"));
        }

    @Test
    void testPreflightRequestsSkipTheTokenCheck() throws Exception {
        mockMvc.perform(options("/markets/snapshot")
                        .header("Origin", "http://localhost:4200")
                        .header("Access-Control-Request-Method", "GET"));

        verify(currentUserProvider, never()).getCurrentUserId();
    }
}
