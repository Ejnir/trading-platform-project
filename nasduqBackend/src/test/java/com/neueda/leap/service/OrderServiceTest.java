package com.neueda.leap.service;

import com.neueda.leap.enums.Currency;
import com.neueda.leap.dtos.data.Quote;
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
import org.springframework.transaction.support.TransactionSynchronization;
import org.springframework.transaction.support.TransactionSynchronizationManager;
import org.springframework.web.server.ResponseStatusException;

import java.math.BigDecimal;
import java.time.Instant;
import java.util.ArrayList;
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
class OrderServiceTest {

    private final UUID accountId = new UUID(7, 6);
    private final UUID analystId = new UUID(6, 7);
    private final UUID wrongAccountId = new UUID(67, 7);
    private final UUID instrumentId = new UUID(6767, 6767);
    private final UUID wrongInstrumentId = new UUID(76, 76);
    private final UUID orderId = new UUID(1, 2);
    private final UUID wrongOrderId = new UUID(2, 1);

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
    @Mock
    private FxService fxService;
    @Mock
    private OrderSubmittedPublisher submittedPublisher;

    private Investor account;
    private Instrument instrument;
    private Order order;
    private Quote quote;
    private OrderService orderService;

    @BeforeEach
    void setUp() {
        account = new Investor();
        ReflectionTestUtils.setField(account, "accountId", accountId);
        account.setBalance(Currency.USD, new BigDecimal("1000"));

        instrument = new Instrument();
        instrument.setInstrumentId(instrumentId);
        instrument.setSymbol("AAPL");
        instrument.setCurrency(Currency.USD);

        order = new Order();
        order.setOrderId(orderId);
        order.setAccount(account);
        order.setInstrument(instrument);
        order.setSide(Side.BUY);
        order.setQuantity(5);
        order.setTradeDate(Instant.parse("2026-01-01T00:00:00Z"));

        quote = new Quote();
        quote.setPrice(new BigDecimal("10"));

        orderService = new OrderService(orderRepo, instrumentRepo, accountRepo, orderEventRepo, cashMovementRepo,
            holdingService, priceService, rejectionRecorder, historyService, fxService,
            new CashLedger(cashMovementRepo), submittedPublisher);
    }

    @Test
    void testFindByAccountAccountId() {
        when(accountRepo.findById(accountId)).thenReturn(Optional.of(account));
        when(accountRepo.findById(analystId)).thenReturn(Optional.of(new Analyst()));
        when(orderRepo.findByAccountAccountId(accountId)).thenReturn(List.of(order));

        assertEquals(List.of(order), orderService.findByAccountAccountId(accountId).toList());
        assertThrows(ResponseStatusException.class, () -> orderService.findByAccountAccountId(analystId));
        assertThrows(ResponseStatusException.class, () -> orderService.findByAccountAccountId(wrongAccountId));
    }

    @Test
    void testGetOrderById() {
        when(orderRepo.findById(orderId)).thenReturn(Optional.of(order));

        assertSame(order, orderService.getOrderById(orderId));
        assertThrows(ResponseStatusException.class, () -> orderService.getOrderById(wrongOrderId));
    }

    @Test
    void testExecuteOrder() {
        when(accountRepo.findByIdForUpdate(accountId)).thenReturn(Optional.of(account));
        when(priceService.getInstrumentQuote(instrument)).thenReturn(quote);
        when(orderEventRepo.save(any(OrderEvent.class))).thenAnswer(i -> i.getArgument(0));

        OrderEvent event = orderService.executeOrder(order);

        assertEquals(OrderStatus.FILLED, event.getStatus());
        assertEquals(new BigDecimal("50"), event.getAmount());
        assertEquals(new BigDecimal("950"), account.getBalance(Currency.USD));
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
        account.setBalance(Currency.USD, new BigDecimal("49"));
        when(accountRepo.findByIdForUpdate(accountId)).thenReturn(Optional.of(account));
        when(priceService.getInstrumentQuote(instrument)).thenReturn(quote);

        assertThrows(ResponseStatusException.class, () -> orderService.executeOrder(order));
        assertEquals(new BigDecimal("49"), account.getBalance(Currency.USD));
        verify(orderRepo, never()).delete(any(Order.class));
        verify(orderEventRepo, never()).save(any(OrderEvent.class));
        verify(rejectionRecorder).recordInsufficientBuyingPower(order, new BigDecimal("50"));
    }

