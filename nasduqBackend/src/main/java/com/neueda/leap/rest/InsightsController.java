package com.neueda.leap.rest;

import com.neueda.leap.api.InsightsClient;
import com.neueda.leap.service.CurrentUserProvider;
import lombok.AllArgsConstructor;
import org.springframework.http.MediaType;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;

@RestController
@RequestMapping("/insights")
@AllArgsConstructor
public class InsightsController {

    private final InsightsClient insightsClient;
    private final CurrentUserProvider currentUserProvider;

    @GetMapping(value = "/daily-volume", produces = MediaType.APPLICATION_JSON_VALUE)
    public String getDailyVolume(
            @RequestParam(name = "days", defaultValue = "30") int days,
            @RequestParam(name = "symbol", required = false) String symbol) {
        requireLogin();
        return insightsClient.getDailyVolume(days, symbol);
    }

    @GetMapping(value = "/buyer-types", produces = MediaType.APPLICATION_JSON_VALUE)
    public String getBuyerTypes(
            @RequestParam(name = "days", defaultValue = "30") int days,
            @RequestParam(name = "symbol", required = false) String symbol) {
        requireLogin();
        return insightsClient.getBuyerTypes(days, symbol);
    }

    @GetMapping(value = "/trading-hours", produces = MediaType.APPLICATION_JSON_VALUE)
    public String getTradingHours(
            @RequestParam(name = "days", defaultValue = "30") int days,
            @RequestParam(name = "market", required = false) String market) {
        requireLogin();
        return insightsClient.getTradingHours(days, market);
    }

    @GetMapping(value = "/daily-volume.png", produces = MediaType.IMAGE_PNG_VALUE)
    public byte[] getDailyVolumePng(@RequestParam(name = "days", defaultValue = "30") int days) {
        requireLogin();
        return insightsClient.getDailyVolumePng(days);
    }

    // Insights cover every account's orders; the caller only has to be logged in.
    private void requireLogin() {
        currentUserProvider.getCurrentUserId();
    }
}
