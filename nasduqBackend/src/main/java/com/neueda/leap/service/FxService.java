package com.neueda.leap.service;

import com.neueda.leap.dtos.data.Quote;
import com.neueda.leap.enums.AssetClass;
import com.neueda.leap.enums.Currency;
import com.neueda.leap.enums.Region;
import lombok.AllArgsConstructor;
import org.springframework.http.HttpStatus;
import org.springframework.stereotype.Service;
import org.springframework.web.server.ResponseStatusException;

import java.math.BigDecimal;
import java.util.ArrayList;
import java.util.EnumMap;
import java.util.List;
import java.util.Map;

@Service
@AllArgsConstructor
public class FxService {
    private final PriceService priceService;

    // Units of `to` per one unit of `from`
    public BigDecimal getRate(Currency from, Currency to) {
        return getRatesTo(to, new Currency[] {from}).get(from);
    }

    // Rate into `to` for every currency (1 for `to` itself), fetched in one request
    public Map<Currency, BigDecimal> getRatesTo(Currency to) {
        return getRatesTo(to, Currency.values());
    }

    private Map<Currency, BigDecimal> getRatesTo(Currency to, Currency[] sources) {
        Map<Currency, BigDecimal> rates = new EnumMap<>(Currency.class);
        List<String> pairs = new ArrayList<>();
        for (Currency from : sources) {
            if (from == to) {
                rates.put(from, BigDecimal.ONE);
            } else {
                pairs.add(from.name() + to.name());
            }
        }
        if (pairs.isEmpty()) {
            return rates;
        }
        Map<String, Quote> quotes;
        try {
            quotes = priceService.getStockInfo(pairs.toArray(String[]::new), Region.US, AssetClass.FX, to);
        } catch (RuntimeException e) {
            throw new ResponseStatusException(HttpStatus.SERVICE_UNAVAILABLE, "Exchange rates are unavailable", e);
        }
        for (Currency from : sources) {
            if (from == to) {
                continue;
            }
            Quote quote = quotes.get("FX:" + from.name() + to.name());
            if (quote == null || quote.getPrice() == null || quote.getPrice().signum() <= 0) {
                throw new ResponseStatusException(HttpStatus.SERVICE_UNAVAILABLE,
                        "Exchange rate is unavailable for " + from + " to " + to);
            }
            rates.put(from, quote.getPrice());
        }
        return rates;
    }
}
