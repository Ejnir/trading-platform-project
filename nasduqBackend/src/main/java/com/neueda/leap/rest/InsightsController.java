package com.neueda.leap.rest;

import com.neueda.leap.api.InsightsClient;
import com.neueda.leap.entity.Analyst;
import com.neueda.leap.service.AccountService;
import com.neueda.leap.service.CurrentUserProvider;
import lombok.AllArgsConstructor;
import org.springframework.http.MediaType;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;

import java.util.UUID;

@RestController
@RequestMapping("/insights")
@AllArgsConstructor
public class InsightsController {

    private final InsightsClient insightsClient;
    private final AccountService accountService;
    private final CurrentUserProvider currentUserProvider;

    @GetMapping(value = "/freshness", produces = MediaType.APPLICATION_JSON_VALUE)
    public String getFreshness(@RequestParam(name = "accountId") UUID accountId) {
        requireAnalyst(accountId);
        return insightsClient.getFreshness();
    }

    @GetMapping(value = "/daily-volume", produces = MediaType.APPLICATION_JSON_VALUE)
    public String getDailyVolume(
            @RequestParam(name = "accountId") UUID accountId,
            @RequestParam(name = "days", defaultValue = "30") int days,
            @RequestParam(name = "symbol", required = false) String symbol) {
        requireAnalyst(accountId);
        return insightsClient.getDailyVolume(days, symbol);
    }

    @GetMapping(value = "/buyer-types", produces = MediaType.APPLICATION_JSON_VALUE)
    public String getBuyerTypes(
            @RequestParam(name = "accountId") UUID accountId,
            @RequestParam(name = "days", defaultValue = "30") int days,
            @RequestParam(name = "symbol", required = false) String symbol) {
        requireAnalyst(accountId);
        return insightsClient.getBuyerTypes(days, symbol);
    }

    @GetMapping(value = "/trading-hours", produces = MediaType.APPLICATION_JSON_VALUE)
    public String getTradingHours(
            @RequestParam(name = "accountId") UUID accountId,
            @RequestParam(name = "days", defaultValue = "30") int days,
            @RequestParam(name = "market", required = false) String market) {
        requireAnalyst(accountId);
        return insightsClient.getTradingHours(days, market);
    }

    @GetMapping(value = "/daily-volume.png", produces = MediaType.IMAGE_PNG_VALUE)
    public byte[] getDailyVolumePng(
            @RequestParam(name = "accountId") UUID accountId,
            @RequestParam(name = "days", defaultValue = "30") int days) {
        requireAnalyst(accountId);
        return insightsClient.getDailyVolumePng(days);
    }

    // Insights cover every account's orders, but only analyst accounts may view them.
    private void requireAnalyst(UUID accountId) {
        accountService.getOwnedAccount(accountId, currentUserProvider.getCurrentUserId(), Analyst.class);
    }
}
