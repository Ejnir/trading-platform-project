package com.neueda.leap.rest;

import com.neueda.leap.entity.Account;
import com.neueda.leap.entity.Investor;
import com.neueda.leap.entity.OrderEvent;
import com.neueda.leap.entity.TradingHead;
import com.neueda.leap.service.AccountService;
import com.neueda.leap.service.CurrentUserProvider;
import com.neueda.leap.service.OrderEventService;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.webmvc.test.autoconfigure.WebMvcTest;
import org.springframework.http.HttpStatus;
import org.springframework.test.context.bean.override.mockito.MockitoBean;
import org.springframework.test.util.ReflectionTestUtils;
import org.springframework.test.web.servlet.MockMvc;
import org.springframework.web.server.ResponseStatusException;

import java.util.List;
import java.util.UUID;
import java.util.stream.Stream;

import static org.mockito.Mockito.never;
import static org.mockito.Mockito.verify;
import static org.mockito.Mockito.when;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

@WebMvcTest(OrderEventController.class)
class OrderEventControllerTest {

    private final UUID user = new UUID(6, 7);
    private final UUID accountId = new UUID(7, 6);
    private final UUID wrongAccountId = new UUID(67, 7);

    @Autowired
    private MockMvc mockMvc;
    @MockitoBean
    private OrderEventService orderEventService;
    @MockitoBean
    private AccountService accountService;
    @MockitoBean
    private CurrentUserProvider currentUserProvider;

    private Account account;

    @BeforeEach
    void setUp() {
        account = new Investor();
        ReflectionTestUtils.setField(account, "accountId", accountId);
        when(currentUserProvider.getCurrentUserId()).thenReturn(user);
    }

    @Test
    void testGetOrderEventsForAllUserAccounts() throws Exception {
        when(accountService.getAccountsForUser(user)).thenReturn(Stream.of(account));
        when(orderEventService.getOrderEventsByAccountId(accountId))
                .thenReturn(List.of(new OrderEvent(), new OrderEvent()));

        mockMvc.perform(get("/order-events"))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.length()").value(2));
    }

    @Test
    void testGetOrderEventsForOneAccount() throws Exception {
        when(accountService.getOwnedAccount(accountId, user)).thenReturn(account);
        when(orderEventService.getOrderEventsByAccountId(accountId)).thenReturn(List.of(new OrderEvent()));

        mockMvc.perform(get("/order-events").param("accountId", accountId.toString()))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.length()").value(1));
    }

    @Test
    void testTradingHeadAccountSeesEveryonesOrderEvents() throws Exception {
        Account head = new TradingHead();
        ReflectionTestUtils.setField(head, "accountId", accountId);
        when(accountService.getOwnedAccount(accountId, user)).thenReturn(head);
        when(orderEventService.getAllOrderEventsNewestFirst())
                .thenReturn(List.of(new OrderEvent(), new OrderEvent(), new OrderEvent()));

        mockMvc.perform(get("/order-events").param("accountId", accountId.toString()))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.length()").value(3));
        verify(orderEventService, never()).getOrderEventsByAccountId(accountId);
    }

    @Test
    void testInvestorAccountOnlySeesItsOwnOrderEvents() throws Exception {
        when(accountService.getOwnedAccount(accountId, user)).thenReturn(account);
        when(orderEventService.getOrderEventsByAccountId(accountId)).thenReturn(List.of(new OrderEvent()));

        mockMvc.perform(get("/order-events").param("accountId", accountId.toString()))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.length()").value(1));
        verify(orderEventService, never()).getAllOrderEventsNewestFirst();
    }

    @Test
    void testGetOrderEventsForUnownedAccount() throws Exception {
        when(accountService.getOwnedAccount(wrongAccountId, user))
                .thenThrow(new ResponseStatusException(HttpStatus.NOT_FOUND));

        mockMvc.perform(get("/order-events").param("accountId", wrongAccountId.toString()))
                .andExpect(status().isNotFound());
    }
}
