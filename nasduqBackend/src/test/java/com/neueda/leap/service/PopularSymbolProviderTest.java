package com.neueda.leap.service;

import com.neueda.leap.enums.AssetClass;
import com.neueda.leap.enums.Region;
import org.junit.jupiter.api.Test;
import org.springframework.mock.env.MockEnvironment;

import java.util.List;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertTrue;

class PopularSymbolProviderTest {

    private final MockEnvironment environment = new MockEnvironment();
    private final PopularSymbolProvider provider = new PopularSymbolProvider(environment);

    @Test
    void testEquitySymbolsAreReadPerRegionInConfiguredOrder() {
        environment.setProperty("quote.filler.EQUITY.US", "AAPL,MSFT,NVDA");
        environment.setProperty("quote.filler.EQUITY.IN", "INFY,TCS");

        assertEquals(List.of("AAPL", "MSFT", "NVDA"), provider.getPopular(Region.US, AssetClass.EQUITY));
        assertEquals(List.of("INFY", "TCS"), provider.getPopular(Region.IN, AssetClass.EQUITY));
    }

    @Test
    void testWhitespaceAndEmptyEntriesAreDropped() {
        environment.setProperty("quote.filler.EQUITY.US", " AAPL , ,MSFT,, ");

        assertEquals(List.of("AAPL", "MSFT"), provider.getPopular(Region.US, AssetClass.EQUITY));
    }

    @Test
    void testCryptoAndFxIgnoreTheRegion() {
        environment.setProperty("quote.filler.CRYPTO", "BTC,ETH");
        environment.setProperty("quote.filler.FX", "EURUSD");

        assertEquals(List.of("BTC", "ETH"), provider.getPopular(Region.US, AssetClass.CRYPTO));
        assertEquals(List.of("BTC", "ETH"), provider.getPopular(Region.IN, AssetClass.CRYPTO));
        assertEquals(List.of("EURUSD"), provider.getPopular(Region.UK, AssetClass.FX));
    }

    @Test
    void testUnconfiguredOrBlankSettingGivesNoSymbols() {
        environment.setProperty("quote.filler.EQUITY.UK", "   ");

        assertTrue(provider.getPopular(Region.US, AssetClass.EQUITY).isEmpty());
        assertTrue(provider.getPopular(Region.UK, AssetClass.EQUITY).isEmpty());
        assertTrue(provider.getPopular(Region.US, AssetClass.CRYPTO).isEmpty());
    }

    @Test
    void testEquitySettingsDoNotLeakIntoOtherAssetClasses() {
        environment.setProperty("quote.filler.EQUITY.US", "AAPL");

        assertTrue(provider.getPopular(Region.US, AssetClass.FX).isEmpty());
    }
}
