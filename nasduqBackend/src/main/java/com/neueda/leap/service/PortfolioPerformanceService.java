package com.neueda.leap.service;

import com.neueda.leap.dtos.PerformancePointResponse;
import com.neueda.leap.entity.Account;
import com.neueda.leap.entity.Investor;
import com.neueda.leap.enums.Currency;
import com.neueda.leap.repo.MarketPriceRepo;
import lombok.AllArgsConstructor;
import org.springframework.http.HttpStatus;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.web.server.ResponseStatusException;

import java.math.BigDecimal;
import java.math.RoundingMode;
import java.time.Duration;
import java.time.Instant;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Locale;
import java.util.Map;
import java.util.UUID;

@Service
@AllArgsConstructor
public class PortfolioPerformanceService {
    private final AccountService accountService;
    private final MarketPriceRepo marketPriceRepo;
    private final FxService fxService;

    /** Daily account value in `currency` (current cash plus holdings valued at each day's close, at today's FX rates). */
    @Transactional(readOnly = true)
    public List<PerformancePointResponse> getPerformance(UUID accountId, UUID userId, String range, Currency currency) {
        Account account = accountService.getOwnedAccount(accountId, userId);
        Instant since = Instant.now().minus(Duration.ofDays(daysFor(range)));
        List<MarketPriceRepo.DailyHoldingsValue> rows = marketPriceRepo.findDailyHoldingsValue(accountId, since);
        Map<Currency, BigDecimal> rates = account instanceof Investor || !rows.isEmpty() ? fxService.getRatesTo(currency) : Map.of();
        BigDecimal cash = BigDecimal.ZERO;
        if (account instanceof Investor investor) {
            for (Currency held : Currency.values()) {
                cash = cash.add(investor.getBalance(held).multiply(rates.get(held)));
            }
        }
        Map<String, BigDecimal> totals = new LinkedHashMap<>();
        for (MarketPriceRepo.DailyHoldingsValue row : rows) {
            BigDecimal value = row.getHoldingsValue().multiply(rates.get(Currency.valueOf(row.getCurrency())));
            totals.merge(row.getDay(), value, BigDecimal::add);
        }
        BigDecimal cashTotal = cash;
        return totals.entrySet().stream()
                .map(day -> new PerformancePointResponse(day.getKey(), day.getValue().add(cashTotal).setScale(2, RoundingMode.HALF_UP)))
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
