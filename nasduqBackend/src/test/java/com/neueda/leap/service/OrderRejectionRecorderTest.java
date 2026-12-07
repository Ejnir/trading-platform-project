package com.neueda.leap.service;

import com.neueda.leap.entity.Investor;
import com.neueda.leap.entity.Instrument;
import com.neueda.leap.entity.Order;
import com.neueda.leap.entity.OrderEvent;
import com.neueda.leap.enums.OrderStatus;
import com.neueda.leap.enums.Side;
import com.neueda.leap.repo.AccountRepo;
import com.neueda.leap.repo.InstrumentRepo;
import com.neueda.leap.repo.OrderEventRepo;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.ArgumentCaptor;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;
import org.springframework.test.util.ReflectionTestUtils;

import java.math.BigDecimal;
import java.time.Instant;
import java.util.UUID;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertNull;
import static org.junit.jupiter.api.Assertions.assertSame;
import static org.mockito.Mockito.verify;
import static org.mockito.Mockito.when;

@ExtendWith(MockitoExtension.class)
class OrderRejectionRecorderTest {

    private final UUID accountId = new UUID(7, 6);
    private final UUID instrumentId = new UUID(6767, 6767);

    @Mock
    private OrderEventRepo orderEventRepo;
    @Mock
    private AccountRepo accountRepo;
    @Mock
    private InstrumentRepo instrumentRepo;

    private OrderRejectionRecorder recorder;

    @BeforeEach
    void setUp() {
        recorder = new OrderRejectionRecorder(orderEventRepo, accountRepo, instrumentRepo);
    }

    @Test
    void testRecordsRejectedEventWithOrderTotal() {
        Investor account = new Investor();
        ReflectionTestUtils.setField(account, "accountId", accountId);
        Instrument instrument = new Instrument();
        instrument.setInstrumentId(instrumentId);
        Order order = new Order();
        order.setAccount(account);
        order.setInstrument(instrument);
        order.setSide(Side.BUY);
        order.setQuantity(5);
        order.setTradeDate(Instant.parse("2026-01-01T00:00:00Z"));
        Instrument managedInstrument = new Instrument();
        Investor managedAccount = new Investor();
        when(instrumentRepo.getReferenceById(instrumentId)).thenReturn(managedInstrument);
        when(accountRepo.getReferenceById(accountId)).thenReturn(managedAccount);

        recorder.recordInsufficientBuyingPower(order, new BigDecimal("50"));

        ArgumentCaptor<OrderEvent> captor = ArgumentCaptor.forClass(OrderEvent.class);
        verify(orderEventRepo).save(captor.capture());
        OrderEvent event = captor.getValue();
        assertEquals(OrderStatus.REJECTED, event.getStatus());
        assertEquals(new BigDecimal("50"), event.getAmount());
        assertEquals(Side.BUY, event.getSide());
        assertEquals(5, event.getQuantity());
        assertEquals(Instant.parse("2026-01-01T00:00:00Z"), event.getTradeDate());
        assertSame(managedInstrument, event.getInstrument());
        assertSame(managedAccount, event.getAccount());
        assertNull(event.getOrderId());
    }
}
