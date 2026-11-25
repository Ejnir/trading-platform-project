package com.neueda.leap.service;

import com.neueda.leap.DTOs.data.Quote;
import com.neueda.leap.entity.Analyst;
import com.neueda.leap.entity.Instrument;
import com.neueda.leap.entity.Investor;
import com.neueda.leap.entity.Order;
import com.neueda.leap.entity.OrderEvent;
import com.neueda.leap.enums.OrderStatus;
import com.neueda.leap.enums.Side;
import com.neueda.leap.repo.AccountRepo;
import com.neueda.leap.repo.InstrumentRepo;
import com.neueda.leap.repo.OrderEventRepo;
import com.neueda.leap.repo.OrderRepo;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;
import org.springframework.test.util.ReflectionTestUtils;
import org.springframework.web.server.ResponseStatusException;

import java.math.BigDecimal;
import java.time.Instant;
import java.util.List;
import java.util.Optional;
import java.util.UUID;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertNull;
import static org.junit.jupiter.api.Assertions.assertSame;
import static org.junit.jupiter.api.Assertions.assertThrows;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.Mockito.never;
import static org.mockito.Mockito.verify;
import static org.mockito.Mockito.when;

@ExtendWith(MockitoExtension.class)
public class OrderServiceTest {

    private final UUID ACCOUNT = new UUID(7, 6);
    private final UUID ANALYST = new UUID(6, 7);
    private final UUID WRONG_ACCOUNT = new UUID(67, 7);
    private final UUID INSTRUMENT = new UUID(6767, 6767);
    private final UUID WRONG_INSTRUMENT = new UUID(76, 76);
    private final UUID ORDER = new UUID(1, 2);
    private final UUID WRONG_ORDER = new UUID(2, 1);

    @Mock
    private OrderRepo orderRepo;
    @Mock
    private InstrumentRepo instrumentRepo;
    @Mock
    private AccountRepo accountRepo;
    @Mock
    private OrderEventRepo orderEventRepo;
    @Mock
    private HoldingService holdingService;
    @Mock
    private PriceService priceService;

    private Investor account;
    private Instrument instrument;
    private Order order;
    private Quote quote;
    private OrderService orderService;

    @BeforeEach
    void setUp() {
        account = new Investor();
        ReflectionTestUtils.setField(account, "accountId", ACCOUNT);
        account.setCashBalance(new BigDecimal("1000"));

        instrument = new Instrument();
        instrument.setInstrumentId(INSTRUMENT);
        instrument.setSymbol("AAPL");

        order = new Order();
        order.setOrderId(ORDER);
        order.setAccount(account);
        order.setInstrument(instrument);
        order.setSide(Side.BUY);
        order.setQuantity(5);
        order.setTradeDate(Instant.parse("2026-01-01T00:00:00Z"));

        quote = new Quote();
        quote.setPrice(new BigDecimal("10"));

        orderService = new OrderService(orderRepo, instrumentRepo, accountRepo, orderEventRepo,
                holdingService, priceService);
    }

    @Test
    void testFindByAccountAccountId() {
        when(accountRepo.findById(ACCOUNT)).thenReturn(Optional.of(account));
        when(accountRepo.findById(ANALYST)).thenReturn(Optional.of(new Analyst()));
        when(orderRepo.findByAccountAccountId(ACCOUNT)).thenReturn(List.of(order));

        assertEquals(List.of(order), orderService.findByAccountAccountId(ACCOUNT).toList());
        assertThrows(ResponseStatusException.class, () -> orderService.findByAccountAccountId(ANALYST));
        assertThrows(ResponseStatusException.class, () -> orderService.findByAccountAccountId(WRONG_ACCOUNT));
    }

    @Test
    void testGetOrderById() {
        when(orderRepo.findById(ORDER)).thenReturn(Optional.of(order));

        assertSame(order, orderService.getOrderById(ORDER));
        assertThrows(ResponseStatusException.class, () -> orderService.getOrderById(WRONG_ORDER));
    }

