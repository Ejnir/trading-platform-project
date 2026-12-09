package com.neueda.leap.rest;

import com.neueda.leap.entity.Instrument;
import com.neueda.leap.entity.Investor;
import com.neueda.leap.entity.Order;
import com.neueda.leap.entity.OrderEvent;
import com.neueda.leap.entity.TradingHead;
import com.neueda.leap.enums.OrderStatus;
import com.neueda.leap.enums.Side;
import com.neueda.leap.service.AccountService;
import com.neueda.leap.service.CurrentUserProvider;
import com.neueda.leap.service.OrderService;
import com.neueda.leap.service.OrderStatusHistoryService;
import com.neueda.leap.dtos.StatusChange;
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

import java.math.BigDecimal;
import java.time.Instant;
import java.util.UUID;
import java.util.stream.Stream;

import static org.mockito.ArgumentMatchers.any;
import static org.mockito.ArgumentMatchers.eq;
import static org.mockito.Mockito.when;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.delete;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

@WebMvcTest(OrderController.class)
class OrderControllerTest {

    private final UUID user = new UUID(6, 7);
    private final UUID accountId = new UUID(7, 6);
    private final UUID otherAccountId = new UUID(67, 7);
    private final UUID instrumentId = new UUID(6767, 6767);
    private final UUID orderId = new UUID(1, 2);
    private final UUID wrongOrderId = new UUID(2, 1);

    @Autowired
    private MockMvc mockMvc;
    @MockitoBean
    private OrderService orderService;
    @MockitoBean
    private AccountService accountService;
    @MockitoBean
    private CurrentUserProvider currentUserProvider;
    @MockitoBean
    private OrderStatusHistoryService historyService;

    private Investor account;
    private Order order;

    @BeforeEach
    void setUp() {
        account = new Investor();
        ReflectionTestUtils.setField(account, "accountId", accountId);
        account.setAccountName("main");

        Instrument instrument = new Instrument();
        instrument.setInstrumentId(instrumentId);
        instrument.setSymbol("AAPL");

        order = new Order();
        order.setOrderId(orderId);
        order.setAccount(account);
        order.setInstrument(instrument);
        order.setSide(Side.BUY);
        order.setQuantity(5);
        order.setTradeDate(Instant.parse("2026-01-01T00:00:00Z"));

        when(currentUserProvider.getCurrentUserId()).thenReturn(user);
        when(accountService.getOwnedAccount(accountId, user)).thenReturn(account);
        when(accountService.getOwnedAccount(accountId, user, Investor.class)).thenReturn(account);
    }

    @Test
    void testGetOrdersByAccountId() throws Exception {
        when(orderService.findByAccountAccountId(accountId)).thenReturn(Stream.of(order));
        when(orderService.getUnitPrice(order.getInstrument())).thenReturn(new BigDecimal("10"));
        when(historyService.historyByOrder(any())).thenReturn(java.util.Map.of(orderId,
                java.util.List.of(new StatusChange(OrderStatus.SUBMITTED, Instant.parse("2026-01-01T00:00:00Z")))));

        mockMvc.perform(get("/accounts/" + accountId + "/orders"))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$[0].statusHistory[0].status").value("SUBMITTED"))
                .andExpect(jsonPath("$[0].statusHistory[0].changedAt").exists())
                .andExpect(jsonPath("$[0].instrumentSymbol").value("AAPL"))
                .andExpect(jsonPath("$[0].accountName").value("main"))
                .andExpect(jsonPath("$[0].price").value(10))
                .andExpect(jsonPath("$[0].status").value("SUBMITTED"));
    }

    @Test
    void testGetOrdersForUnownedAccount() throws Exception {
        when(accountService.getOwnedAccount(otherAccountId, user))
                .thenThrow(new ResponseStatusException(HttpStatus.NOT_FOUND));

        mockMvc.perform(get("/accounts/" + otherAccountId + "/orders"))
                .andExpect(status().isNotFound());
    }

    @Test
    void testGetOrdersForNonInvestorAccount() throws Exception {
        com.neueda.leap.entity.Analyst analyst = new com.neueda.leap.entity.Analyst();
        when(accountService.getOwnedAccount(accountId, user)).thenReturn(analyst);

        mockMvc.perform(get("/accounts/" + accountId + "/orders"))
                .andExpect(status().isForbidden());
    }

