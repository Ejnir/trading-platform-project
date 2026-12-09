package com.neueda.leap.service;

import com.neueda.leap.entity.Account;
import com.neueda.leap.entity.Analyst;
import com.neueda.leap.entity.Investor;
import com.neueda.leap.entity.User;
import com.neueda.leap.enums.AccountStatus;
import org.springframework.test.util.ReflectionTestUtils;
import com.neueda.leap.repo.AccountRepo;
import com.neueda.leap.repo.CashMovementRepo;
import com.neueda.leap.entity.CashMovement;
import org.mockito.ArgumentCaptor;
import com.neueda.leap.repo.UserRepo;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;
import org.springframework.http.HttpStatus;
import org.springframework.web.server.ResponseStatusException;

import java.math.BigDecimal;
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
    @Mock
    private CashMovementRepo cashMovementRepo;

    private User user;
    private Account account;
    private AccountService accountService;

    @BeforeEach
    void setUp() {
        user = new User(USER, "username", "pw", "email");
        account = new Investor();
        account.setUser(user);
        accountService = new AccountService(accountRepo, userRepo, cashMovementRepo);
    }

    @Test
    void testGetOwnedAccount() {
        when(accountRepo.findById(ACCOUNT)).thenReturn(Optional.of(account));

        assertEquals(account, accountService.getOwnedAccount(ACCOUNT, USER));
        assertThrows(ResponseStatusException.class, () -> accountService.getOwnedAccount(WRONG_ACCOUNT, USER));
    }

    @Test
    void testGetOwnedAccountOfRequiredTypeReturnsIt() {
        when(accountRepo.findById(ACCOUNT)).thenReturn(Optional.of(account));

        assertSame(account, accountService.getOwnedAccount(ACCOUNT, USER, Investor.class));
    }

    @Test
    void testGetOwnedAccountOfWrongTypeIsForbidden() {
        when(accountRepo.findById(ACCOUNT)).thenReturn(Optional.of(account));

        ResponseStatusException ex = assertThrows(ResponseStatusException.class,
                () -> accountService.getOwnedAccount(ACCOUNT, USER, Analyst.class));
        assertEquals(HttpStatus.FORBIDDEN, ex.getStatusCode());
    }

    @Test
    void testGetOwnedAccountOfTypeStillHidesOtherUsersAccounts() {
        when(accountRepo.findById(ACCOUNT)).thenReturn(Optional.of(account));

        ResponseStatusException ex = assertThrows(ResponseStatusException.class,
                () -> accountService.getOwnedAccount(ACCOUNT, WRONG_USER, Investor.class));
        assertEquals(HttpStatus.NOT_FOUND, ex.getStatusCode());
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

    @Test
    void testDepositAddsToCashBalance() {
        ReflectionTestUtils.setField(account, "accountId", ACCOUNT);
        ((Investor) account).setCashBalance(new BigDecimal("10.00"));
        when(accountRepo.findByIdForUpdate(ACCOUNT)).thenReturn(Optional.of(account));
        when(accountRepo.save(account)).thenReturn(account);

        Investor result = accountService.deposit(ACCOUNT, USER, new BigDecimal("5.25"));

        assertEquals(new BigDecimal("15.25"), result.getCashBalance());
        ArgumentCaptor<CashMovement> captor = ArgumentCaptor.forClass(CashMovement.class);
        verify(cashMovementRepo).save(captor.capture());
        assertEquals("DEPOSIT", captor.getValue().getMovementType());
        assertEquals(new BigDecimal("5.25"), captor.getValue().getAmount());
        assertNull(captor.getValue().getOrderEvent());
        assertNotNull(captor.getValue().getOccurredAt());
    }

    @Test
    void testDepositToAnotherUsersAccountIsNotFound() {
        when(accountRepo.findByIdForUpdate(ACCOUNT)).thenReturn(Optional.of(account));

        assertThrows(ResponseStatusException.class,
                () -> accountService.deposit(ACCOUNT, WRONG_USER, BigDecimal.ONE));
    }

    @Test
    void testDepositToInactiveAccountIsRejected() {
        account.setAccountStatus(AccountStatus.FROZEN);
        when(accountRepo.findByIdForUpdate(ACCOUNT)).thenReturn(Optional.of(account));

        assertThrows(ResponseStatusException.class,
                () -> accountService.deposit(ACCOUNT, USER, BigDecimal.ONE));
    }
}
