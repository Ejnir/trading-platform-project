package com.neueda.leap.dtos;

import com.neueda.leap.entity.Company;
import com.neueda.leap.entity.Holding;
import com.neueda.leap.entity.Instrument;
import com.neueda.leap.entity.Investor;
import com.neueda.leap.entity.Market;
import com.neueda.leap.entity.StockExchange;
import com.neueda.leap.enums.AssetClass;
import com.neueda.leap.enums.Currency;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.springframework.test.util.ReflectionTestUtils;

import java.math.BigDecimal;
import java.util.UUID;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertNull;

class HoldingResponseTest {

    private final UUID holdingId = new UUID(1, 1);
    private final UUID instrumentId = new UUID(2, 2);
    private final UUID marketId = new UUID(3, 3);

    private Holding holding;
    private Instrument instrument;

    @BeforeEach
    void setUp() {
        Market market = new Market();
        ReflectionTestUtils.setField(market, "marketId", marketId);
        StockExchange exchange = new StockExchange();
        exchange.setMarket(market);
        exchange.setName("NASDAQ");
        Company company = new Company();
        company.setName("Apple Inc.");
        instrument = new Instrument();
        instrument.setInstrumentId(instrumentId);
        instrument.setSymbol("AAPL");
        instrument.setCurrency(Currency.GBP);
        instrument.setExchange(exchange);
        instrument.setCompany(company);
        instrument.setAssetClass(AssetClass.EQUITY);
        Investor account = new Investor();
        account.setAccountName("main");
        holding = new Holding();
        ReflectionTestUtils.setField(holding, "holdingId", holdingId);
        holding.setInstrument(instrument);
        holding.setAccount(account);
        holding.setQuantity(12);
        holding.setAverageCost(new BigDecimal("101.25"));
    }

    @Test
    void testAllFieldsAreMappedFromTheHolding() {
        assertEquals(new HoldingResponse(holdingId, instrumentId, marketId, "AAPL", "NASDAQ", "Apple Inc.",
                AssetClass.EQUITY, "main", 12, new BigDecimal("101.25"), Currency.GBP), HoldingResponse.from(holding));
    }

    @Test
    void testInstrumentWithoutCompanyHasNoCompanyName() {
        instrument.setCompany(null);

        assertNull(HoldingResponse.from(holding).companyName());
    }
}
