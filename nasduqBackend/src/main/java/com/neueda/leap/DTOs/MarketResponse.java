package com.neueda.leap.DTOs;

import com.neueda.leap.entity.Market;

import java.util.UUID;

public record MarketResponse(UUID marketId, String marketSymbol) {
    public static MarketResponse from(Market market) {
        return new MarketResponse(market.getMarketId(), market.getMarketSymbol());
    }
}