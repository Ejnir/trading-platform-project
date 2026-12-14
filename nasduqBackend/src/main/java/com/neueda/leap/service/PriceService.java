package com.neueda.leap.service;

import java.time.Duration;
import java.time.Instant;
import java.util.*;
import java.util.concurrent.CompletableFuture;
import java.util.concurrent.ExecutionException;

import com.fasterxml.jackson.core.JsonProcessingException;
import com.fasterxml.jackson.databind.ObjectMapper;
import com.neueda.leap.dtos.data.Quote;
import com.neueda.leap.dtos.data.QuoteResponse;
import com.neueda.leap.dtos.data.QuoteResult;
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
    private final PopularSymbolProvider popularSymbolProvider;
    private final boolean fillerEnabled;
    private static final long CACHE_FRESHNESS = 270;
    private static final int MAX_SYMBOLS_PER_REQUEST = 25;

    // ttlSeconds outlives CACHE_FRESHNESS so expired entries can still be served if a source fails.
    public PriceService(
            GlideClient valkey,
            DataRetrievalService dataRetrievalService,
            @Value("${valkey.cache.stale-ttl-seconds:86400}") long ttlSeconds,
            ObjectMapper objectMapper,
            PopularSymbolProvider popularSymbolProvider,
            @Value("${quote.filler.enabled:true}") boolean fillerEnabled) {
        this.valkey = valkey;
        this.dataRetrievalService = dataRetrievalService;
        this.ttlSeconds = ttlSeconds;
        this.objectMapper = objectMapper;
        this.popularSymbolProvider = popularSymbolProvider;
        this.fillerEnabled = fillerEnabled;
    }

    public List<String> reformatSymbols(List<String> symbols, Region region, AssetClass assetClass, Currency currency) {
        if (assetClass == AssetClass.EQUITY || assetClass == AssetClass.ETF) {
            return reformatEquitySymbols(symbols, region);
        }
        if (assetClass == AssetClass.CRYPTO) {
            return mapSymbols(symbols, s -> List.of(formatCryptoSymbol(s, currency)));
        }
        if (assetClass == AssetClass.FX) {
            return mapSymbols(symbols, s -> List.of(s.startsWith("FX:") ? s : "FX:" + s));
        }
        throw new IllegalArgumentException("Invalid AssetClass for requested data. Must be 'EQUITY', 'CRYPTO', or 'FX'");
    }

    private String formatCryptoSymbol(String symbol, Currency currency) {
        if (symbol.startsWith("X:")) {
            return symbol;
        }
        String pair = symbol.contains("-") ? symbol : symbol + "-" + currency;
        return "X:" + pair;
    }

    private List<String> reformatEquitySymbols(List<String> symbols, Region region) {
        if (region == Region.US) {
            return new ArrayList<>(symbols);
        }
        if (region == Region.IN) {
            return mapSymbols(symbols, s -> {
                String normalized = s.toUpperCase(Locale.ROOT);
                if (normalized.endsWith(".NS") || normalized.endsWith(".BO")) {
                    return List.of(normalized);
                }
                return List.of(normalized + ".NS", normalized + ".BO");
            });
        }
        if (region == Region.UK) {
            return mapSymbols(symbols, s -> List.of(s + ".L"));
        }
        throw new IllegalArgumentException("Invalid Region for requested data. Must be 'US', 'UK' or 'IN'");
    }

    private List<String> mapSymbols(List<String> symbols, java.util.function.Function<String, List<String>> mapper) {
        List<String> result = new ArrayList<>();
        symbols.forEach(s -> result.addAll(mapper.apply(s)));
        return result;
    }

    private boolean isCachedJsonFresh(String json) {
        try {
            return isCacheFresh(objectMapper.readValue(json, Quote.class));
        } catch (JsonProcessingException e) {
            return false;
        }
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
        return getStockInfo(symbols, region, assetClass, currency, List.of());
    }

    // fillerSymbols (raw, highest priority first) top up a fetch that is already needed; they are cached but not returned.
    public Map<String, Quote> getStockInfo(
            String[] symbols, Region region, AssetClass assetClass, Currency currency, List<String> fillerSymbols) {
        if (symbols.length == 0) {
            throw new IllegalArgumentException("Symbols is empty");
        }
        String[] sorted = symbols.clone();
        Arrays.sort(sorted);
        Map<String, Quote> quotes = new HashMap<>();
        List<String> apiSymbols = reformatSymbols(Arrays.asList(sorted), region, assetClass, currency);
        List<String> uncachedApiSymbols = new ArrayList<>();
        Map<String, Quote> staleQuotes = new HashMap<>();

        // UK quotes come from the yfinance service, so filler would not save any API quota.
        boolean useFiller = fillerEnabled && !fillerSymbols.isEmpty() && region != Region.UK;
        List<String> fillerApiSymbols = useFiller
                ? reformatSymbols(
                        fillerSymbols.stream().filter(s -> !Arrays.asList(sorted).contains(s)).distinct().toList(),
                        region, assetClass, currency)
                : List.of();
        try {
            List<String> lookupKeys = new ArrayList<>(apiSymbols);
            lookupKeys.addAll(fillerApiSymbols);
            String[] cachedJsons = valkey.mget(lookupKeys.toArray(String[]::new)).get();

            classifyCached(apiSymbols, cachedJsons, quotes, uncachedApiSymbols, staleQuotes);
            if (uncachedApiSymbols.isEmpty()) {
                return quotes;
            }

            List<String> fetchList = buildFetchList(uncachedApiSymbols, fillerApiSymbols, cachedJsons, apiSymbols.size());

            String data = fetchDataOrServeStale(fetchList, region, assetClass, quotes, staleQuotes);
            if (data == null) {
                return quotes;
            }

            QuoteResponse response = objectMapper.readValue(data, QuoteResponse.class);
            if (response == null || response.getData() == null || response.getData().getQuotes() == null) {
                throw new IllegalStateException("Quote API returned an incomplete response");
            }

            List<QuoteResult> results = response.getData().getQuotes();
            if (region == Region.IN && assetClass == AssetClass.EQUITY
                    && results.stream().noneMatch(result -> result != null && result.getQuote() != null
                    && result.getQuote().getPrice() != null)) {
                log.warn("Indian quote provider returned no priced results: requested={}, results={}",
                        fetchList, results.stream().map(PriceService::quoteResultSummary).toList());
            }
            cacheFetchedQuotes(results, fetchList, new HashSet<>(uncachedApiSymbols), quotes);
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

    private static String quoteResultSummary(QuoteResult result) {
        if (result == null) {
            return "null";
        }
        String quoteSymbol = result.getQuote() == null ? null : result.getQuote().getSymbol();
        String errorCode = result.getError() == null ? null : result.getError().getCode();
        return "symbol=" + result.getSymbol() + ", quoteSymbol=" + quoteSymbol + ", error=" + errorCode;
    }

    private void classifyCached(
            List<String> apiSymbols, String[] cachedJsons, Map<String, Quote> quotes,
            List<String> uncachedApiSymbols, Map<String, Quote> staleQuotes) throws JsonProcessingException {
        for (int i = 0; i < apiSymbols.size(); i++) {
            String apiSymbol = apiSymbols.get(i);
            if (cachedJsons[i] == null) {
                uncachedApiSymbols.add(apiSymbol);
                continue;
            }
            Quote cachedQuote = objectMapper.readValue(cachedJsons[i], Quote.class);
            if (isCacheFresh(cachedQuote)) {
                quotes.put(apiSymbol, cachedQuote);
            } else {
                uncachedApiSymbols.add(apiSymbol);
                staleQuotes.put(apiSymbol, cachedQuote);
            }
        }
    }

    private List<String> buildFetchList(
            List<String> uncachedApiSymbols, List<String> fillerApiSymbols, String[] cachedJsons, int fillerOffset) {
        List<String> fetchList = new ArrayList<>(uncachedApiSymbols);
        for (int i = 0; i < fillerApiSymbols.size() && fetchList.size() < MAX_SYMBOLS_PER_REQUEST; i++) {
            String cachedJson = cachedJsons[fillerOffset + i];
            if (cachedJson == null || !isCachedJsonFresh(cachedJson)) {
                fetchList.add(fillerApiSymbols.get(i));
            }
        }
        return fetchList;
    }

    // Returns null when the source fails and quotes has been filled from the stale cache instead.
    private String fetchDataOrServeStale(
            List<String> fetchList, Region region, AssetClass assetClass,
            Map<String, Quote> quotes, Map<String, Quote> staleQuotes) {
        try {
            return fetchData(fetchList, region, assetClass);
        } catch (RestClientException e) {
            // The exception message can contain the request URL (and API key), so only the type is logged.
            log.warn("Quote source failed ({}), serving stale cache", e.getClass().getSimpleName());
            quotes.putAll(staleQuotes);
            if (quotes.isEmpty()) {
                throw e;
            }
            return null;
        }
    }

    private String fetchData(List<String> fetchList, Region region, AssetClass assetClass) {
        String[] toFetch = fetchList.toArray(String[]::new);
        return region == Region.UK && assetClass == AssetClass.EQUITY
                ? dataRetrievalService.getUkItems(toFetch)
                : dataRetrievalService.getItems(toFetch);
    }

    private void cacheFetchedQuotes(
            List<QuoteResult> results, List<String> fetchList, Set<String> requestedApiSymbols,
            Map<String, Quote> quotes) throws JsonProcessingException, ExecutionException, InterruptedException {
        Set<String> fetched = new HashSet<>(fetchList);
        List<CompletableFuture<String>> writes = new ArrayList<>();
        for (QuoteResult result : results) {
            String cacheKey = resolveCacheKey(result, fetched);
            if (cacheKey == null) {
                continue;
            }
            Quote quote = result.getQuote();
            writes.add(valkey.set(
                    cacheKey,
                    objectMapper.writeValueAsString(quote),
                    SetOptions.builder().expiry(Expiry.Seconds(ttlSeconds)).build()
            ));
            if (requestedApiSymbols.contains(cacheKey)) {
                quotes.put(cacheKey, quote);
            }
        }
        for (CompletableFuture<String> write : writes) {
            write.get();
        }
    }

    // Returns the quote's own symbol if it was fetched, else the result's symbol, else null (also for a null result or quote).
    private static String resolveCacheKey(QuoteResult result, Set<String> fetched) {
        if (result == null || result.getQuote() == null) {
            return null;
        }
        String key = result.getQuote().getSymbol();
        if (key != null && fetched.contains(key)) {
            return key;
        }
        key = result.getSymbol();
        return key != null && fetched.contains(key) ? key : null;
    }

    public Quote getInstrumentQuote(Instrument instrument) {
        return getInstrumentQuote(instrument, List.of());
    }

    // heldInstruments are preferred as filler, then popular symbols for the same market.
    public Quote getInstrumentQuote(Instrument instrument, Collection<Instrument> heldInstruments) {
        String symbol = instrument.getSymbol();
        Region region = instrument.getExchange().getRegion();
        List<String> filler = new ArrayList<>();
        for (Instrument held : heldInstruments) {
            if (held.getAssetClass() == instrument.getAssetClass()
                    && held.getCurrency() == instrument.getCurrency()
                    && held.getExchange().getRegion() == region) {
                filler.add(held.getSymbol());
            }
        }
        filler.addAll(popularSymbolProvider.getPopular(region, instrument.getAssetClass()));
        Map<String, Quote> quotes = getStockInfo(
                new String[] {symbol}, region, instrument.getAssetClass(), instrument.getCurrency(), filler);

        return pickQuote(instrument, quotes);
    }

    public Quote pickQuote(Instrument instrument, Map<String, Quote> quotes) {
        Region region = instrument.getExchange().getRegion();
        List<String> apiSymbols = reformatSymbols(
                List.of(instrument.getSymbol()), region, instrument.getAssetClass(), instrument.getCurrency());
        if (region == Region.IN && instrument.getAssetClass() == AssetClass.EQUITY) {
            String symbol = instrument.getSymbol().toUpperCase(Locale.ROOT);
            if (symbol.endsWith(".NS") || symbol.endsWith(".BO")) {
                return apiSymbols.stream().map(quotes::get).filter(Objects::nonNull).findFirst().orElse(null);
            }
            String exchangeName = instrument.getExchange().getName().toUpperCase(Locale.ROOT);
            String preferredSuffix = indianExchangeSuffix(exchangeName);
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

    private static String indianExchangeSuffix(String exchangeName) {
        if (exchangeName.contains("BSE")) {
            return ".BO";
        }
        if (exchangeName.contains("NSE")) {
            return ".NS";
        }
        return null;
    }
}
