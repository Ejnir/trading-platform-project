package com.neueda.leap.entity;

import java.math.BigInteger;

import com.neueda.leap.enums.AssetClass;
import com.neueda.leap.enums.Currency;

public class Instrument {
    private String symbol;
    private AssetClass assetClass;
    private BigInteger companyId;
    private int marketId; 
    private Currency currency;
    private boolean tradable;
}