    @Test
    void testExecuteOrder() {
        when(accountRepo.findById(ACCOUNT)).thenReturn(Optional.of(account));
        when(accountRepo.getReferenceById(ACCOUNT)).thenReturn(account);
        when(priceService.getInstrumentQuote(instrument)).thenReturn(quote);
        when(orderEventRepo.save(any(OrderEvent.class))).thenAnswer(i -> i.getArgument(0));

        OrderEvent event = orderService.executeOrder(order);

        assertEquals(OrderStatus.FILLED, event.getStatus());
        assertEquals(new BigDecimal("10"), event.getAmount());
        assertEquals(new BigDecimal("950"), account.getCashBalance());
        verify(holdingService).addHolding(any(UUID.class), any());
        verify(accountRepo).save(account);
        verify(orderRepo).delete(order);
    }

    @Test
    void testExecuteOrderNotEnoughMoney() {
        account.setCashBalance(new BigDecimal("49"));
        when(accountRepo.findById(ACCOUNT)).thenReturn(Optional.of(account));
        when(priceService.getInstrumentQuote(instrument)).thenReturn(quote);

        assertThrows(ResponseStatusException.class, () -> orderService.executeOrder(order));
        assertEquals(new BigDecimal("49"), account.getCashBalance());
        verify(orderRepo, never()).delete(any(Order.class));
        verify(orderEventRepo, never()).save(any(OrderEvent.class));
    }

    @Test
    void testExecuteOrderPriceUnavailable() {
        when(accountRepo.findById(ACCOUNT)).thenReturn(Optional.of(account));
        when(priceService.getInstrumentQuote(instrument)).thenReturn(null);

        assertThrows(IllegalStateException.class, () -> orderService.executeOrder(order));
    }

    @Test
    void testPlaceOrder() {
        when(accountRepo.findById(ACCOUNT)).thenReturn(Optional.of(account));
        when(accountRepo.getReferenceById(ACCOUNT)).thenReturn(account);
        when(instrumentRepo.findById(INSTRUMENT)).thenReturn(Optional.of(instrument));
        when(priceService.getInstrumentQuote(instrument)).thenReturn(quote);
        when(orderRepo.save(order)).thenReturn(order);
        when(orderEventRepo.save(any(OrderEvent.class))).thenAnswer(i -> i.getArgument(0));
        Order newOrder = order;

        assertSame(order, orderService.placeOrder(ACCOUNT, INSTRUMENT, newOrder));
        assertSame(account, newOrder.getAccount());
        assertSame(instrument, newOrder.getInstrument());
        assertEquals(new BigDecimal("950"), account.getCashBalance());
    }

    @Test
    void testPlaceOrderUnknownInstrument() {
        when(accountRepo.findById(ACCOUNT)).thenReturn(Optional.of(account));

        assertThrows(ResponseStatusException.class,
                () -> orderService.placeOrder(ACCOUNT, WRONG_INSTRUMENT, order));
        verify(orderRepo, never()).save(any(Order.class));
    }

    @Test
    void testGetUnitPrice() {
        when(priceService.getInstrumentQuote(instrument)).thenReturn(quote);

        assertEquals(new BigDecimal("10"), orderService.getUnitPrice(instrument));
    }

    @Test
    void testGetUnitPriceUnavailable() {
        when(priceService.getInstrumentQuote(instrument)).thenReturn(new Quote());

        assertNull(orderService.getUnitPrice(instrument));
    }

    @Test
    void testGetUnitPriceWhenFeedFails() {
        when(priceService.getInstrumentQuote(instrument)).thenThrow(new IllegalStateException("down"));

        assertNull(orderService.getUnitPrice(instrument));
    }

    @Test
    void testUserCancelOrder() {
        when(orderRepo.findById(ORDER)).thenReturn(Optional.of(order));
        when(orderEventRepo.save(any(OrderEvent.class))).thenAnswer(i -> i.getArgument(0));

        OrderEvent event = orderService.userCancelOrder(ORDER);

        assertEquals(OrderStatus.USER_CANCELLED, event.getStatus());
        verify(orderRepo).delete(order);
        assertThrows(ResponseStatusException.class, () -> orderService.userCancelOrder(WRONG_ORDER));
    }

    @Test
    void testSystemCancelOrder() {
        when(orderRepo.findById(ORDER)).thenReturn(Optional.of(order));
        when(orderEventRepo.save(any(OrderEvent.class))).thenAnswer(i -> i.getArgument(0));

        OrderEvent event = orderService.systemCancelOrder(ORDER);

        assertEquals(OrderStatus.SYSTEM_CANCELLED, event.getStatus());
        verify(orderRepo).delete(order);
        assertThrows(ResponseStatusException.class, () -> orderService.systemCancelOrder(WRONG_ORDER));
    }
}
