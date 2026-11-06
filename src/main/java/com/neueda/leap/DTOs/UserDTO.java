package com.neueda.leap.DTOs;

import com.neueda.leap.enums.Role;
import com.neueda.leap.DTOs.AccountDTO;

import java.math.BigInteger;
import java.util.ArrayList;

public class UserDTO {
    /** User ID */
    private BigInteger userId;
    /** User's Role (INVESTOR, ANALYST, TRADING_HEAD, ADMIN) */
    private Role role;
    /** User's name */
    private String name;
    /** List of the user's accounts */
    private ArrayList<AccountDTO> accounts;

    public BigInteger getUserId() {
        return userId;
    }

    public String getName() {
        return name;
    }

    public ArrayList<AccountDTO> getAccounts() {
        return accounts;
    }
}
