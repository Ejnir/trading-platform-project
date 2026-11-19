package com.neueda.leap.rest;

import com.neueda.leap.DTOs.MarketResponse;
import com.neueda.leap.service.MarketService;
import lombok.AllArgsConstructor;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

import java.util.List;

@RestController
@RequestMapping("/markets")
@AllArgsConstructor
public class MarketController {
    private final MarketService marketService;

    @GetMapping
    public List<MarketResponse> getMarkets() {
        return marketService.getMarkets();
    }
}