    @Test
    void testExecuteOrderPriceUnavailable() {
        when(accountRepo.findByIdForUpdate(accountId)).thenReturn(Optional.of(account));
        when(priceService.getInstrumentQuote(instrument)).thenReturn(null);

        assertThrows(IllegalStateException.class, () -> orderService.executeOrder(order));
    }

    @Test
    void testExecuteBuyOrderAddsHoldingAtMarketPrice() {
        when(accountRepo.findByIdForUpdate(accountId)).thenReturn(Optional.of(account));
        when(priceService.getInstrumentQuote(instrument)).thenReturn(quote);
        when(orderEventRepo.save(any(OrderEvent.class))).thenAnswer(i -> i.getArgument(0));

        orderService.executeOrder(order);

        ArgumentCaptor<Holding> captor = ArgumentCaptor.forClass(Holding.class);
        verify(holdingService).addHolding(eq(accountId), captor.capture());
        assertEquals(5, captor.getValue().getQuantity());
        assertEquals(new BigDecimal("10"), captor.getValue().getAverageCost());
        assertSame(instrument, captor.getValue().getInstrument());
        verify(holdingService, never()).reduceHolding(any(), any(), anyInt());
    }

    @Test
    void testExecuteSellOrder() {
        order.setSide(Side.SELL);
        when(accountRepo.findByIdForUpdate(accountId)).thenReturn(Optional.of(account));
        when(priceService.getInstrumentQuote(instrument)).thenReturn(quote);
        when(orderEventRepo.save(any(OrderEvent.class))).thenAnswer(i -> i.getArgument(0));

        OrderEvent event = orderService.executeOrder(order);

        assertEquals(OrderStatus.FILLED, event.getStatus());
        assertEquals(Side.SELL, event.getSide());
        assertEquals(new BigDecimal("50"), event.getAmount());
        assertEquals(new BigDecimal("1050"), account.getBalance(Currency.USD));
        verify(holdingService).reduceHolding(accountId, instrumentId, 5);
        verify(holdingService, never()).addHolding(any(), any());
        verify(accountRepo).save(account);
        verify(orderRepo).delete(order);
    }

    @Test
    void testExecuteSellOrderWithoutEnoughUnits() {
        order.setSide(Side.SELL);
        when(accountRepo.findByIdForUpdate(accountId)).thenReturn(Optional.of(account));
        when(priceService.getInstrumentQuote(instrument)).thenReturn(quote);
        doThrow(new ResponseStatusException(HttpStatus.BAD_REQUEST, "Not enough units to sell"))
                .when(holdingService).reduceHolding(accountId, instrumentId, 5);

        assertThrows(ResponseStatusException.class, () -> orderService.executeOrder(order));
        assertEquals(new BigDecimal("1000"), account.getBalance(Currency.USD));
        verify(accountRepo, never()).save(any(Account.class));
        verify(orderRepo, never()).delete(any(Order.class));
        verify(orderEventRepo, never()).save(any(OrderEvent.class));
    }

    @Test
    void testPlaceSellOrderIsSubmittedNotFilled() {
        order.setSide(Side.SELL);
        when(accountRepo.findByIdForUpdate(accountId)).thenReturn(Optional.of(account));
        when(instrumentRepo.findById(instrumentId)).thenReturn(Optional.of(instrument));

        assertSame(order, orderService.placeOrder(accountId, instrumentId, order));
        assertEquals(new BigDecimal("1000"), account.getBalance(Currency.USD));
        verify(holdingService, never()).reduceHolding(any(), any(), anyInt());
    }

    @Test
    void testPlaceOrderWithoutSide() {
        order.setSide(null);
        when(accountRepo.findByIdForUpdate(accountId)).thenReturn(Optional.of(account));
        when(instrumentRepo.findById(instrumentId)).thenReturn(Optional.of(instrument));

        assertThrows(ResponseStatusException.class, () -> orderService.placeOrder(accountId, instrumentId, order));
        verify(orderRepo, never()).save(any(Order.class));
    }

