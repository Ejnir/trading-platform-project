package com.neueda.leap.entity;

import com.neueda.leap.enums.AccountStatus;
import com.neueda.leap.enums.Role;

import java.math.BigDecimal;

import java.util.List;
import java.util.UUID;

public abstract class Account {
    private UUID accountId;
    private UUID userId;
    private String accountName;
    private Role role;
    private List<Holding> holdings;
    private List<CashMovement> cashMovements;
}
