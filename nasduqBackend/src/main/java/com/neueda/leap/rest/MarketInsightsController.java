package com.neueda.leap.rest;

import com.neueda.leap.DTOs.MarketSnapshotResponse;
import com.neueda.leap.DTOs.NewsResponse;
import com.neueda.leap.service.MarketInsightsService;
import lombok.AllArgsConstructor;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;

import java.util.List;

@RestController
@RequestMapping("/markets")
@AllArgsConstructor
public class MarketInsightsController {
    private final MarketInsightsService marketInsightsService;

    @GetMapping("/snapshot")
    public List<MarketSnapshotResponse> getSnapshot() {
        return marketInsightsService.getSnapshot();
    }

    @GetMapping("/headlines")
    public List<NewsResponse> getNews(@RequestParam(defaultValue = "10") int limit) {
        return marketInsightsService.getNews(limit);
    }
}
