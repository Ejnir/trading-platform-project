package com.neueda.leap.rest;

import com.neueda.leap.entity.Instrument;
import com.neueda.leap.entity.Investor;
import com.neueda.leap.entity.Order;
import com.neueda.leap.entity.OrderEvent;
import com.neueda.leap.enums.OrderStatus;
import com.neueda.leap.enums.Side;
import com.neueda.leap.service.AccountService;
import com.neueda.leap.service.CurrentUserProvider;
import com.neueda.leap.service.OrderService;
import com.neueda.leap.service.OrderStatusHistoryService;
import com.neueda.leap.DTOs.StatusChange;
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

    private final UUID USER = new UUID(6, 7);
    private final UUID ACCOUNT = new UUID(7, 6);
    private final UUID OTHER_ACCOUNT = new UUID(67, 7);
    private final UUID INSTRUMENT = new UUID(6767, 6767);
    private final UUID ORDER = new UUID(1, 2);
    private final UUID WRONG_ORDER = new UUID(2, 1);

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
        ReflectionTestUtils.setField(account, "accountId", ACCOUNT);

        Instrument instrument = new Instrument();
        instrument.setInstrumentId(INSTRUMENT);
        instrument.setSymbol("AAPL");

        order = new Order();
        order.setOrderId(ORDER);
        order.setAccount(account);
        order.setInstrument(instrument);
        order.setSide(Side.BUY);
        order.setQuantity(5);
        order.setTradeDate(Instant.parse("2026-01-01T00:00:00Z"));

        when(currentUserProvider.getCurrentUserId()).thenReturn(USER);
        when(accountService.getOwnedAccount(ACCOUNT, USER)).thenReturn(account);
    }

    @Test
    void testGetOrdersByAccountId() throws Exception {
        when(orderService.findByAccountAccountId(ACCOUNT)).thenReturn(Stream.of(order));
        when(orderService.getUnitPrice(order.getInstrument())).thenReturn(new BigDecimal("10"));
        when(historyService.historyByOrder(any())).thenReturn(java.util.Map.of(ORDER,
                java.util.List.of(new StatusChange(OrderStatus.SUBMITTED, Instant.parse("2026-01-01T00:00:00Z")))));

        mockMvc.perform(get("/accounts/" + ACCOUNT + "/orders"))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$[0].statusHistory[0].status").value("SUBMITTED"))
                .andExpect(jsonPath("$[0].statusHistory[0].changedAt").exists())
                .andExpect(jsonPath("$[0].instrumentSymbol").value("AAPL"))
                .andExpect(jsonPath("$[0].price").value(10))
                .andExpect(jsonPath("$[0].status").value("SUBMITTED"));
    }

    @Test
    void testGetOrdersForUnownedAccount() throws Exception {
        when(accountService.getOwnedAccount(OTHER_ACCOUNT, USER, Investor.class))
                .thenThrow(new ResponseStatusException(HttpStatus.NOT_FOUND));

        mockMvc.perform(get("/accounts/" + OTHER_ACCOUNT + "/orders"))
                .andExpect(status().isNotFound());
    }

    @Test
    void testGetOrdersForNonInvestorAccount() throws Exception {
        when(accountService.getOwnedAccount(ACCOUNT, USER, Investor.class))
                .thenThrow(new ResponseStatusException(HttpStatus.FORBIDDEN));

        mockMvc.perform(get("/accounts/" + ACCOUNT + "/orders"))
                .andExpect(status().isForbidden());
    }

    @Test
    void testGetOrderById() throws Exception {
        when(orderService.getOrderById(ORDER)).thenReturn(order);
        when(orderService.getOrderById(WRONG_ORDER)).thenThrow(new ResponseStatusException(HttpStatus.NOT_FOUND));

        mockMvc.perform(get("/accounts/" + ACCOUNT + "/orders/" + ORDER))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.orderId").value(ORDER.toString()));
        mockMvc.perform(get("/accounts/" + ACCOUNT + "/orders/" + WRONG_ORDER))
                .andExpect(status().isNotFound());
    }

    @Test
    void testGetOrderBelongingToAnotherAccount() throws Exception {
        Investor other = new Investor();
        ReflectionTestUtils.setField(other, "accountId", OTHER_ACCOUNT);
        order.setAccount(other);
        when(orderService.getOrderById(ORDER)).thenReturn(order);

        mockMvc.perform(get("/accounts/" + ACCOUNT + "/orders/" + ORDER))
                .andExpect(status().isNotFound());
    }

    @Test
    void testPlaceOrder() throws Exception {
        when(orderService.placeOrder(eq(ACCOUNT), eq(INSTRUMENT), any(Order.class))).thenReturn(order);

        mockMvc.perform(post("/accounts/" + ACCOUNT + "/orders")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("{\"instrumentId\":\"" + INSTRUMENT + "\",\"side\":\"BUY\",\"quantity\":5}"))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.quantity").value(5))
                .andExpect(jsonPath("$.side").value("BUY"));
    }

    @Test
    void testPlaceOrderInvalidBody() throws Exception {
        mockMvc.perform(post("/accounts/" + ACCOUNT + "/orders")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("{\"instrumentId\":\"" + INSTRUMENT + "\",\"side\":\"BUY\",\"quantity\":0}"))
                .andExpect(status().isBadRequest());
    }

    @Test
    void testCancelOrder() throws Exception {
        OrderEvent event = new OrderEvent(order.getTradeDate(), OrderStatus.USER_CANCELLED, Side.BUY, 5,
                order.getInstrument(), account);
        when(orderService.getOrderById(ORDER)).thenReturn(order);
        when(orderService.userCancelOrder(ORDER)).thenReturn(event);

        mockMvc.perform(delete("/accounts/" + ACCOUNT + "/orders/" + ORDER))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.status").value("USER_CANCELLED"));
    }

    @Test
    void testCancelOrderAlreadyExecuted() throws Exception {
        when(orderService.getOrderById(ORDER)).thenReturn(order);
        when(orderService.userCancelOrder(ORDER)).thenThrow(new ResponseStatusException(HttpStatus.CONFLICT));

        mockMvc.perform(delete("/accounts/" + ACCOUNT + "/orders/" + ORDER))
                .andExpect(status().isConflict());
    }
}