    @Test
    void testPlaceOrderStaysSubmittedUntilValidated() {
        when(accountRepo.findByIdForUpdate(accountId)).thenReturn(Optional.of(account));
        when(instrumentRepo.findById(instrumentId)).thenReturn(Optional.of(instrument));

        assertSame(order, orderService.placeOrder(accountId, instrumentId, order));
        assertSame(account, order.getAccount());
        assertSame(instrument, order.getInstrument());
        assertEquals(OrderStatus.SUBMITTED, order.getStatus());
        assertEquals(new BigDecimal("1000"), account.getBalance(Currency.USD));
        verify(orderRepo).save(order);
        verify(historyService).recordOrderStatus(orderId, OrderStatus.SUBMITTED);
        verify(orderEventRepo, never()).save(any(OrderEvent.class));
        verify(priceService, never()).getInstrumentQuote(any(Instrument.class));
    }

    @Test
    void testPlaceOrderUnknownInstrument() {
        when(accountRepo.findByIdForUpdate(accountId)).thenReturn(Optional.of(account));

        assertThrows(ResponseStatusException.class,
                () -> orderService.placeOrder(accountId, wrongInstrumentId, order));
        verify(orderRepo, never()).save(any(Order.class));
    }

    @Test
    void testBuyingPowerReservesPendingBuyOrders() {
        Order pending = new Order();
        pending.setAccount(account);
        pending.setInstrument(instrument);
        pending.setSide(Side.BUY);
        pending.setQuantity(30);
        when(orderRepo.findByAccountAccountIdAndSideAndStatusIn(eq(accountId), eq(Side.BUY), any()))
                .thenReturn(List.of(pending));
        when(priceService.getInstrumentQuote(instrument)).thenReturn(quote);

        assertEquals(new BigDecimal("700"), orderService.getBuyingPower(account, Currency.USD, null));
    }

    @Test
    void testProcessOrderRejectsWhenPendingOrdersUseBuyingPower() {
        account.setBalance(Currency.USD, new BigDecimal("100"));
        Order pending = new Order();
        pending.setOrderId(new UUID(3, 3));
        pending.setAccount(account);
        pending.setInstrument(instrument);
        pending.setSide(Side.BUY);
        pending.setQuantity(8);
        stubProcessable();
        when(orderRepo.findByAccountAccountIdAndSideAndStatusIn(eq(accountId), eq(Side.BUY), any()))
                .thenReturn(List.of(pending, order));
        when(orderEventRepo.save(any(OrderEvent.class))).thenAnswer(i -> i.getArgument(0));

        orderService.processOrder(orderId);

        OrderEvent event = capturedEvent();
        assertEquals(OrderStatus.REJECTED, event.getStatus());
        assertEquals(orderId, event.getOrderId());
        assertEquals(new BigDecimal("50"), event.getAmount());
        verify(historyService).recordOrderStatus(orderId, OrderStatus.REJECTED);
        verify(orderRepo).delete(order);
        assertEquals(new BigDecimal("100"), account.getBalance(Currency.USD));
    }

    @Test
    void testProcessOrderFillsValidOrder() {
        stubProcessable();
        when(orderRepo.findByAccountAccountIdAndSideAndStatusIn(eq(accountId), eq(Side.BUY), any()))
                .thenReturn(List.of(order));
        when(orderEventRepo.save(any(OrderEvent.class))).thenAnswer(i -> i.getArgument(0));

        orderService.processOrder(orderId);

        OrderEvent event = capturedEvent();
        assertEquals(OrderStatus.FILLED, event.getStatus());
        assertEquals(orderId, event.getOrderId());
        assertEquals(new BigDecimal("950"), account.getBalance(Currency.USD));
        verify(historyService).recordOrderStatus(orderId, OrderStatus.ACCEPTED);
        verify(historyService).recordOrderStatus(orderId, OrderStatus.FILLED);
        verify(orderRepo).delete(order);
    }

    @Test
    void testProcessSellOrderRejectedWithoutHoldings() {
        order.setSide(Side.SELL);
        stubProcessable();
        when(orderEventRepo.save(any(OrderEvent.class))).thenAnswer(i -> i.getArgument(0));

        orderService.processOrder(orderId);

        assertEquals(OrderStatus.REJECTED, capturedEvent().getStatus());
        verify(holdingService, never()).reduceHolding(any(), any(), anyInt());
        verify(orderRepo).delete(order);
    }

