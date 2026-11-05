package com.neueda.leap.entity;

import com.neueda.leap.enums.AccountStatus;

import java.math.BigDecimal;

public class Investor extends Account {
    private BigDecimal cashBalance;
    private AccountStatus status;
}
