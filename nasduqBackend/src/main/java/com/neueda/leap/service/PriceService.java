package com.neueda.leap.service;

import java.util.ArrayList;
import java.util.Arrays;
import java.util.List;
import java.util.Map;
import java.util.concurrent.ExecutionException;

import org.springframework.beans.factory.annotation.Value;
import org.springframework.stereotype.Service;

import com.neueda.leap.api.DataRetrievalService;
import com.neueda.leap.enums.AssetClass;
import com.neueda.leap.enums.Currency;
import com.neueda.leap.enums.Region;

import glide.api.GlideClient;
import glide.api.models.commands.SetOptions;
import glide.api.models.commands.SetOptions.Expiry;

@Service
public class PriceService {

    private final GlideClient valkey;
    private final DataRetrievalService dataRetrievalService;
    private final long ttlSeconds;

    public PriceService(
            GlideClient valkey,
            DataRetrievalService dataRetrievalService,
            @Value("${valkey.cache.ttl-seconds:300}") long ttlSeconds) {
        this.valkey = valkey;
        this.dataRetrievalService = dataRetrievalService;
        this.ttlSeconds = ttlSeconds;
    }

    public String[] reformatSymbols(String[] symbols, Region region, AssetClass assetClass, Currency currency) { 
        List<String> symbolsCopy = new ArrayList<>();
        if (assetClass == AssetClass.EQUITY) {
            if (region == Region.US) return symbols;
            else if (region == Region.IN) {
                for (String symbol : symbols) {
                    symbolsCopy.add(String.format("{%s}.NS", symbol));
                    symbolsCopy.add(String.format("{%s}.BO", symbol)); 
                }
            } else {
                throw new IllegalArgumentException("Invalid Region for requested data. Must be 'US' or 'INR'");
            }
        } else if (assetClass == AssetClass.CRYPTO) {
            for (String symbol : symbols) {
                symbolsCopy.add(String.format("X:{%s}-{%s}", symbol, currency));
            }
        } else if (assetClass == AssetClass.FX) {
            for (String symbol : symbols) {
                symbolsCopy.add(String.format("FX:{%s}", symbol));
            }
        } else {
            throw new IllegalArgumentException("Invalid AssetClass for requested data. Must be 'EQUITY', 'CRYPTO', or 'FX'");
        }
        return symbolsCopy.toArray(String[]::new);
    }

    // Cache-aside: Valkey's TTL guarantees anything returned is younger than ttlSeconds.
    public String getStockInfo(String[] symbols, Region region, AssetClass assetClass, Currency currency) {
        String[] sorted = symbols.clone();
        Arrays.sort(sorted);
        String[] reformatted_symbols = reformatSymbols(sorted, region, assetClass, currency);
        String key = String.join(",", reformatted_symbols);
        try {
            List<Map<String, Quote>> quotes = new HashMap<>();
            for (String symbol : sorted) { 

            }
            String cached = valkey.get(key).get();
            if (cached != null) {
                return cached;
            }
            String fresh = dataRetrievalService.getItems(sorted);
            if (fresh != null) {
                valkey.set(key, fresh, SetOptions.builder().expiry(Expiry.Seconds(ttlSeconds)).build()).get();
            }
            return fresh;
        } catch (ExecutionException e) {
            throw new IllegalStateException("Valkey request failed", e);
        } catch (InterruptedException e) {
            Thread.currentThread().interrupt();
            throw new IllegalStateException("Interrupted while contacting Valkey", e);
        }
    }
}
