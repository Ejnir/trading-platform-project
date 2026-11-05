package com.neueda.leap.entity;

import com.neueda.leap.enums.AccountStatus;
import com.neueda.leap.enums.Role;

import java.math.BigDecimal;

import java.util.UUID;

public class Account {

    private UUID accountId;
    private String holderName;
    private Role role;
    private AccountStatus status;
    private BigDecimal cashBalance;
}
