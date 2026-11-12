package com.neueda.leap.rest;

import com.neueda.leap.DTOs.AccountCreateRequest;
import com.neueda.leap.DTOs.AccountResponse;
import com.neueda.leap.entity.Analyst;
import com.neueda.leap.entity.Account;
import com.neueda.leap.entity.Investor;
import com.neueda.leap.entity.TradingHead;
import com.neueda.leap.entity.User;
import com.neueda.leap.enums.AccountType;
import com.neueda.leap.repo.AccountRepo;
import com.neueda.leap.repo.UserRepo;
import com.neueda.leap.service.CurrentUserProvider;
import jakarta.validation.Valid;
import org.springframework.http.HttpStatus;
import org.springframework.web.server.ResponseStatusException;
import org.springframework.web.bind.annotation.*;

import java.util.List;
import java.util.UUID;

@RestController
@RequestMapping("/accounts")
public class AccountController {
    
    private final AccountRepo accountRepo;
    
    private final UserRepo userRepo;
    private final CurrentUserProvider currentUserProvider;

    public AccountController(AccountRepo accountRepo, UserRepo userRepo, CurrentUserProvider currentUserProvider) {
        this.accountRepo = accountRepo;
        this.userRepo = userRepo;
        this.currentUserProvider = currentUserProvider;
    }
    
    @GetMapping
    public List<AccountResponse> getAllAccounts() {
        return accountRepo.findAll().stream()
                .map(AccountResponse::from)
                .toList();
    }
    
    @GetMapping("/{accountId}")
    public AccountResponse getAccountById(@PathVariable("accountId") UUID id) {
        Account account = accountRepo.findById(id)
                .orElseThrow(() -> new ResponseStatusException(HttpStatus.NOT_FOUND,
                        "Account not found: " + id));
        return AccountResponse.from(account);
    }
    
    @PostMapping
    public AccountResponse addAccount(@Valid @RequestBody AccountCreateRequest request) {
        UUID currentUserId = currentUserProvider.getCurrentUserId();
        User user = userRepo.findById(currentUserId)
                .orElseThrow(() -> new ResponseStatusException(HttpStatus.UNAUTHORIZED,
                        "Current user not found: " + currentUserId));
        Account account = createAccount(request.role());
        account.setAccountName(request.accountName());
        account.setUser(user);
        return AccountResponse.from(accountRepo.save(account));
    }

    private Account createAccount(AccountType role) {
        return switch (role) {
            case INVESTOR -> new Investor();
            case ANALYST -> new Analyst();
            case TRADING_HEAD -> new TradingHead();
        };
    }
}
