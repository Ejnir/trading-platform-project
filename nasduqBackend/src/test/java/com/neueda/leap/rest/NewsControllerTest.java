package com.neueda.leap.rest;

import com.neueda.leap.DTOs.NewsArticle;
import com.neueda.leap.service.CurrentUserProvider;
import com.neueda.leap.service.NewsService;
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

@WebMvcTest(NewsController.class)
class NewsControllerTest {

    @Autowired
    private MockMvc mockMvc;
    @MockitoBean
    private NewsService newsService;
    @MockitoBean
    private CurrentUserProvider currentUserProvider;

    @BeforeEach
    void setUp() {
        when(currentUserProvider.getCurrentUserId()).thenReturn(new UUID(6, 7));
    }

    @Test
    void testGetMarketNews() throws Exception {
        when(newsService.getMarketNews()).thenReturn(List.of(
                new NewsArticle(1, "Stocks rise", "Summary", "Reuters", "https://example.com/1", null, 1700000000L)));

        mockMvc.perform(get("/markets/news"))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$[0].headline").value("Stocks rise"))
                .andExpect(jsonPath("$[0].source").value("Reuters"));
    }

    @Test
    void testGetCompanyNews() throws Exception {
        when(newsService.getCompanyNews("AAPL")).thenReturn(List.of(
                new NewsArticle(2, "Apple ships", "Summary", "CNBC", "https://example.com/2", null, 1700000000L)));

        mockMvc.perform(get("/markets/news/AAPL"))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$[0].headline").value("Apple ships"));
    }

    @Test
    void testInvalidSymbol() throws Exception {
        when(newsService.getCompanyNews("bad!"))
                .thenThrow(new ResponseStatusException(HttpStatus.BAD_REQUEST));

        mockMvc.perform(get("/markets/news/bad!")).andExpect(status().isBadRequest());
    }
}