    @Test
    void testProcessOrderIgnoresOrderCancelledMeanwhile() {
        when(orderRepo.findById(orderId)).thenReturn(Optional.of(order));
        when(accountRepo.findByIdForUpdate(accountId)).thenReturn(Optional.of(account));
        when(orderRepo.existsById(orderId)).thenReturn(false);

        orderService.processOrder(orderId);

        verify(orderEventRepo, never()).save(any(OrderEvent.class));
        verify(accountRepo, never()).save(any(Account.class));
    }

    @Test
    void testProcessOrderLeavesOrderSubmittedWhenPriceUnavailable() {
        stubProcessable();
        when(priceService.getInstrumentQuote(instrument)).thenReturn(null);

        assertThrows(IllegalStateException.class, () -> orderService.processOrder(orderId));
        verify(orderRepo, never()).delete(any(Order.class));
    }

    private void stubProcessable() {
        when(orderRepo.findById(orderId)).thenReturn(Optional.of(order));
        when(accountRepo.findByIdForUpdate(accountId)).thenReturn(Optional.of(account));
        when(orderRepo.existsById(orderId)).thenReturn(true);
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
        when(orderRepo.findById(orderId)).thenReturn(Optional.of(order));
        when(orderRepo.existsById(orderId)).thenReturn(true);
        when(accountRepo.findByIdForUpdate(accountId)).thenReturn(Optional.of(account));
        when(priceService.getInstrumentQuote(instrument)).thenReturn(quote);
        when(orderEventRepo.save(any(OrderEvent.class))).thenAnswer(i -> i.getArgument(0));

        OrderEvent event = orderService.userCancelOrder(orderId);

        assertEquals(OrderStatus.USER_CANCELLED, event.getStatus());
        assertEquals(orderId, event.getOrderId());
        assertEquals(new BigDecimal("50"), event.getAmount());
        verify(historyService).recordOrderStatus(orderId, OrderStatus.USER_CANCELLED);
        verify(orderRepo).delete(order);
        assertThrows(ResponseStatusException.class, () -> orderService.userCancelOrder(wrongOrderId));
    }

    @Test
    void testUserCancelOrderWhenPriceIsUnavailable() {
        when(orderRepo.findById(orderId)).thenReturn(Optional.of(order));
        when(orderRepo.existsById(orderId)).thenReturn(true);
        when(accountRepo.findByIdForUpdate(accountId)).thenReturn(Optional.of(account));
        when(priceService.getInstrumentQuote(instrument)).thenThrow(new IllegalStateException("feed unavailable"));
        when(orderEventRepo.save(any(OrderEvent.class))).thenAnswer(i -> i.getArgument(0));

        OrderEvent event = orderService.userCancelOrder(orderId);

        assertEquals(BigDecimal.ZERO, event.getAmount());
        verify(orderRepo).delete(order);
    }

    @Test
    void testUserCancelOrderAlreadyExecuted() {
        when(orderRepo.findById(orderId)).thenReturn(Optional.of(order));
        when(orderRepo.existsById(orderId)).thenReturn(false);
        when(accountRepo.findByIdForUpdate(accountId)).thenReturn(Optional.of(account));

        ResponseStatusException e = assertThrows(ResponseStatusException.class,
                () -> orderService.userCancelOrder(orderId));

        assertEquals(HttpStatus.CONFLICT, e.getStatusCode());
        verify(orderEventRepo, never()).save(any(OrderEvent.class));
        verify(orderRepo, never()).delete(any(Order.class));
    }

    @Test
    void testUserCancelOrderInFinalState() {
        order.setStatus(OrderStatus.FILLED);
        when(orderRepo.findById(orderId)).thenReturn(Optional.of(order));
        when(orderRepo.existsById(orderId)).thenReturn(true);
        when(accountRepo.findByIdForUpdate(accountId)).thenReturn(Optional.of(account));

        assertThrows(ResponseStatusException.class, () -> orderService.userCancelOrder(orderId));
        verify(orderRepo, never()).delete(any(Order.class));
    }

