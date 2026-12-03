package com.neueda.leap.rest;

import com.neueda.leap.entity.Investor;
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
import static org.mockito.Mockito.when;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

@WebMvcTest(AccountController.class)
class AccountControllerTest {

    private final UUID USER = new UUID(6, 7);
    private final UUID ACCOUNT = new UUID(7, 6);
    private final UUID WRONG_ACCOUNT = new UUID(67, 7);

    @Autowired
    private MockMvc mockMvc;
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
        ReflectionTestUtils.setField(account, "accountId", ACCOUNT);
        account.setAccountName("main");
        account.setUser(new User(USER, "username", "pw", "email"));
        when(currentUserProvider.getCurrentUserId()).thenReturn(USER);
    }

    @Test
    void testGetAllAccounts() throws Exception {
        when(accountService.getAccountsForUser(USER)).thenReturn(Stream.of(account));

        mockMvc.perform(get("/accounts"))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$[0].accountId").value(ACCOUNT.toString()))
                .andExpect(jsonPath("$[0].accountName").value("main"))
                .andExpect(jsonPath("$[0].role").value("INVESTOR"));
    }

    @Test
    void testGetAccountById() throws Exception {
        when(accountService.getOwnedAccount(ACCOUNT, USER)).thenReturn(account);
        when(accountService.getOwnedAccount(WRONG_ACCOUNT, USER))
                .thenThrow(new ResponseStatusException(HttpStatus.NOT_FOUND));

        mockMvc.perform(get("/accounts/" + ACCOUNT))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.userId").value(USER.toString()));
        mockMvc.perform(get("/accounts/" + WRONG_ACCOUNT))
                .andExpect(status().isNotFound());
    }

    @Test
    void testAddAccount() throws Exception {
        when(accountService.addAccount(any(Investor.class), eq(USER))).thenReturn(account);

        mockMvc.perform(post("/accounts")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("{\"accountName\":\"main\",\"role\":\"INVESTOR\"}"))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.accountName").value("main"));
    }

    @Test
    void testDeposit() throws Exception {
        account.setCashBalance(new java.math.BigDecimal("125.50"));
        when(accountService.deposit(ACCOUNT, USER, new java.math.BigDecimal("25.50"))).thenReturn(account);

        mockMvc.perform(post("/accounts/" + ACCOUNT + "/deposits")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("{\"amount\":25.50}"))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.cashBalance").value(125.50));
    }

    @Test
    void testDepositRejectsInvalidAmounts() throws Exception {
        for (String body : new String[] {"{}", "{\"amount\":0}", "{\"amount\":-5}", "{\"amount\":1.005}"}) {
            mockMvc.perform(post("/accounts/" + ACCOUNT + "/deposits")
                            .contentType(MediaType.APPLICATION_JSON)
                            .content(body))
                    .andExpect(status().isBadRequest());
        }
    }

    @Test
    void testAddAnalystAccountIsForbidden() throws Exception {
        mockMvc.perform(post("/accounts")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("{\"accountName\":\"research\",\"role\":\"ANALYST\"}"))
                .andExpect(status().isForbidden());

            mockMvc.perform(post("/accounts")
                    .contentType(MediaType.APPLICATION_JSON)
                    .content("{\"accountName\":\"trading\",\"role\":\"TRADING_HEAD\"}"))
                .andExpect(status().isForbidden());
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
}
