package com.neueda.leap.entity;

import jakarta.persistence.DiscriminatorValue;
import jakarta.persistence.Entity;

@Entity
@DiscriminatorValue("TRADING_HEAD")
public class TradingHead extends Account {
}