    @Test
    void testSystemCancelOrder() {
        when(orderRepo.findById(orderId)).thenReturn(Optional.of(order));
        when(priceService.getInstrumentQuote(instrument)).thenReturn(quote);
        when(orderEventRepo.save(any(OrderEvent.class))).thenAnswer(i -> i.getArgument(0));

        OrderEvent event = orderService.systemCancelOrder(orderId);

        assertEquals(OrderStatus.SYSTEM_CANCELLED, event.getStatus());
        assertEquals(new BigDecimal("50"), event.getAmount());
        verify(historyService).recordOrderStatus(orderId, OrderStatus.SYSTEM_CANCELLED);
        verify(orderRepo).delete(order);
        assertThrows(ResponseStatusException.class, () -> orderService.systemCancelOrder(wrongOrderId));
    }

    private void holdInstrument(int quantity) {
        Holding holding = new Holding();
        holding.setInstrument(instrument);
        holding.setQuantity(quantity);
        account.setHoldings(new ArrayList<>(List.of(holding)));
    }

    private void stubProcessableWithHoldings() {
        when(orderRepo.findById(orderId)).thenReturn(Optional.of(order));
        when(accountRepo.findByIdForUpdate(accountId)).thenReturn(Optional.of(account));
        when(orderRepo.existsById(orderId)).thenReturn(true);
        when(priceService.getInstrumentQuote(eq(instrument), any())).thenReturn(quote);
        when(orderEventRepo.save(any(OrderEvent.class))).thenAnswer(i -> i.getArgument(0));
    }

    @Test
    void testProcessOrderUnknownOrderIsIgnored() {
        when(orderRepo.findById(orderId)).thenReturn(Optional.empty());

        orderService.processOrder(orderId);

        verify(orderEventRepo, never()).save(any(OrderEvent.class));
        verify(accountRepo, never()).findByIdForUpdate(any());
    }

    @Test
    void testProcessSellOrderFillsWhenEnoughUnitsHeld() {
        order.setSide(Side.SELL);
        holdInstrument(10);
        stubProcessableWithHoldings();

        orderService.processOrder(orderId);

        assertEquals(OrderStatus.FILLED, capturedEvent().getStatus());
        verify(holdingService).reduceHolding(accountId, instrumentId, 5);
        assertEquals(new BigDecimal("1050"), account.getBalance(Currency.USD));
    }

    @Test
    void testProcessSellOrderRejectedWhenTooFewUnitsHeld() {
        order.setSide(Side.SELL);
        holdInstrument(3);
        stubProcessableWithHoldings();

        orderService.processOrder(orderId);

        assertEquals(OrderStatus.REJECTED, capturedEvent().getStatus());
        verify(holdingService, never()).reduceHolding(any(), any(), anyInt());
        verify(orderRepo).delete(order);
    }

    @Test
    void testExecuteOrderRejectedWhenPendingOrdersReserveFunds() {
        account.setBalance(Currency.USD, new BigDecimal("100"));
        Order pending = new Order();
        pending.setAccount(account);
        pending.setInstrument(instrument);
        pending.setSide(Side.BUY);
        pending.setQuantity(8);
        when(accountRepo.findByIdForUpdate(accountId)).thenReturn(Optional.of(account));
        when(priceService.getInstrumentQuote(instrument)).thenReturn(quote);
        when(orderRepo.findByAccountAccountIdAndSideAndStatusIn(eq(accountId), eq(Side.BUY), any()))
                .thenReturn(List.of(pending));

        ResponseStatusException e = assertThrows(ResponseStatusException.class,
                () -> orderService.executeOrder(order));

        assertEquals(HttpStatus.BAD_REQUEST, e.getStatusCode());
        verify(rejectionRecorder).recordInsufficientBuyingPower(order, new BigDecimal("50"));
        verify(orderRepo, never()).delete(any(Order.class));
    }

    @Test
    void testBuyingPowerTreatsMissingCashBalanceAsZero() {
        account.setBalance(Currency.USD, null);

        assertEquals(BigDecimal.ZERO, orderService.getBuyingPower(account, Currency.USD, null));
    }