    @Test
    void testTradingHeadGetsAllPendingOrdersReadOnly() throws Exception {
        TradingHead head = new TradingHead();
        ReflectionTestUtils.setField(head, "accountId", accountId);
        when(accountService.getOwnedAccount(accountId, user)).thenReturn(head);
        when(orderService.findAllOrdersNewestFirst()).thenReturn(Stream.of(order));
        when(orderService.getUnitPrice(order.getInstrument())).thenReturn(new BigDecimal("10"));
        when(historyService.historyByOrder(any())).thenReturn(java.util.Map.of());

        mockMvc.perform(get("/accounts/" + accountId + "/orders"))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$[0].accountName").value("main"))
                .andExpect(jsonPath("$[0].status").value("SUBMITTED"));
    }

    @Test
    void testGetOrderById() throws Exception {
        when(orderService.getOrderById(orderId)).thenReturn(order);
        when(orderService.getOrderById(wrongOrderId)).thenThrow(new ResponseStatusException(HttpStatus.NOT_FOUND));

        mockMvc.perform(get("/accounts/" + accountId + "/orders/" + orderId))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.orderId").value(orderId.toString()));
        mockMvc.perform(get("/accounts/" + accountId + "/orders/" + wrongOrderId))
                .andExpect(status().isNotFound());
    }

    @Test
    void testGetOrderBelongingToAnotherAccount() throws Exception {
        Investor other = new Investor();
        ReflectionTestUtils.setField(other, "accountId", otherAccountId);
        order.setAccount(other);
        when(orderService.getOrderById(orderId)).thenReturn(order);

        mockMvc.perform(get("/accounts/" + accountId + "/orders/" + orderId))
                .andExpect(status().isNotFound());
    }

    @Test
    void testPlaceOrder() throws Exception {
        when(orderService.placeOrder(eq(accountId), eq(instrumentId), any(Order.class))).thenReturn(order);

        mockMvc.perform(post("/accounts/" + accountId + "/orders")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("{\"instrumentId\":\"" + instrumentId + "\",\"side\":\"BUY\",\"quantity\":5}"))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.quantity").value(5))
                .andExpect(jsonPath("$.side").value("BUY"));
    }

    @Test
    void testPlaceOrderInvalidBody() throws Exception {
        mockMvc.perform(post("/accounts/" + accountId + "/orders")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("{\"instrumentId\":\"" + instrumentId + "\",\"side\":\"BUY\",\"quantity\":0}"))
                .andExpect(status().isBadRequest());
    }

    @Test
    void testCancelOrder() throws Exception {
        OrderEvent event = new OrderEvent(order.getTradeDate(), OrderStatus.USER_CANCELLED, Side.BUY, 5,
                BigDecimal.ZERO, order.getInstrument(), account);
        when(orderService.getOrderById(orderId)).thenReturn(order);
        when(orderService.userCancelOrder(orderId)).thenReturn(event);

        mockMvc.perform(delete("/accounts/" + accountId + "/orders/" + orderId))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.status").value("USER_CANCELLED"));
    }

    @Test
    void testCancelOrderAlreadyExecuted() throws Exception {
        when(orderService.getOrderById(orderId)).thenReturn(order);
        when(orderService.userCancelOrder(orderId)).thenThrow(new ResponseStatusException(HttpStatus.CONFLICT));

        mockMvc.perform(delete("/accounts/" + accountId + "/orders/" + orderId))
                .andExpect(status().isConflict());
    }

    @Test
    void testTradingHeadCannotPlaceOrCancelOrders() throws Exception {
        when(accountService.getOwnedAccount(accountId, user, Investor.class))
                .thenThrow(new ResponseStatusException(HttpStatus.FORBIDDEN));

        mockMvc.perform(post("/accounts/" + accountId + "/orders")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("{\"instrumentId\":\"" + instrumentId + "\",\"side\":\"BUY\",\"quantity\":5}"))
                .andExpect(status().isForbidden());

        mockMvc.perform(delete("/accounts/" + accountId + "/orders/" + orderId))
                .andExpect(status().isForbidden());
    }
}
