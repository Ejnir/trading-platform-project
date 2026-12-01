package com.neueda.leap.service;

import java.util.Arrays;
import java.util.List;

import org.springframework.core.env.Environment;
import org.springframework.stereotype.Component;

import com.neueda.leap.enums.AssetClass;
import com.neueda.leap.enums.Region;

// Ordered most-popular first. Keys: quote.filler.EQUITY.<REGION>, quote.filler.CRYPTO, quote.filler.FX.
@Component
public class PopularSymbolProvider {
    private final Environment environment;

    public PopularSymbolProvider(Environment environment) {
        this.environment = environment;
    }

    public List<String> getPopular(Region region, AssetClass assetClass) {
        String key = assetClass == AssetClass.EQUITY
                ? "quote.filler.EQUITY." + region
                : "quote.filler." + assetClass;
        String value = environment.getProperty(key, "");
        return Arrays.stream(value.split(","))
                .map(String::trim)
                .filter(s -> !s.isEmpty())
                .toList();
    }
}
