package com.neueda.leap.service;

import com.neueda.leap.entity.Account;
import com.neueda.leap.entity.Investor;
import com.neueda.leap.entity.User;
import com.neueda.leap.repo.AccountRepo;
import com.neueda.leap.repo.UserRepo;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;
import org.springframework.web.server.ResponseStatusException;

import java.util.Optional;
import java.util.UUID;

import static org.junit.jupiter.api.Assertions.*;
import static org.mockito.Mockito.verify;
import static org.mockito.Mockito.when;

@ExtendWith(MockitoExtension.class)
public class AccountServiceTest {

    private final UUID USER = new UUID(6, 7);
    private final UUID WRONG_USER = new UUID(67, 7);
    private final UUID ACCOUNT = new UUID(7, 6);
    private final UUID WRONG_ACCOUNT = new UUID(67, 67);

    @Mock
    private AccountRepo accountRepo;
    @Mock
    private UserRepo userRepo;

    private User user;
    private Account account;
    private AccountService accountService;

    @BeforeEach
    void setUp() {
        user = new User(USER, "username", "pw", "email");
        account = new Investor();
        account.setUser(user);
        accountService = new AccountService(accountRepo, userRepo);
    }

    @Test
    void testGetOwnedAccount() {
        when(accountRepo.findById(ACCOUNT)).thenReturn(Optional.of(account));

        assertEquals(account, accountService.getOwnedAccount(ACCOUNT, USER));
        assertThrows(ResponseStatusException.class, () -> accountService.getOwnedAccount(WRONG_ACCOUNT, USER));
    }

    @Test
    void testAddAccount() {
        Account accountBefore = new Investor();

        when(userRepo.findById(USER)).thenReturn(Optional.of(user));
        when(accountRepo.save(accountBefore)).thenReturn(account);

        assertEquals(account, accountService.addAccount(accountBefore, USER));
        assertThrows(ResponseStatusException.class, () -> accountService.addAccount(accountBefore, WRONG_USER));
    }

    @Test
    void testGetAccountById() {
        when(accountRepo.findById(ACCOUNT)).thenReturn(Optional.of(account));

        assertEquals(account, accountService.getAccountById(ACCOUNT));
        assertThrows(ResponseStatusException.class, () -> accountService.getAccountById(WRONG_ACCOUNT));
    }
}
