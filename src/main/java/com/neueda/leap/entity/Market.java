package com.neueda.leap.entity;

import java.math.BigInteger;
import java.util.List;
import java.util.UUID;

public class Market {
    private UUID marketId;
    private String symbol;
    private BigInteger companyId;
    private List<StockExchange> stockExchanges;
}
