package com.neueda.leap.rest;

import com.neueda.leap.dtos.AccountCreateRequest;
import com.neueda.leap.dtos.AccountResponse;
import com.neueda.leap.dtos.ConversionRequest;
import com.neueda.leap.dtos.DepositRequest;
import com.neueda.leap.entity.Analyst;
import com.neueda.leap.entity.Account;
import com.neueda.leap.entity.Investor;
import com.neueda.leap.entity.TradingHead;
import com.neueda.leap.entity.User;
import com.neueda.leap.enums.AccountType;
import com.neueda.leap.repo.AccountRepo;
import com.neueda.leap.repo.UserRepo;
import com.neueda.leap.service.AccountService;
import com.neueda.leap.service.CurrencyConversionService;
import com.neueda.leap.service.CurrentUserProvider;
import com.neueda.leap.service.OrderService;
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
    private final OrderService orderService;
    private final CurrencyConversionService conversionService;
    
    @GetMapping
    public List<AccountResponse> getAllAccounts() {
        return accountService.getAccountsForUser(currentUserProvider.getCurrentUserId())
                .map(this::toResponse)
                .toList();
    }
    
    @GetMapping("/{accountId}")
    public AccountResponse getAccountById(@PathVariable("accountId") UUID id) {
        return toResponse(accountService.getOwnedAccount(id, currentUserProvider.getCurrentUserId()));
    }
    
    @PostMapping("/{accountId}/deposits")
    public AccountResponse deposit(@PathVariable("accountId") UUID id, @Valid @RequestBody DepositRequest request) {
        return toResponse(accountService.deposit(id, currentUserProvider.getCurrentUserId(), request.amount(), request.currency()));
    }

    @PostMapping("/{accountId}/conversions")
    public AccountResponse convert(@PathVariable("accountId") UUID id, @Valid @RequestBody ConversionRequest request) {
        return toResponse(conversionService.convert(id, currentUserProvider.getCurrentUserId(),
                request.from(), request.to(), request.amount()));
    }

    @PostMapping
    public AccountResponse addAccount(@Valid @RequestBody AccountCreateRequest request) {
        UUID currentUserId = currentUserProvider.getCurrentUserId();
        Account account = createAccount(request.role());
        account.setAccountName(request.accountName());
        return toResponse(accountService.addAccount(account, currentUserId));
    }

    private AccountResponse toResponse(Account account) {
        return AccountResponse.from(account, account instanceof Investor investor
                ? orderService.getBuyingPowers(investor)
                : null);
    }

    private Account createAccount(AccountType role) {
        if (role == AccountType.TRADING_HEAD) {
            return new TradingHead();
        }
        if (role != AccountType.INVESTOR) {
            throw new ResponseStatusException(HttpStatus.FORBIDDEN, "Only investor and trading head accounts may be self-created.");
        }
        return new Investor();
    }
}
