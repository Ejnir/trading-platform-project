package com.neueda.leap.service;

import java.util.*;
import java.util.concurrent.ExecutionException;

import com.fasterxml.jackson.core.JsonProcessingException;
import com.fasterxml.jackson.databind.JsonMappingException;
import com.fasterxml.jackson.databind.ObjectMapper;
import com.neueda.leap.DTOs.data.Quote;
import com.neueda.leap.DTOs.data.QuoteResponse;
import com.neueda.leap.DTOs.data.QuoteResult;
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
    private final ObjectMapper objectMapper;

    public PriceService(
            GlideClient valkey,
            DataRetrievalService dataRetrievalService,
            @Value("${valkey.cache.ttl-seconds:300}") long ttlSeconds,
            ObjectMapper objectMapper) {
        this.valkey = valkey;
        this.dataRetrievalService = dataRetrievalService;
        this.ttlSeconds = ttlSeconds;
        this.objectMapper = objectMapper;
    }

    public List<String> reformatSymbols(List<String> symbols, Region region, AssetClass assetClass, Currency currency) {
        List<String> symbolsCopy = new ArrayList<>();
        if (assetClass == AssetClass.EQUITY) {
            if (region == Region.US) return symbolsCopy;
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
        return symbolsCopy;
    }

    // Cache-aside: Valkey's TTL guarantees anything returned is younger than ttlSeconds.
    public List<Map<String, Quote>> getStockInfo(String[] symbols, Region region, AssetClass assetClass, Currency currency) {
        String[] sorted = symbols.clone();
        Arrays.sort(sorted);
        List<Map<String, Quote>> quotes = new ArrayList<>();
        List<String> oldUncachedSymbols = new ArrayList<>();
        try {
            for (String symbol : sorted) {
                String cachedJson = valkey.get(symbol).get();
                if (cachedJson != null) {
                    Quote cachedQuote = objectMapper.readValue(cachedJson, Quote.class);
                    quotes.add(new HashMap<>(Map.of(symbol, cachedQuote)));
                } else {
                    oldUncachedSymbols.add(symbol);
                }
            }
            List<String> reformatted_symbols = reformatSymbols(oldUncachedSymbols, region, assetClass, currency);
            String data = dataRetrievalService.getItems(reformatted_symbols.toArray(String[]::new));

            // Match data output from API to quote DTOs
            QuoteResponse response = objectMapper.readValue(data, QuoteResponse.class);
            for (QuoteResult result : response.getData().getQuotes()) {
                if (result.getQuote() != null) {
                    // Correctly put new data into cache
                    Quote quote = result.getQuote();
                    valkey.set(quote.getSymbol(), objectMapper.writeValueAsString(quote));
                    quotes.add(new HashMap<>(Map.of(quote.getSymbol(),, quote)));
                } else {
                    valkey.set(result.getQuote().getSymbol(), objectMapper.writeValueAsString(result.getQuote()));
                    quotes.add(new HashMap<>(Map.of(result.getQuote().getSymbol(), result.getQuote())));
                }
            }



//            String fresh = dataRetrievalService.getItems(sorted);
//            if (fresh != null) {
//                valkey.set(key, fresh, SetOptions.builder().expiry(Expiry.Seconds(ttlSeconds)).build()).get();
//            }
//            return fresh;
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
}
