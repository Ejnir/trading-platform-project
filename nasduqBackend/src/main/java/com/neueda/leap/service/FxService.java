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
import java.math.MathContext;
import java.util.ArrayList;
import java.util.EnumMap;
import java.util.EnumSet;
import java.util.List;
import java.util.Map;
import java.util.Set;

@Service
@AllArgsConstructor
public class FxService {
    private static final MathContext PRECISION = new MathContext(10);

    private final PriceService priceService;

    // Units of `to` per one unit of `from`
    public BigDecimal getRate(Currency from, Currency to) {
        return from == to ? BigDecimal.ONE : getRatesTo(to, EnumSet.of(from)).get(from);
    }

    // Rate into `to` for every currency (1 for `to` itself), fetched in one request
    public Map<Currency, BigDecimal> getRatesTo(Currency to) {
        return getRatesTo(to, EnumSet.allOf(Currency.class));
    }

    // Every rate is derived from USD quotes so direct, inverse and cross rates stay consistent
    // and a pair the feed doesn't carry can still be priced.
    private Map<Currency, BigDecimal> getRatesTo(Currency to, Set<Currency> sources) {
        Set<Currency> needed = EnumSet.copyOf(sources);
        needed.add(to);
        Map<Currency, BigDecimal> usdValues = usdValues(needed);
        Map<Currency, BigDecimal> rates = new EnumMap<>(Currency.class);
        for (Currency from : sources) {
            rates.put(from, from == to ? BigDecimal.ONE : usdValues.get(from).divide(usdValues.get(to), PRECISION));
        }
        return rates;
    }

    private Map<Currency, BigDecimal> usdValues(Set<Currency> currencies) {
        List<String> pairs = new ArrayList<>();
        for (Currency currency : currencies) {
            if (currency != Currency.USD) {
                pairs.add(currency.name() + "USD");
                pairs.add("USD" + currency.name());
            }
        }
        Map<String, Quote> quotes = Map.of();
        if (!pairs.isEmpty()) {
            try {
                quotes = priceService.getStockInfo(pairs.toArray(String[]::new), Region.US, AssetClass.FX, Currency.USD);
            } catch (RuntimeException e) {
                throw new ResponseStatusException(HttpStatus.SERVICE_UNAVAILABLE, "Exchange rates are unavailable", e);
            }
        }
        Map<Currency, BigDecimal> values = new EnumMap<>(Currency.class);
        for (Currency currency : currencies) {
            values.put(currency, currency == Currency.USD ? BigDecimal.ONE : usdValue(quotes, currency));
        }
        return values;
    }

    private static BigDecimal usdValue(Map<String, Quote> quotes, Currency currency) {
        BigDecimal direct = price(quotes, currency.name() + "USD");
        if (direct != null) {
            return direct;
        }
        BigDecimal inverse = price(quotes, "USD" + currency.name());
        if (inverse != null) {
            return BigDecimal.ONE.divide(inverse, PRECISION);
        }
        throw new ResponseStatusException(HttpStatus.SERVICE_UNAVAILABLE,
                "Exchange rate is unavailable for " + currency);
    }

    private static BigDecimal price(Map<String, Quote> quotes, String pair) {
        Quote quote = quotes.get("FX:" + pair);
        return quote == null || quote.getPrice() == null || quote.getPrice().signum() <= 0 ? null : quote.getPrice();
    }
}
