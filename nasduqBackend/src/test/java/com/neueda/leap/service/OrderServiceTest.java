package com.neueda.leap.service;

import com.neueda.leap.DTOs.data.Quote;
import com.neueda.leap.entity.Analyst;
import com.neueda.leap.entity.CashMovement;
import com.neueda.leap.entity.Account;
import com.neueda.leap.entity.Holding;
import com.neueda.leap.entity.Instrument;
import com.neueda.leap.entity.Investor;
import com.neueda.leap.entity.Order;
import com.neueda.leap.entity.OrderEvent;
import com.neueda.leap.enums.OrderStatus;
import com.neueda.leap.enums.Side;
import com.neueda.leap.repo.AccountRepo;
import com.neueda.leap.repo.CashMovementRepo;
import com.neueda.leap.repo.InstrumentRepo;
import com.neueda.leap.repo.OrderEventRepo;
import com.neueda.leap.repo.OrderRepo;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.ArgumentCaptor;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;
import org.springframework.http.HttpStatus;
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
import static org.mockito.ArgumentMatchers.anyInt;
import static org.mockito.ArgumentMatchers.eq;
import static org.mockito.Mockito.doThrow;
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
    @Mock
    private OrderRejectionRecorder rejectionRecorder;
    @Mock
    private CashMovementRepo cashMovementRepo;
    @Mock
    private OrderStatusHistoryService historyService;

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

        orderService = new OrderService(orderRepo, instrumentRepo, accountRepo, orderEventRepo, cashMovementRepo,
            holdingService, priceService, rejectionRecorder, historyService);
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
        when(accountRepo.findByIdForUpdate(ACCOUNT)).thenReturn(Optional.of(account));
        when(priceService.getInstrumentQuote(instrument)).thenReturn(quote);
        when(orderEventRepo.save(any(OrderEvent.class))).thenAnswer(i -> i.getArgument(0));

        OrderEvent event = orderService.executeOrder(order);

        assertEquals(OrderStatus.FILLED, event.getStatus());
        assertEquals(new BigDecimal("50"), event.getAmount());
        assertEquals(new BigDecimal("950"), account.getCashBalance());
        verify(holdingService).addHolding(any(UUID.class), any());
        verify(accountRepo).save(account);
        verify(orderRepo).delete(order);
        org.mockito.ArgumentCaptor<CashMovement> movement = org.mockito.ArgumentCaptor.forClass(CashMovement.class);
        verify(cashMovementRepo).save(movement.capture());
        assertEquals("BUY", movement.getValue().getMovementType());
        assertEquals(new BigDecimal("-50"), movement.getValue().getAmount());
        assertSame(event, movement.getValue().getOrderEvent());
        assertEquals(event.getSettlementDate(), movement.getValue().getOccurredAt());
    }

    @Test
    void testExecuteOrderNotEnoughMoney() {
        account.setCashBalance(new BigDecimal("49"));
        when(accountRepo.findByIdForUpdate(ACCOUNT)).thenReturn(Optional.of(account));
        when(priceService.getInstrumentQuote(instrument)).thenReturn(quote);

        assertThrows(ResponseStatusException.class, () -> orderService.executeOrder(order));
        assertEquals(new BigDecimal("49"), account.getCashBalance());
        verify(orderRepo, never()).delete(any(Order.class));
        verify(orderEventRepo, never()).save(any(OrderEvent.class));
        verify(rejectionRecorder).recordInsufficientBuyingPower(order, new BigDecimal("50"));
    }

    @Test
    void testExecuteOrderPriceUnavailable() {
        when(accountRepo.findByIdForUpdate(ACCOUNT)).thenReturn(Optional.of(account));
        when(priceService.getInstrumentQuote(instrument)).thenReturn(null);

        assertThrows(IllegalStateException.class, () -> orderService.executeOrder(order));
    }

    @Test
    void testExecuteBuyOrderAddsHoldingAtMarketPrice() {
        when(accountRepo.findByIdForUpdate(ACCOUNT)).thenReturn(Optional.of(account));
        when(priceService.getInstrumentQuote(instrument)).thenReturn(quote);
        when(orderEventRepo.save(any(OrderEvent.class))).thenAnswer(i -> i.getArgument(0));

        orderService.executeOrder(order);

        ArgumentCaptor<Holding> captor = ArgumentCaptor.forClass(Holding.class);
        verify(holdingService).addHolding(eq(ACCOUNT), captor.capture());
        assertEquals(5, captor.getValue().getQuantity());
        assertEquals(new BigDecimal("10"), captor.getValue().getAverageCost());
        assertSame(instrument, captor.getValue().getInstrument());
        verify(holdingService, never()).reduceHolding(any(), any(), anyInt());
    }

    @Test
    void testExecuteSellOrder() {
        order.setSide(Side.SELL);
        when(accountRepo.findByIdForUpdate(ACCOUNT)).thenReturn(Optional.of(account));
        when(priceService.getInstrumentQuote(instrument)).thenReturn(quote);
        when(orderEventRepo.save(any(OrderEvent.class))).thenAnswer(i -> i.getArgument(0));

        OrderEvent event = orderService.executeOrder(order);

        assertEquals(OrderStatus.FILLED, event.getStatus());
        assertEquals(Side.SELL, event.getSide());
        assertEquals(new BigDecimal("50"), event.getAmount());
        assertEquals(new BigDecimal("1050"), account.getCashBalance());
        verify(holdingService).reduceHolding(ACCOUNT, INSTRUMENT, 5);
        verify(holdingService, never()).addHolding(any(), any());
        verify(accountRepo).save(account);
        verify(orderRepo).delete(order);
    }

    @Test
    void testExecuteSellOrderWithoutEnoughUnits() {
        order.setSide(Side.SELL);
        when(accountRepo.findByIdForUpdate(ACCOUNT)).thenReturn(Optional.of(account));
        when(priceService.getInstrumentQuote(instrument)).thenReturn(quote);
        doThrow(new ResponseStatusException(HttpStatus.BAD_REQUEST, "Not enough units to sell"))
                .when(holdingService).reduceHolding(ACCOUNT, INSTRUMENT, 5);

        assertThrows(ResponseStatusException.class, () -> orderService.executeOrder(order));
        assertEquals(new BigDecimal("1000"), account.getCashBalance());
        verify(accountRepo, never()).save(any(Account.class));
        verify(orderRepo, never()).delete(any(Order.class));
        verify(orderEventRepo, never()).save(any(OrderEvent.class));
    }

    @Test
    void testPlaceSellOrderIsSubmittedNotFilled() {
        order.setSide(Side.SELL);
        when(accountRepo.findByIdForUpdate(ACCOUNT)).thenReturn(Optional.of(account));
        when(instrumentRepo.findById(INSTRUMENT)).thenReturn(Optional.of(instrument));

        assertSame(order, orderService.placeOrder(ACCOUNT, INSTRUMENT, order));
        assertEquals(new BigDecimal("1000"), account.getCashBalance());
        verify(holdingService, never()).reduceHolding(any(), any(), anyInt());
    }

    @Test
    void testPlaceOrderWithoutSide() {
        order.setSide(null);
        when(accountRepo.findByIdForUpdate(ACCOUNT)).thenReturn(Optional.of(account));
        when(instrumentRepo.findById(INSTRUMENT)).thenReturn(Optional.of(instrument));

        assertThrows(ResponseStatusException.class, () -> orderService.placeOrder(ACCOUNT, INSTRUMENT, order));
        verify(orderRepo, never()).save(any(Order.class));
    }

    @Test
    void testPlaceOrderStaysSubmittedUntilValidated() {
        when(accountRepo.findByIdForUpdate(ACCOUNT)).thenReturn(Optional.of(account));
        when(instrumentRepo.findById(INSTRUMENT)).thenReturn(Optional.of(instrument));

        assertSame(order, orderService.placeOrder(ACCOUNT, INSTRUMENT, order));
        assertSame(account, order.getAccount());
        assertSame(instrument, order.getInstrument());
        assertEquals(OrderStatus.SUBMITTED, order.getStatus());
        assertEquals(new BigDecimal("1000"), account.getCashBalance());
        verify(orderRepo).save(order);
        verify(historyService).record(ORDER, OrderStatus.SUBMITTED);
        verify(orderEventRepo, never()).save(any(OrderEvent.class));
        verify(priceService, never()).getInstrumentQuote(any(Instrument.class));
    }

    @Test
    void testPlaceOrderUnknownInstrument() {
        when(accountRepo.findByIdForUpdate(ACCOUNT)).thenReturn(Optional.of(account));

        assertThrows(ResponseStatusException.class,
                () -> orderService.placeOrder(ACCOUNT, WRONG_INSTRUMENT, order));
        verify(orderRepo, never()).save(any(Order.class));
    }

    @Test
    void testBuyingPowerReservesPendingBuyOrders() {
        Order pending = new Order();
        pending.setAccount(account);
        pending.setInstrument(instrument);
        pending.setSide(Side.BUY);
        pending.setQuantity(30);
        when(orderRepo.findByAccountAccountIdAndSideAndStatusIn(eq(ACCOUNT), eq(Side.BUY), any()))
                .thenReturn(List.of(pending));
        when(priceService.getInstrumentQuote(instrument)).thenReturn(quote);

        assertEquals(new BigDecimal("700"), orderService.getBuyingPower(account));
    }

    @Test
    void testProcessOrderRejectsWhenPendingOrdersUseBuyingPower() {
        account.setCashBalance(new BigDecimal("100"));
        Order pending = new Order();
        pending.setOrderId(new UUID(3, 3));
        pending.setAccount(account);
        pending.setInstrument(instrument);
        pending.setSide(Side.BUY);
        pending.setQuantity(8);
        stubProcessable();
        when(orderRepo.findByAccountAccountIdAndSideAndStatusIn(eq(ACCOUNT), eq(Side.BUY), any()))
                .thenReturn(List.of(pending, order));
        when(orderEventRepo.save(any(OrderEvent.class))).thenAnswer(i -> i.getArgument(0));

        orderService.processOrder(ORDER);

        OrderEvent event = capturedEvent();
        assertEquals(OrderStatus.REJECTED, event.getStatus());
        assertEquals(ORDER, event.getOrderId());
        assertEquals(new BigDecimal("50"), event.getAmount());
        verify(historyService).record(ORDER, OrderStatus.REJECTED);
        verify(orderRepo).delete(order);
        assertEquals(new BigDecimal("100"), account.getCashBalance());
    }

    @Test
    void testProcessOrderFillsValidOrder() {
        stubProcessable();
        when(orderRepo.findByAccountAccountIdAndSideAndStatusIn(eq(ACCOUNT), eq(Side.BUY), any()))
                .thenReturn(List.of(order));
        when(orderEventRepo.save(any(OrderEvent.class))).thenAnswer(i -> i.getArgument(0));

        orderService.processOrder(ORDER);

        OrderEvent event = capturedEvent();
        assertEquals(OrderStatus.FILLED, event.getStatus());
        assertEquals(ORDER, event.getOrderId());
        assertEquals(new BigDecimal("950"), account.getCashBalance());
        verify(historyService).record(ORDER, OrderStatus.ACCEPTED);
        verify(historyService).record(ORDER, OrderStatus.FILLED);
        verify(orderRepo).delete(order);
    }

    @Test
    void testProcessSellOrderRejectedWithoutHoldings() {
        order.setSide(Side.SELL);
        stubProcessable();
        when(orderEventRepo.save(any(OrderEvent.class))).thenAnswer(i -> i.getArgument(0));

        orderService.processOrder(ORDER);

        assertEquals(OrderStatus.REJECTED, capturedEvent().getStatus());
        verify(holdingService, never()).reduceHolding(any(), any(), anyInt());
        verify(orderRepo).delete(order);
    }

    @Test
    void testProcessOrderIgnoresOrderCancelledMeanwhile() {
        when(orderRepo.findById(ORDER)).thenReturn(Optional.of(order));
        when(accountRepo.findByIdForUpdate(ACCOUNT)).thenReturn(Optional.of(account));
        when(orderRepo.existsById(ORDER)).thenReturn(false);

        orderService.processOrder(ORDER);

        verify(orderEventRepo, never()).save(any(OrderEvent.class));
        verify(accountRepo, never()).save(any(Account.class));
    }

    @Test
    void testProcessOrderLeavesOrderSubmittedWhenPriceUnavailable() {
        stubProcessable();
        when(priceService.getInstrumentQuote(instrument)).thenReturn(null);

        assertThrows(IllegalStateException.class, () -> orderService.processOrder(ORDER));
        verify(orderRepo, never()).delete(any(Order.class));
    }

    private void stubProcessable() {
        when(orderRepo.findById(ORDER)).thenReturn(Optional.of(order));
        when(accountRepo.findByIdForUpdate(ACCOUNT)).thenReturn(Optional.of(account));
        when(orderRepo.existsById(ORDER)).thenReturn(true);
        when(priceService.getInstrumentQuote(instrument)).thenReturn(quote);
    }

    private OrderEvent capturedEvent() {
        ArgumentCaptor<OrderEvent> captor = ArgumentCaptor.forClass(OrderEvent.class);
        verify(orderEventRepo).save(captor.capture());
        return captor.getValue();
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
        when(orderRepo.existsById(ORDER)).thenReturn(true);
        when(accountRepo.findByIdForUpdate(ACCOUNT)).thenReturn(Optional.of(account));
        when(orderEventRepo.save(any(OrderEvent.class))).thenAnswer(i -> i.getArgument(0));

        OrderEvent event = orderService.userCancelOrder(ORDER);

        assertEquals(OrderStatus.USER_CANCELLED, event.getStatus());
        assertEquals(ORDER, event.getOrderId());
        assertEquals(BigDecimal.ZERO, event.getAmount());
        verify(historyService).record(ORDER, OrderStatus.USER_CANCELLED);
        verify(orderRepo).delete(order);
        assertThrows(ResponseStatusException.class, () -> orderService.userCancelOrder(WRONG_ORDER));
    }

    @Test
    void testUserCancelOrderAlreadyExecuted() {
        when(orderRepo.findById(ORDER)).thenReturn(Optional.of(order));
        when(orderRepo.existsById(ORDER)).thenReturn(false);
        when(accountRepo.findByIdForUpdate(ACCOUNT)).thenReturn(Optional.of(account));

        ResponseStatusException e = assertThrows(ResponseStatusException.class,
                () -> orderService.userCancelOrder(ORDER));

        assertEquals(HttpStatus.CONFLICT, e.getStatusCode());
        verify(orderEventRepo, never()).save(any(OrderEvent.class));
        verify(orderRepo, never()).delete(any(Order.class));
    }

    @Test
    void testUserCancelOrderInFinalState() {
        order.setStatus(OrderStatus.FILLED);
        when(orderRepo.findById(ORDER)).thenReturn(Optional.of(order));
        when(orderRepo.existsById(ORDER)).thenReturn(true);
        when(accountRepo.findByIdForUpdate(ACCOUNT)).thenReturn(Optional.of(account));

        assertThrows(ResponseStatusException.class, () -> orderService.userCancelOrder(ORDER));
        verify(orderRepo, never()).delete(any(Order.class));
    }

    @Test
    void testSystemCancelOrder() {
        when(orderRepo.findById(ORDER)).thenReturn(Optional.of(order));
        when(orderEventRepo.save(any(OrderEvent.class))).thenAnswer(i -> i.getArgument(0));

        OrderEvent event = orderService.systemCancelOrder(ORDER);

        assertEquals(OrderStatus.SYSTEM_CANCELLED, event.getStatus());
        verify(historyService).record(ORDER, OrderStatus.SYSTEM_CANCELLED);
        verify(orderRepo).delete(order);
        assertThrows(ResponseStatusException.class, () -> orderService.systemCancelOrder(WRONG_ORDER));
    }
}