    @Test
    void testBuyingPowerIsZeroWhenPendingOrderPriceUnavailable() {
        Order pending = new Order();
        pending.setAccount(account);
        pending.setInstrument(instrument);
        pending.setSide(Side.BUY);
        pending.setQuantity(1);
        when(orderRepo.findByAccountAccountIdAndSideAndStatusIn(eq(accountId), eq(Side.BUY), any()))
                .thenReturn(List.of(pending));
        when(priceService.getInstrumentQuote(instrument)).thenReturn(null);

        assertEquals(BigDecimal.ZERO, orderService.getBuyingPower(account, Currency.USD, null));
    }

    @Test
    void testRejectionIsRecordedAfterTransactionCompletes() {
        account.setBalance(Currency.USD, new BigDecimal("49"));
        when(accountRepo.findByIdForUpdate(accountId)).thenReturn(Optional.of(account));
        when(priceService.getInstrumentQuote(instrument)).thenReturn(quote);
        TransactionSynchronizationManager.initSynchronization();
        try {
            assertThrows(ResponseStatusException.class, () -> orderService.executeOrder(order));
            verify(rejectionRecorder, never()).recordInsufficientBuyingPower(any(), any());

            for (TransactionSynchronization synchronization : TransactionSynchronizationManager.getSynchronizations()) {
                synchronization.afterCompletion(TransactionSynchronization.STATUS_ROLLED_BACK);
            }

            verify(rejectionRecorder).recordInsufficientBuyingPower(order, new BigDecimal("50"));
        } finally {
            TransactionSynchronizationManager.clear();
        }
    }

    @Test
    void testExecuteOrderAccountNotFound() {
        when(accountRepo.findByIdForUpdate(accountId)).thenReturn(Optional.empty());

        assertThrows(ResponseStatusException.class, () -> orderService.executeOrder(order));
    }

    @Test
    void testExecuteOrderNonInvestorAccount() {
        when(accountRepo.findByIdForUpdate(accountId)).thenReturn(Optional.of(new Analyst()));

        assertThrows(ResponseStatusException.class, () -> orderService.executeOrder(order));
    }

    @Test
    void testProcessOrderIgnoresOrderThatIsNoLongerSubmitted() {
        order.setStatus(OrderStatus.ACCEPTED);
        when(orderRepo.findById(orderId)).thenReturn(Optional.of(order));
        when(accountRepo.findByIdForUpdate(accountId)).thenReturn(Optional.of(account));
        when(orderRepo.existsById(orderId)).thenReturn(true);

        orderService.processOrder(orderId);

        verify(orderEventRepo, never()).save(any(OrderEvent.class));
        verify(historyService, never()).recordOrderStatus(any(), any());
    }

    @Test
    void testBuyingPowerWithoutPendingOrdersEqualsCash() {
        when(orderRepo.findByAccountAccountIdAndSideAndStatusIn(eq(accountId), eq(Side.BUY), any()))
                .thenReturn(null);

        assertEquals(new BigDecimal("1000"), orderService.getBuyingPower(account, Currency.USD, null));
    }

    @Test
    void testBuyingPowerNeverGoesNegative() {
        account.setBalance(Currency.USD, new BigDecimal("10"));
        Order pending = new Order();
        pending.setAccount(account);
        pending.setInstrument(instrument);
        pending.setSide(Side.BUY);
        pending.setQuantity(30);
        when(orderRepo.findByAccountAccountIdAndSideAndStatusIn(eq(accountId), eq(Side.BUY), any()))
                .thenReturn(List.of(pending));
        when(priceService.getInstrumentQuote(instrument)).thenReturn(quote);

        assertEquals(BigDecimal.ZERO, orderService.getBuyingPower(account, Currency.USD, null));
    }

    @Test
    void testBuyConvertsOnlyTheShortfallFromTheChosenCurrency() {
        instrument.setCurrency(Currency.GBP);
        order.setSettlementCurrency(Currency.USD);
        account.setBalance(Currency.GBP, new BigDecimal("10"));
        stubProcessable();
        when(fxService.getRate(Currency.USD, Currency.GBP)).thenReturn(new BigDecimal("0.8"));
        when(orderEventRepo.save(any(OrderEvent.class))).thenAnswer(i -> i.getArgument(0));

        orderService.processOrder(orderId);

        assertEquals(OrderStatus.FILLED, capturedEvent().getStatus());
        assertEquals(0, new BigDecimal("0").compareTo(account.getBalance(Currency.GBP)));
        assertEquals(new BigDecimal("950.00"), account.getBalance(Currency.USD));
    }

