package com.neueda.leap.service;

import com.neueda.leap.DTOs.PerformancePointResponse;
import com.neueda.leap.entity.Account;
import com.neueda.leap.entity.Investor;
import com.neueda.leap.repo.MarketPriceRepo;
import lombok.AllArgsConstructor;
import org.springframework.http.HttpStatus;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.web.server.ResponseStatusException;

import java.math.BigDecimal;
import java.time.Duration;
import java.time.Instant;
import java.util.List;
import java.util.Locale;
import java.util.UUID;

@Service
@AllArgsConstructor
public class PortfolioPerformanceService {
    private final AccountService accountService;
    private final MarketPriceRepo marketPriceRepo;

    /** Daily account value (current cash plus holdings valued at each day's close) for the given range. */
    @Transactional(readOnly = true)
    public List<PerformancePointResponse> getPerformance(UUID accountId, UUID userId, String range) {
        Account account = accountService.getOwnedAccount(accountId, userId);
        BigDecimal cash = account instanceof Investor investor && investor.getCashBalance() != null
                ? investor.getCashBalance()
                : BigDecimal.ZERO;
        Instant since = Instant.now().minus(Duration.ofDays(daysFor(range)));
        return marketPriceRepo.findDailyHoldingsValue(accountId, since).stream()
                .map(day -> new PerformancePointResponse(day.getDay(), day.getHoldingsValue().add(cash)))
                .toList();
    }

    private static long daysFor(String range) {
        return switch (range == null ? "week" : range.toLowerCase(Locale.ROOT)) {
            case "week" -> 7;
            case "month" -> 30;
            case "year" -> 365;
            default -> throw new ResponseStatusException(HttpStatus.BAD_REQUEST, "Range must be week, month or year");
        };
    }
}
