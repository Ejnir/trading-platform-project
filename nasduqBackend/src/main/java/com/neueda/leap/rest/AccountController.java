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
import com.neueda.leap.service.AccountService;
import com.neueda.leap.service.CurrentUserProvider;
import jakarta.validation.Valid;
import lombok.AllArgsConstructor;
import org.springframework.http.HttpStatus;
import org.springframework.web.server.ResponseStatusException;
import org.springframework.web.bind.annotation.*;

import java.util.List;
import java.util.UUID;

@RestController
@RequestMapping("/accounts")
@AllArgsConstructor
public class AccountController {

    private final AccountService accountService;

    private final CurrentUserProvider currentUserProvider;
    
    @GetMapping
    public List<AccountResponse> getAllAccounts() {
        return accountService.getAccountsForUser(currentUserProvider.getCurrentUserId())
                .map(AccountResponse::from)
                .toList();
    }
    
    @GetMapping("/{accountId}")
    public AccountResponse getAccountById(@PathVariable("accountId") UUID id) {
        return AccountResponse.from(accountService.getOwnedAccount(id, currentUserProvider.getCurrentUserId()));
    }
    
    @PostMapping
    public AccountResponse addAccount(@Valid @RequestBody AccountCreateRequest request) {
        UUID currentUserId = currentUserProvider.getCurrentUserId();
        Account account = createAccount(request.role());
        account.setAccountName(request.accountName());
        return AccountResponse.from(accountService.addAccount(account, currentUserId));
    }

    private Account createAccount(AccountType role) {
        return switch (role) {
            case INVESTOR -> new Investor();
            case ANALYST -> new Analyst();
            case TRADING_HEAD -> new TradingHead();
        };
    }
}