    @Test
    void testBuyNeedsNoConversionWhenTheHeldBalanceCoversIt() {
        instrument.setCurrency(Currency.GBP);
        order.setSettlementCurrency(Currency.USD);
        account.setBalance(Currency.GBP, new BigDecimal("60"));
        stubProcessable();
        when(orderEventRepo.save(any(OrderEvent.class))).thenAnswer(i -> i.getArgument(0));

        orderService.processOrder(orderId);

        assertEquals(new BigDecimal("10"), account.getBalance(Currency.GBP));
        assertEquals(new BigDecimal("1000"), account.getBalance(Currency.USD));
        verify(fxService, never()).getRate(any(), any());
    }

    @Test
    void testBuyRejectedWhenTheRateMovesAndTheSourceBalanceNoLongerCoversTheShortfall() {
        instrument.setCurrency(Currency.GBP);
        order.setSettlementCurrency(Currency.USD);
        account.setBalance(Currency.USD, new BigDecimal("40"));
        stubProcessable();
        when(fxService.getRate(Currency.USD, Currency.GBP)).thenReturn(new BigDecimal("0.8"));
        when(orderEventRepo.save(any(OrderEvent.class))).thenAnswer(i -> i.getArgument(0));

        orderService.processOrder(orderId);

        assertEquals(OrderStatus.REJECTED, capturedEvent().getStatus());
        assertEquals(new BigDecimal("40"), account.getBalance(Currency.USD));
        assertEquals(BigDecimal.ZERO, account.getBalance(Currency.GBP));
        verify(holdingService, never()).addHolding(any(), any());
    }

    @Test
    void testBuyInAnotherCurrencyIsRejectedWithoutAConversionCurrency() {
        instrument.setCurrency(Currency.GBP);
        stubProcessable();
        when(orderEventRepo.save(any(OrderEvent.class))).thenAnswer(i -> i.getArgument(0));

        orderService.processOrder(orderId);

        assertEquals(OrderStatus.REJECTED, capturedEvent().getStatus());
        assertEquals(new BigDecimal("1000"), account.getBalance(Currency.USD));
    }

    @Test
    void testSellProceedsAreConvertedIntoTheChosenCurrency() {
        instrument.setCurrency(Currency.GBP);
        order.setSide(Side.SELL);
        order.setSettlementCurrency(Currency.USD);
        holdInstrument(10);
        stubProcessableWithHoldings();
        when(fxService.getRate(Currency.GBP, Currency.USD)).thenReturn(new BigDecimal("1.25"));

        orderService.processOrder(orderId);

        assertEquals(OrderStatus.FILLED, capturedEvent().getStatus());
        assertEquals(0, BigDecimal.ZERO.compareTo(account.getBalance(Currency.GBP)));
        assertEquals(new BigDecimal("1062.50"), account.getBalance(Currency.USD));
    }

    @Test
    void testSellProceedsStayInTheInstrumentCurrencyByDefault() {
        instrument.setCurrency(Currency.GBP);
        order.setSide(Side.SELL);
        holdInstrument(10);
        stubProcessableWithHoldings();

        orderService.processOrder(orderId);

        assertEquals(new BigDecimal("50"), account.getBalance(Currency.GBP));
        assertEquals(new BigDecimal("1000"), account.getBalance(Currency.USD));
        verify(fxService, never()).getRate(any(), any());
    }

    @Test
    void testPlaceOrderDropsASettlementCurrencyMatchingTheInstrument() {
        order.setSettlementCurrency(Currency.USD);
        when(accountRepo.findByIdForUpdate(accountId)).thenReturn(Optional.of(account));
        when(instrumentRepo.findById(instrumentId)).thenReturn(Optional.of(instrument));

        assertNull(orderService.placeOrder(accountId, instrumentId, order).getSettlementCurrency());
    }
}
