package com.neueda.leap.rest;

import com.neueda.leap.enums.Currency;
import com.neueda.leap.entity.Investor;
import com.neueda.leap.entity.TradingHead;
import com.neueda.leap.entity.User;
import com.neueda.leap.service.AccountService;
import com.neueda.leap.service.CurrentUserProvider;
import com.neueda.leap.service.OrderService;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.webmvc.test.autoconfigure.WebMvcTest;
import org.springframework.http.HttpStatus;
import org.springframework.http.MediaType;
import org.springframework.test.context.bean.override.mockito.MockitoBean;
import org.springframework.test.util.ReflectionTestUtils;
import org.springframework.test.web.servlet.MockMvc;
import org.springframework.web.server.ResponseStatusException;

import java.util.UUID;
import java.util.stream.Stream;

import static org.mockito.ArgumentMatchers.any;
import static org.mockito.ArgumentMatchers.eq;
import static org.mockito.Mockito.never;
import static org.mockito.Mockito.verify;
import static org.mockito.Mockito.when;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

@WebMvcTest(AccountController.class)
class AccountControllerTest {

    private final UUID user = new UUID(6, 7);
    private final UUID accountId = new UUID(7, 6);
    private final UUID wrongAccountId = new UUID(67, 7);

    @Autowired
    private MockMvc mockMvc;
    @MockitoBean
    private com.neueda.leap.service.CurrencyConversionService conversionService;
    @MockitoBean
    private AccountService accountService;
    @MockitoBean
    private CurrentUserProvider currentUserProvider;
    @MockitoBean
    private OrderService orderService;

    private Investor account;

    @BeforeEach
    void setUp() {
        account = new Investor();
        ReflectionTestUtils.setField(account, "accountId", accountId);
        account.setAccountName("main");
        account.setUser(new User(user, "username", "pw", "email"));
        when(currentUserProvider.getCurrentUserId()).thenReturn(user);
    }

    @Test
    void testGetAllAccounts() throws Exception {
        when(accountService.getAccountsForUser(user)).thenReturn(Stream.of(account));

        mockMvc.perform(get("/accounts"))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$[0].accountId").value(accountId.toString()))
                .andExpect(jsonPath("$[0].accountName").value("main"))
                .andExpect(jsonPath("$[0].role").value("INVESTOR"));
    }

    @Test
    void testGetAccountById() throws Exception {
        when(accountService.getOwnedAccount(accountId, user)).thenReturn(account);
        when(accountService.getOwnedAccount(wrongAccountId, user))
                .thenThrow(new ResponseStatusException(HttpStatus.NOT_FOUND));

        mockMvc.perform(get("/accounts/" + accountId))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.userId").value(user.toString()));
        mockMvc.perform(get("/accounts/" + wrongAccountId))
                .andExpect(status().isNotFound());
    }

    @Test
    void testAddAccount() throws Exception {
        when(accountService.addAccount(any(Investor.class), eq(user))).thenReturn(account);

        mockMvc.perform(post("/accounts")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("{\"accountName\":\"main\",\"role\":\"INVESTOR\"}"))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.accountName").value("main"));
    }

    @Test
    void testDeposit() throws Exception {
        account.setBalance(Currency.USD, new java.math.BigDecimal("125.50"));
        when(accountService.deposit(accountId, user, new java.math.BigDecimal("25.50"), Currency.USD)).thenReturn(account);

        mockMvc.perform(post("/accounts/" + accountId + "/deposits")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("{\"amount\":25.50,\"currency\":\"USD\"}"))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.balances.USD").value(125.50));
    }

    @Test
    void testDepositRejectsInvalidAmounts() throws Exception {
        for (String body : new String[] {"{}", "{\"amount\":0}", "{\"amount\":-5}", "{\"amount\":1.005}"}) {
            mockMvc.perform(post("/accounts/" + accountId + "/deposits")
                            .contentType(MediaType.APPLICATION_JSON)
                            .content(body))
                    .andExpect(status().isBadRequest());
        }
    }

    @Test
    void testAddAnalystAccount() throws Exception {
        com.neueda.leap.entity.Analyst analyst = new com.neueda.leap.entity.Analyst();
        ReflectionTestUtils.setField(analyst, "accountId", accountId);
        analyst.setAccountName("research");
        analyst.setUser(new User(user, "username", "pw", "email"));
        when(accountService.addAccount(any(com.neueda.leap.entity.Analyst.class), eq(user))).thenReturn(analyst);

        mockMvc.perform(post("/accounts")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("{\"accountName\":\"research\",\"role\":\"ANALYST\"}"))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.role").value("ANALYST"));
    }

    @Test
    void testAddTradingHeadAccount() throws Exception {
        TradingHead head = new TradingHead();
        ReflectionTestUtils.setField(head, "accountId", accountId);
        head.setAccountName("trading");
        head.setUser(new User(user, "username", "pw", "email"));
        when(accountService.addAccount(any(TradingHead.class), eq(user))).thenReturn(head);

        mockMvc.perform(post("/accounts")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("{\"accountName\":\"trading\",\"role\":\"TRADING_HEAD\"}"))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.role").value("TRADING_HEAD"));
    }

    @Test
    void testAddAccountInvalidBody() throws Exception {
        mockMvc.perform(post("/accounts").contentType(MediaType.APPLICATION_JSON).content("{}"))
                .andExpect(status().isBadRequest());
    }

    @Test
    void testUnauthorized() throws Exception {
        when(currentUserProvider.getCurrentUserId())
                .thenThrow(new ResponseStatusException(HttpStatus.UNAUTHORIZED));

        mockMvc.perform(get("/accounts")).andExpect(status().isUnauthorized());
    }

    @Test
    void testInvestorResponseIncludesBuyingPowerFromTheOrderService() throws Exception {
        when(accountService.getOwnedAccount(accountId, user)).thenReturn(account);
        when(orderService.getBuyingPowers(account)).thenReturn(java.util.Map.of(Currency.USD, new java.math.BigDecimal("250.00")));

        mockMvc.perform(get("/accounts/" + accountId))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.buyingPowers.USD").value(250.00));
    }

    @Test
    void testNonInvestorResponseDoesNotCalculateBuyingPower() throws Exception {
        com.neueda.leap.entity.Analyst analyst = new com.neueda.leap.entity.Analyst();
        ReflectionTestUtils.setField(analyst, "accountId", accountId);
        analyst.setAccountName("research");
        analyst.setUser(new User(user, "username", "pw", "email"));
        when(accountService.getOwnedAccount(accountId, user)).thenReturn(analyst);

        mockMvc.perform(get("/accounts/" + accountId))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.role").value("ANALYST"));
        verify(orderService, never()).getBuyingPowers(any());
    }
}
