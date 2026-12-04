package com.neueda.leap.config;

import com.neueda.leap.rest.MarketInsightsController;
import com.neueda.leap.service.CurrentUserProvider;
import com.neueda.leap.service.MarketInsightsService;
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
@WebMvcTest(MarketInsightsController.class)
@Import(AuthConfig.class)
class AuthConfigTest {

    @Autowired
    private MockMvc mockMvc;
    @MockitoBean
    private MarketInsightsService marketInsightsService;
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
    void testRequestWithValidTokenReachesTheController() throws Exception {
        when(marketInsightsService.getSnapshot()).thenReturn(List.of());

        mockMvc.perform(get("/markets/snapshot")).andExpect(status().isOk());
        verify(currentUserProvider).getCurrentUserId();
    }

    @Test
    void testPreflightRequestsSkipTheTokenCheck() throws Exception {
        mockMvc.perform(options("/markets/snapshot")
                        .header("Origin", "http://localhost:4200")
                        .header("Access-Control-Request-Method", "GET"));

        verify(currentUserProvider, never()).getCurrentUserId();
    }
}
