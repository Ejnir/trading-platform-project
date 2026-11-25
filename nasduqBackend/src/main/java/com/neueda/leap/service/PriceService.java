package com.neueda.leap.service;

import java.time.Duration;
import java.time.Instant;
import java.util.*;
import java.util.concurrent.ExecutionException;

import com.fasterxml.jackson.core.JsonProcessingException;
import com.fasterxml.jackson.databind.ObjectMapper;
import com.neueda.leap.DTOs.data.Quote;
import com.neueda.leap.DTOs.data.QuoteResponse;
import com.neueda.leap.DTOs.data.QuoteResult;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.stereotype.Service;
import org.springframework.web.client.RestClientException;

import com.neueda.leap.api.DataRetrievalService;
import com.neueda.leap.enums.AssetClass;
import com.neueda.leap.enums.Currency;
import com.neueda.leap.enums.Region;
import com.neueda.leap.entity.Instrument;

import glide.api.GlideClient;
import glide.api.models.commands.SetOptions;
import glide.api.models.commands.SetOptions.Expiry;

@Service
public class PriceService {

    private static final Logger log = LoggerFactory.getLogger(PriceService.class);
    private final GlideClient valkey;
    private final DataRetrievalService dataRetrievalService;
    private final ObjectMapper objectMapper;
    private final long ttlSeconds;
    private static final long CACHE_FRESHNESS = 270;

    // ttlSeconds outlives CACHE_FRESHNESS so expired entries can still be served if a source fails.
    public PriceService(
            GlideClient valkey,
            DataRetrievalService dataRetrievalService,
            @Value("${valkey.cache.stale-ttl-seconds:86400}") long ttlSeconds,
            ObjectMapper objectMapper) {
        this.valkey = valkey;
        this.dataRetrievalService = dataRetrievalService;
        this.ttlSeconds = ttlSeconds;
        this.objectMapper = objectMapper;
    }

    public List<String> reformatSymbols(List<String> symbols, Region region, AssetClass assetClass, Currency currency) {
        List<String> reformattedSymbols = new ArrayList<>();
        if (assetClass == AssetClass.EQUITY) {
            if (region == Region.US) {
                reformattedSymbols.addAll(symbols);
            } else if (region == Region.IN) {
                for (String symbol : symbols) {
                    reformattedSymbols.add(String.format("%s.NS", symbol));
                    reformattedSymbols.add(String.format("%s.BO", symbol));
                }
            } else if (region == Region.UK) {
                for (String symbol : symbols) {
                    reformattedSymbols.add(String.format("%s.L", symbol));
                }
            } else {
                throw new IllegalArgumentException("Invalid Region for requested data. Must be 'US', 'UK' or 'IN'");
            }
        } else if (assetClass == AssetClass.CRYPTO) {
            for (String symbol : symbols) {
                reformattedSymbols.add(String.format("X:%s-%s", symbol, currency));
            }
        } else if (assetClass == AssetClass.FX) {
            for (String symbol : symbols) {
                reformattedSymbols.add(String.format("FX:%s", symbol));
            }
        } else {
            throw new IllegalArgumentException("Invalid AssetClass for requested data. Must be 'EQUITY', 'CRYPTO', or 'FX'");
        }
        return reformattedSymbols;
    }

    private boolean isCacheFresh(Quote quote) {
        if (quote == null || quote.getAsOf() == null) {
            return false;
        }
        Instant currentTime;
        long timeDifference;
        currentTime = Instant.now();
        timeDifference = Duration.between(quote.getAsOf(), currentTime).toSeconds();
        return timeDifference <= CACHE_FRESHNESS && timeDifference >= 0;
    }

