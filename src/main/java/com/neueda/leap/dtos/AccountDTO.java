package com.neueda.leap.dtos;

import java.math.BigInteger;

public abstract class AccountDTO {
    /** Account ID */
    private BigInteger accountId;
    /** User that owns the account */
    private UserDTO user;
}
