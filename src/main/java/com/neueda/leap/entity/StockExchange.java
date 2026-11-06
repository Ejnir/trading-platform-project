package com.neueda.leap.entity;

import com.neueda.leap.enums.Currency;
import com.neueda.leap.enums.Region;

import java.util.List;
import java.util.UUID;

public class StockExchange {
    private UUID exchangeId;
    private UUID marketId;
    private String name;
    private Region region;
    private Currency currency;
    private List<Instrument> instruments;
}