    // Cache entries are keyed by API symbol; Indian equities use separate .NS and .BO entries.
    /*
    - Requires an AssetClass, Region, Currency, and a String[] of stock symbols 
		- Region + Currency MUST match unless requesting a CRYPTO AssetClass
	- Does not support multiple AssetClasse within the same request
	- Foreign Exchanges rates must be in a format of <3 letter from currency symbol><3 letter to currency symbol> (e.g. EURUSD)
	- Returns a map of Quote objects, with the key being the symbol of the security requested, formatted as follows:
		- U.S. Equities: <symbol> (e.g. AAPL)
		- Indian Equities: <symbol>.<market> (e.g. INR.NS or INR.BO (both are returned for a request for INR))
		- U.K. Equities: <symbol>.L (e.g. HSBA.L), fetched from the yfinance service
		- If a source fails, expired cached quotes are returned instead
		- Crypto: X:<symbol>-<currency> (e.g. X:BTC-USD (currency can be changed, so X:BTC-INR is also valid))
		- Foreign Exchange: FX:<3 letter from currency><3 letter to currency> (e.g. FX:EURUSD)
    */
    public Map<String, Quote> getStockInfo(String[] symbols, Region region, AssetClass assetClass, Currency currency) {
        if (symbols.length == 0) {
            throw new IllegalArgumentException("Symbols is empty");
        }
        String[] sorted = symbols.clone();
        Arrays.sort(sorted);
        Map<String, Quote> quotes = new HashMap<>();
        List<String> apiSymbols = reformatSymbols(Arrays.asList(sorted), region, assetClass, currency);
        List<String> uncachedApiSymbols = new ArrayList<>();
        Map<String, Quote> staleQuotes = new HashMap<>();
        try {
            for (String apiSymbol : apiSymbols) {
                String cachedJson = valkey.get(apiSymbol).get();
                if (cachedJson == null) {
                    uncachedApiSymbols.add(apiSymbol);
                    continue;
                }
                Quote cachedQuote = objectMapper.readValue(cachedJson, Quote.class);
                if (isCacheFresh(cachedQuote)) {
                    quotes.put(apiSymbol, cachedQuote);
                } else {
                    uncachedApiSymbols.add(apiSymbol);
                    staleQuotes.put(apiSymbol, cachedQuote);
                }
            }
            if (uncachedApiSymbols.isEmpty()) {
                return quotes;
            }

            String[] toFetch = uncachedApiSymbols.toArray(String[]::new);
            String data;
            try {
                data = region == Region.UK && assetClass == AssetClass.EQUITY
                        ? dataRetrievalService.getUkItems(toFetch)
                        : dataRetrievalService.getItems(toFetch);
            } catch (RestClientException e) {
                // The exception message can contain the request URL (and API key), so only the type is logged.
                log.warn("Quote source failed ({}), serving stale cache", e.getClass().getSimpleName());
                quotes.putAll(staleQuotes);
                if (quotes.isEmpty()) {
                    throw e;
                }
                return quotes;
            }

            QuoteResponse response = objectMapper.readValue(data, QuoteResponse.class);
            if (response == null || response.getData() == null || response.getData().getQuotes() == null) {
                throw new IllegalStateException("Quote API returned an incomplete response");
            }

            for (QuoteResult result : response.getData().getQuotes()) {
                if (result == null) {
                    continue;
                }
                Quote quote = result.getQuote();
                if (quote == null) {
                    continue;
                }

                String cacheKey = quote.getSymbol();
                if (cacheKey == null || !uncachedApiSymbols.contains(cacheKey)) {
                    cacheKey = result.getSymbol();
                }
                if (cacheKey == null || !uncachedApiSymbols.contains(cacheKey)) {
                    continue;
                }

                String quoteJson = objectMapper.writeValueAsString(quote);
                valkey.set(
                        cacheKey,
                        quoteJson,
                        SetOptions.builder().expiry(Expiry.Seconds(ttlSeconds)).build()
                ).get();
                quotes.put(cacheKey, quote);
            }
            staleQuotes.forEach(quotes::putIfAbsent);

        } catch (ExecutionException e) {
            throw new IllegalStateException("Valkey request failed: ", e);
        } catch (InterruptedException e) {
            Thread.currentThread().interrupt();
            throw new IllegalStateException("Interrupted while contacting Valkey: ", e);
        } catch (JsonProcessingException e) {
            throw new RuntimeException("Symbol does not exist in Valkey cache: ", e);
        }
        return quotes;
    }

    public Quote getInstrumentQuote(Instrument instrument) {
        String symbol = instrument.getSymbol();
        Region region = instrument.getExchange().getRegion();
        Map<String, Quote> quotes = getStockInfo(
                new String[] {symbol}, region, instrument.getAssetClass(), instrument.getCurrency());

        List<String> apiSymbols = reformatSymbols(
                List.of(symbol), region, instrument.getAssetClass(), instrument.getCurrency());
        if (region == Region.IN && instrument.getAssetClass() == AssetClass.EQUITY) {
            String exchangeName = instrument.getExchange().getName().toUpperCase(Locale.ROOT);
            String preferredSuffix = exchangeName.contains("BSE") ? ".BO"
                    : exchangeName.contains("NSE") ? ".NS" : null;
            if (preferredSuffix != null) {
                apiSymbols.sort(Comparator.comparing(apiSymbol -> !apiSymbol.endsWith(preferredSuffix)));
            }
        }

        return apiSymbols.stream()
                .map(quotes::get)
                .filter(Objects::nonNull)
                .findFirst()
                .orElse(null);
    }
}
