package com.neueda.leap.rest;

import com.neueda.leap.dtos.PerformancePointResponse;
import com.neueda.leap.service.CurrentUserProvider;
import com.neueda.leap.enums.Currency;
import com.neueda.leap.service.PortfolioPerformanceService;
import lombok.AllArgsConstructor;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;

import java.util.List;
import java.util.UUID;

@RestController
@RequestMapping("/accounts/{accountId}/performance")
@AllArgsConstructor
public class PerformanceController {
    private final PortfolioPerformanceService portfolioPerformanceService;
    private final CurrentUserProvider currentUserProvider;

    @GetMapping
    public List<PerformancePointResponse> getPerformance(@PathVariable("accountId") UUID accountId,
                                                         @RequestParam(defaultValue = "week") String range,
                                                         @RequestParam(defaultValue = "USD") Currency currency) {
        return portfolioPerformanceService.getPerformance(accountId, currentUserProvider.getCurrentUserId(), range, currency);
    }
}
