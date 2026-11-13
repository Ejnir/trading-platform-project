package com.neueda.leap.service;

import com.neueda.leap.repo.AccountRepo;
import org.springframework.stereotype.Service;

@Service
public class AccountService {
    private final AccountRepo AccountRepo;

    public AccountService(AccountRepo AccountRepo) {
        this.AccountRepo = AccountRepo;
    }
}
