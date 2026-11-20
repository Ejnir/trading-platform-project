package com.neueda.leap.service;

import com.neueda.leap.entity.Account;
import com.neueda.leap.entity.User;
import com.neueda.leap.repo.AccountRepo;
import com.neueda.leap.repo.UserRepo;
import lombok.AllArgsConstructor;
import org.springframework.http.HttpStatus;
import org.springframework.stereotype.Service;
import org.springframework.web.server.ResponseStatusException;

import java.util.UUID;
import java.util.stream.Stream;

@Service
@AllArgsConstructor
public class AccountService {
    private final AccountRepo accountRepo;

    private final UserRepo userRepo;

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

    public Account addAccount(Account account, UUID currentUserId) {
        User user = userRepo.findById(currentUserId)
                .orElseThrow(() -> new ResponseStatusException(HttpStatus.UNAUTHORIZED, "Current user not found: "
                        + currentUserId));
        account.setUser(user);
        return accountRepo.save(account);
    }
}
