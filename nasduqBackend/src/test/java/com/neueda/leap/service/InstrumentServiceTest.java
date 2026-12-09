package com.neueda.leap.service;

import com.neueda.leap.DTOs.InstrumentResponse;
import com.neueda.leap.entity.Company;
import com.neueda.leap.entity.Instrument;
import com.neueda.leap.entity.Market;
import com.neueda.leap.entity.MarketPrice;
import com.neueda.leap.entity.MarketPriceId;
import com.neueda.leap.entity.StockExchange;
import com.neueda.leap.enums.AssetClass;
import com.neueda.leap.enums.Currency;
import com.neueda.leap.repo.InstrumentRepo;
import com.neueda.leap.repo.MarketRepo;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;
import org.springframework.test.util.ReflectionTestUtils;
import org.springframework.web.server.ResponseStatusException;

import java.math.BigDecimal;
import java.time.Instant;
import java.util.List;
import java.util.Optional;
import java.util.UUID;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertNull;
import static org.junit.jupiter.api.Assertions.assertThrows;
import static org.mockito.Mockito.when;

@ExtendWith(MockitoExtension.class)
public class InstrumentServiceTest {

    private final UUID MARKET = new UUID(1, 1);
    private final UUID WRONG_MARKET = new UUID(67, 7);
    private final UUID INSTRUMENT_1 = new UUID(6767, 6767);

    @Mock
    private InstrumentRepo instrumentRepo;
    @Mock
    private MarketRepo marketRepo;
    @Mock
    private PriceService priceService;

    private Market market;
    private Instrument instrument;
    private InstrumentService instrumentService;

    @BeforeEach
    void setUp() {
        market = new Market();
        ReflectionTestUtils.setField(market, "marketId", MARKET);

        StockExchange exchange = new StockExchange();
        exchange.setName("NASDAQ");
        Company company = new Company();
        company.setName("Apple");

        instrument = new Instrument();
        instrument.setInstrumentId(INSTRUMENT_1);
        instrument.setSymbol("AAPL");
        instrument.setExchange(exchange);
        instrument.setCompany(company);
        instrument.setAssetClass(AssetClass.EQUITY);
        instrument.setCurrency(Currency.USD);
        instrument.setMarketPrices(List.of(
                price(Instant.parse("2026-01-01T00:00:00Z"), "100"),
                price(Instant.parse("2026-01-03T00:00:00Z"), "120"),
                price(Instant.parse("2026-01-02T00:00:00Z"), "110")));

        instrumentService = new InstrumentService(instrumentRepo, marketRepo, priceService);
    }

    private MarketPrice price(Instant date, String close) {
        MarketPrice price = new MarketPrice();
        ReflectionTestUtils.setField(price, "id", new MarketPriceId(INSTRUMENT_1, date));
        price.setClosePrice(new BigDecimal(close));
        return price;
    }

    @Test
    void testGetTradableInstruments() {
        when(marketRepo.findById(MARKET)).thenReturn(Optional.of(market));
        when(instrumentRepo.findByTradableTrueAndExchange_Market_MarketIdOrderBySymbolAsc(MARKET))
                .thenReturn(List.of(instrument));

        assertEquals(
                List.of(new InstrumentResponse(INSTRUMENT_1, "AAPL", "NASDAQ", "Apple",
                        AssetClass.EQUITY, Currency.USD, new BigDecimal("120"))),
                instrumentService.getTradableInstruments(MARKET));
        assertThrows(ResponseStatusException.class, () -> instrumentService.getTradableInstruments(WRONG_MARKET));
    }

    @Test
    void testGetTradableInstrumentsWithoutCompanyOrPrices() {
        instrument.setCompany(null);
        instrument.setMarketPrices(List.of());
        when(marketRepo.findById(MARKET)).thenReturn(Optional.of(market));
        when(instrumentRepo.findByTradableTrueAndExchange_Market_MarketIdOrderBySymbolAsc(MARKET))
                .thenReturn(List.of(instrument));

        InstrumentResponse response = instrumentService.getTradableInstruments(MARKET).get(0);

        assertNull(response.companyName());
        assertNull(response.latestPrice());
    }
}
