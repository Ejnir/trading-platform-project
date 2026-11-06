package com.neueda.leap.rest;

import com.neueda.leap.entity.Account;
import com.neueda.leap.repo.AccountRepo;
import org.springframework.web.bind.annotation.*;

import java.util.List;
import java.util.Optional;
import java.util.UUID;

@RestController
@RequestMapping("/accounts")
public class AccountController {
    
    private final AccountRepo accountRepo;
    
    public AccountController(AccountRepo accountRepo) {
        this.accountRepo = accountRepo;
    }
    
    @GetMapping
    public List<Account> getAllAccounts() {
        return accountRepo.findAll();
    }
    
    @GetMapping("/{accountId}")
    public Optional<Account> getAccountById(@PathVariable("accountId") UUID id) {
        return accountRepo.findById(id);
    }
    
    @PostMapping
    public Account addAccount(@RequestBody Account account) {
        System.out.println(account.getAccountName());
        return accountRepo.save(account);
    }
}
