package com.neueda.leap.service;

import com.neueda.leap.enums.Currency;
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
import org.springframework.http.HttpStatusCode;
import org.springframework.web.server.ResponseStatusException;

import java.math.BigDecimal;
import java.util.List;
import java.util.Optional;
import java.util.UUID;

import static org.junit.jupiter.api.Assertions.*;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.Mockito.never;
import static org.mockito.Mockito.verify;
import static org.mockito.Mockito.when;

@ExtendWith(MockitoExtension.class)
class AccountServiceTest {

    private final UUID userId = new UUID(6, 7);
    private final UUID wrongUserId = new UUID(67, 7);
    private final UUID accountId = new UUID(7, 6);
    private final UUID wrongAccountId = new UUID(67, 67);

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
        user = new User(userId, "username", "pw", "email");
        account = new Investor();
        account.setUser(user);
        accountService = new AccountService(accountRepo, userRepo, cashMovementRepo);
    }

    @Test
    void testGetOwnedAccount() {
        when(accountRepo.findById(accountId)).thenReturn(Optional.of(account));

        assertEquals(account, accountService.getOwnedAccount(accountId, userId));
        assertThrows(ResponseStatusException.class, () -> accountService.getOwnedAccount(wrongAccountId, userId));
    }

    @Test
    void testGetOwnedAccountOfRequiredTypeReturnsIt() {
        when(accountRepo.findById(accountId)).thenReturn(Optional.of(account));

        assertSame(account, accountService.getOwnedAccount(accountId, userId, Investor.class));
    }

    @Test
    void testGetOwnedAccountOfWrongTypeIsForbidden() {
        when(accountRepo.findById(accountId)).thenReturn(Optional.of(account));

        ResponseStatusException ex = assertThrows(ResponseStatusException.class,
                () -> accountService.getOwnedAccount(accountId, userId, Analyst.class));
        assertEquals(HttpStatus.FORBIDDEN, ex.getStatusCode());
    }

    @Test
    void testGetOwnedAccountOfTypeStillHidesOtherUsersAccounts() {
        when(accountRepo.findById(accountId)).thenReturn(Optional.of(account));

        ResponseStatusException ex = assertThrows(ResponseStatusException.class,
                () -> accountService.getOwnedAccount(accountId, wrongUserId, Investor.class));
        assertEquals(HttpStatus.NOT_FOUND, ex.getStatusCode());
    }

    @Test
    void testAddAccount() {
        Account accountBefore = new Investor();

        when(userRepo.findById(userId)).thenReturn(Optional.of(user));
        when(accountRepo.save(accountBefore)).thenReturn(account);

        assertEquals(account, accountService.addAccount(accountBefore, userId));
        assertThrows(ResponseStatusException.class, () -> accountService.addAccount(accountBefore, wrongUserId));
    }

    @Test
    void testGetAccountById() {
        when(accountRepo.findById(accountId)).thenReturn(Optional.of(account));

        assertEquals(account, accountService.getAccountById(accountId));
        assertThrows(ResponseStatusException.class, () -> accountService.getAccountById(wrongAccountId));
    }

    @Test
    void testDepositAddsToCashBalance() {
        ReflectionTestUtils.setField(account, "accountId", accountId);
        ((Investor) account).setBalance(Currency.USD, new BigDecimal("10.00"));
        when(accountRepo.findByIdForUpdate(accountId)).thenReturn(Optional.of(account));
        when(accountRepo.save(account)).thenReturn(account);

        Investor result = accountService.deposit(accountId, userId, new BigDecimal("5.25"), Currency.USD);

        assertEquals(new BigDecimal("15.25"), result.getBalance(Currency.USD));
        ArgumentCaptor<CashMovement> captor = ArgumentCaptor.forClass(CashMovement.class);
        verify(cashMovementRepo).save(captor.capture());
        assertEquals("DEPOSIT", captor.getValue().getMovementType());
        assertEquals(new BigDecimal("5.25"), captor.getValue().getAmount());
        assertNull(captor.getValue().getOrderEvent());
        assertNotNull(captor.getValue().getOccurredAt());
    }

    @Test
    void testDepositToAnotherUsersAccountIsNotFound() {
        when(accountRepo.findByIdForUpdate(accountId)).thenReturn(Optional.of(account));

        assertThrows(ResponseStatusException.class,
                () -> accountService.deposit(accountId, wrongUserId, BigDecimal.ONE, Currency.USD));
    }

    @Test
    void testDepositToInactiveAccountIsRejected() {
        account.setAccountStatus(AccountStatus.FROZEN);
        when(accountRepo.findByIdForUpdate(accountId)).thenReturn(Optional.of(account));

        assertThrows(ResponseStatusException.class,
                () -> accountService.deposit(accountId, userId, BigDecimal.ONE, Currency.USD));
    }

    private HttpStatusCode statusOf(Runnable action) {
        return assertThrows(ResponseStatusException.class, action::run).getStatusCode();
    }

    @Test
    void testGetAccountsForUser() {
        when(accountRepo.findByUserUserId(userId)).thenReturn(List.of(account));

        assertEquals(List.of(account), accountService.getAccountsForUser(userId).toList());
    }

    @Test
    void testGetOwnedAccountOfAnotherUserIsNotFound() {
        when(accountRepo.findById(accountId)).thenReturn(Optional.of(account));

        assertEquals(HttpStatus.NOT_FOUND, statusOf(() -> accountService.getOwnedAccount(accountId, wrongUserId)));
    }

    @Test
    void testDepositToMissingAccountIsNotFound() {
        when(accountRepo.findByIdForUpdate(accountId)).thenReturn(Optional.empty());

        assertEquals(HttpStatus.NOT_FOUND, statusOf(() -> accountService.deposit(accountId, userId, BigDecimal.ONE, Currency.USD)));
    }

    @Test
    void testDepositToNonInvestorIsForbiddenAndRecordsNothing() {
        Analyst analyst = new Analyst();
        analyst.setUser(user);
        when(accountRepo.findByIdForUpdate(accountId)).thenReturn(Optional.of(analyst));

        assertEquals(HttpStatus.FORBIDDEN, statusOf(() -> accountService.deposit(accountId, userId, BigDecimal.ONE, Currency.USD)));
        verify(cashMovementRepo, never()).save(any(CashMovement.class));
    }

    @Test
    void testInactiveAccountDepositIsAConflictAndLeavesTheBalanceAlone() {
        Investor investor = (Investor) account;
        investor.setAccountStatus(AccountStatus.CLOSED);
        investor.setBalance(Currency.USD, new BigDecimal("10"));
        when(accountRepo.findByIdForUpdate(accountId)).thenReturn(Optional.of(account));

        assertEquals(HttpStatus.CONFLICT, statusOf(() -> accountService.deposit(accountId, userId, BigDecimal.ONE, Currency.USD)));
        assertEquals(new BigDecimal("10"), investor.getBalance(Currency.USD));
        verify(accountRepo, never()).save(any(Account.class));
    }

    @Test
    void testDepositWithoutExistingBalanceStartsFromZero() {
        ((Investor) account).setBalance(Currency.USD, null);
        when(accountRepo.findByIdForUpdate(accountId)).thenReturn(Optional.of(account));
        when(accountRepo.save(account)).thenReturn(account);

        assertEquals(new BigDecimal("7.50"),
                accountService.deposit(accountId, userId, new BigDecimal("7.50"), Currency.USD).getBalance(Currency.USD));
    }

    @Test
    void testAddAccountAssignsTheCurrentUser() {
        Account fresh = new Investor();
        when(userRepo.findById(userId)).thenReturn(Optional.of(user));
        when(accountRepo.save(fresh)).thenReturn(fresh);

        accountService.addAccount(fresh, userId);

        assertSame(user, fresh.getUser());
    }
}
