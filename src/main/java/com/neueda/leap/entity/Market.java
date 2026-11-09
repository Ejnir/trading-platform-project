package com.neueda.leap.entity;

import java.util.List;
import java.util.UUID;

public class Market {
    private UUID marketId;
    private String marketSymbol;
    private UUID companyId;
    private List<StockExchange> stockExchanges;
}
