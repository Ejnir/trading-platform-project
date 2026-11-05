package com.neueda.leap.entity;

import java.util.UUID;

import com.neueda.leap.enums.AssetClass;
import com.neueda.leap.enums.Currency;

public class Instrument {
    private String symbol;
    private AssetClass assetClass;
    private UUID companyId;
    private UUID marketId;
    private Currency currency;
    private boolean tradable;
}
