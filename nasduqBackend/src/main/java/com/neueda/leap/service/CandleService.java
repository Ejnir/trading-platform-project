package com.neueda.leap.service;

import java.time.LocalDate;
import java.time.ZoneOffset;
import java.util.List;
import java.util.Locale;
import java.util.concurrent.ExecutionException;

import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.http.HttpStatus;
import org.springframework.stereotype.Service;
import org.springframework.web.client.RestClientException;
import org.springframework.web.server.ResponseStatusException;

import com.fasterxml.jackson.core.JsonProcessingException;
import com.fasterxml.jackson.databind.ObjectMapper;
import com.neueda.leap.dtos.CandleHistory;
import com.neueda.leap.dtos.data.CandleResponse;
import com.neueda.leap.api.DataRetrievalService;
import com.neueda.leap.entity.Instrument;
import com.neueda.leap.enums.AssetClass;
import com.neueda.leap.enums.Region;
import com.neueda.leap.repo.InstrumentRepo;

import glide.api.GlideClient;
import glide.api.models.commands.SetOptions;
import glide.api.models.commands.SetOptions.Expiry;

import java.util.UUID;

@Service
public class CandleService {

    private static final Logger log = LoggerFactory.getLogger(CandleService.class);
    private static final String KEY_PREFIX = "candles:";

    private final GlideClient valkey;
    private final DataRetrievalService dataRetrievalService;
    private final PriceService priceService;
    private final InstrumentRepo instrumentRepo;
    private final ObjectMapper objectMapper;
    private final long ttlSeconds;

    // The TTL outlives the one-day freshness window so a stale entry can still be served if the source fails.
    public CandleService(
            GlideClient valkey,
            DataRetrievalService dataRetrievalService,
            PriceService priceService,
            InstrumentRepo instrumentRepo,
            ObjectMapper objectMapper,
            @Value("${valkey.cache.candles-ttl-seconds:259200}") long ttlSeconds) {
        this.valkey = valkey;
        this.dataRetrievalService = dataRetrievalService;
        this.priceService = priceService;
        this.instrumentRepo = instrumentRepo;
        this.objectMapper = objectMapper;
        this.ttlSeconds = ttlSeconds;
    }

    public CandleHistory getCandles(UUID marketId, UUID instrumentId) {
        Instrument instrument = instrumentRepo.findByInstrumentIdAndExchange_Market_MarketId(instrumentId, marketId)
                .orElseThrow(() -> new ResponseStatusException(
                        HttpStatus.NOT_FOUND, "Instrument not found in market: " + instrumentId));
        try {
            return getCandles(instrument);
        } catch (ResponseStatusException exception) {
            throw exception;
        } catch (RuntimeException exception) {
            throw new ResponseStatusException(
                    HttpStatus.SERVICE_UNAVAILABLE, "Candle service is unavailable", exception);
        }
    }

    // Candles are cached per API symbol for the current UTC day; an older entry is refreshed from the source.
    public CandleHistory getCandles(Instrument instrument) {
        String apiSymbol = resolveApiSymbol(instrument);
        String key = KEY_PREFIX + apiSymbol;
        String today = LocalDate.now(ZoneOffset.UTC).toString();

        try {
            String cachedJson = valkey.get(key).get();
            CandleHistory cached = cachedJson == null ? null : objectMapper.readValue(cachedJson, CandleHistory.class);
            if (cached != null && today.equals(cached.cachedOn())) {
                return cached;
            }

            CandleHistory fetched = fetchUnlessSourceFails(apiSymbol, instrument, today, cached);
            if (fetched == null) {
                return cached;
            }

            valkey.set(key, objectMapper.writeValueAsString(fetched),
                    SetOptions.builder().expiry(Expiry.Seconds(ttlSeconds)).build()).get();
            return fetched;
        } catch (ExecutionException e) {
            throw new IllegalStateException("Valkey request failed: ", e);
        } catch (InterruptedException e) {
            Thread.currentThread().interrupt();
            throw new IllegalStateException("Interrupted while contacting Valkey: ", e);
        } catch (JsonProcessingException e) {
            throw new IllegalStateException("Could not process candle data: ", e);
        }
    }

    // Returns null when the source fails and the stale cached entry should be served instead.
    private CandleHistory fetchUnlessSourceFails(
            String apiSymbol, Instrument instrument, String today, CandleHistory cached) throws JsonProcessingException {
        try {
            return fetch(apiSymbol, instrument, today);
        } catch (RestClientException e) {
            // The exception message can contain the request URL (and API key), so only the type is logged.
            log.warn("Candle source failed ({}), serving stale cache", e.getClass().getSimpleName());
            if (cached == null) {
                throw e;
            }
            return null;
        }
    }

    private CandleHistory fetch(String apiSymbol, Instrument instrument, String today) throws JsonProcessingException {
        boolean uk = instrument.getExchange().getRegion() == Region.UK
                && instrument.getAssetClass() == AssetClass.EQUITY;
        String body = uk ? dataRetrievalService.getUkCandles(apiSymbol) : dataRetrievalService.getCandles(apiSymbol);

        CandleResponse response = objectMapper.readValue(body, CandleResponse.class);
        if (response == null || response.data() == null || response.data().candles() == null) {
            throw new IllegalStateException("Candle API returned an incomplete response");
        }
        return new CandleHistory(apiSymbol, response.data().currency(), today, response.data().candles());
    }

    // Indian equities map to both .NS and .BO; pick the one matching the instrument's exchange, else the first.
    private String resolveApiSymbol(Instrument instrument) {
        Region region = instrument.getExchange().getRegion();
        List<String> apiSymbols = priceService.reformatSymbols(
                List.of(instrument.getSymbol()), region, instrument.getAssetClass(), instrument.getCurrency());
        if (region == Region.IN && instrument.getAssetClass() == AssetClass.EQUITY) {
            String exchangeName = instrument.getExchange().getName().toUpperCase(Locale.ROOT);
            String suffix = indianExchangeSuffix(exchangeName);
            if (suffix != null) {
                return apiSymbols.stream().filter(s -> s.endsWith(suffix)).findFirst().orElse(apiSymbols.get(0));
            }
        }
        return apiSymbols.get(0);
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
