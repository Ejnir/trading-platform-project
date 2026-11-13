package com.neueda.leap.service;

import java.util.Arrays;
import java.util.concurrent.ExecutionException;

import org.springframework.beans.factory.annotation.Value;
import org.springframework.stereotype.Service;

import com.neueda.leap.api.DataRetrievalService;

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

    // Cache-aside: Valkey's TTL guarantees anything returned is younger than ttlSeconds.
    public String getQuotes(String[] symbols) {
        String[] sorted = symbols.clone();
        Arrays.sort(sorted);
        String key = "quotes:" + String.join(",", sorted);
        try {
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
