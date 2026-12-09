package com.neueda.leap.service;

import com.neueda.leap.entity.Account;
import com.neueda.leap.entity.CashMovement;
import com.neueda.leap.entity.Investor;
import com.neueda.leap.enums.AccountStatus;
import com.neueda.leap.enums.Currency;
import com.neueda.leap.entity.User;
import com.neueda.leap.dtos.CashMovementResponse;
import com.neueda.leap.repo.AccountRepo;
import com.neueda.leap.repo.CashMovementRepo;
import com.neueda.leap.repo.UserRepo;
import lombok.AllArgsConstructor;
import org.springframework.http.HttpStatus;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.web.server.ResponseStatusException;

import java.math.BigDecimal;
import java.time.Instant;
import java.util.UUID;
import java.util.List;
import java.util.stream.Stream;

@Service
@AllArgsConstructor
public class AccountService {
    private final AccountRepo accountRepo;

    private final UserRepo userRepo;

    private final CashMovementRepo cashMovementRepo;

    public Stream<Account> getAccountsForUser(UUID userId) {
        return accountRepo.findByUserUserId(userId).stream();
    }

    public Account getAccountById(UUID id) {
        return accountRepo.findById(id)
                .orElseThrow(() -> new ResponseStatusException(HttpStatus.NOT_FOUND, "Account not found: " + id));
    }

    public Account getOwnedAccount(UUID accountId, UUID userId) {
        Account account = getAccountById(accountId);
        // 404 rather than 403 so account ids of other users aren't confirmed to exist
        if (!account.getUser().getUserId().equals(userId)) {
            throw new ResponseStatusException(HttpStatus.NOT_FOUND, "Account not found: " + accountId);
        }
        return account;
    }

    @Transactional(readOnly = true)
    public List<CashMovementResponse> getCashMovements(UUID accountId, UUID userId) {
        getOwnedAccount(accountId, userId, Investor.class);
        return cashMovementRepo.findByAccountAccountIdOrderByOccurredAtAsc(accountId).stream()
                .map(CashMovementResponse::from)
                .toList();
    }

    // 403 rather than 404: the account is the caller's own, it just has the wrong role for this resource
    public <T extends Account> T getOwnedAccount(UUID accountId, UUID userId, Class<T> type) {
        Account account = getOwnedAccount(accountId, userId);
        if (!type.isInstance(account)) {
            throw new ResponseStatusException(HttpStatus.FORBIDDEN, "This account type cannot access this resource.");
        }
        return type.cast(account);
    }

    @Transactional
    public Investor deposit(UUID accountId, UUID userId, BigDecimal amount, Currency currency) {
        // Lock the row so concurrent deposits and orders don't overwrite each other's balance
        Account account = accountRepo.findByIdForUpdate(accountId)
                .filter(a -> a.getUser().getUserId().equals(userId))
                .orElseThrow(() -> new ResponseStatusException(HttpStatus.NOT_FOUND, "Account not found: " + accountId));
        if (!(account instanceof Investor investor)) {
            throw new ResponseStatusException(HttpStatus.FORBIDDEN, "Only investor accounts can receive deposits.");
        }
        if (investor.getAccountStatus() != AccountStatus.ACTIVE) {
            throw new ResponseStatusException(HttpStatus.CONFLICT, "Account is not active.");
        }
        investor.setBalance(currency, investor.getBalance(currency).add(amount));
        Investor saved = accountRepo.save(investor);

        CashMovement movement = new CashMovement();
        movement.setAccount(saved);
        movement.setMovementType("DEPOSIT");
        movement.setAmount(amount);
        movement.setOccurredAt(Instant.now());
        movement.setCurrency(currency);
        cashMovementRepo.save(movement);
        return saved;
    }

    public Account addAccount(Account account, UUID currentUserId) {
        User user = userRepo.findById(currentUserId)
                .orElseThrow(() -> new ResponseStatusException(HttpStatus.UNAUTHORIZED, "Current user not found: "
                        + currentUserId));
        account.setUser(user);
        return accountRepo.save(account);
    }
}
