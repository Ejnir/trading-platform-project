package com.neueda.leap.entity;

import com.neueda.leap.enums.OrderStatus;
import com.neueda.leap.enums.Side;
import org.junit.jupiter.api.Test;

import java.math.BigDecimal;
import java.time.Instant;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertNotNull;
import static org.junit.jupiter.api.Assertions.assertNull;
import static org.junit.jupiter.api.Assertions.assertSame;

class OrderEventTest {

    @Test
    void testConstructorSetsAllFieldsIncludingAmount() {
        Instant tradeDate = Instant.parse("2026-01-01T00:00:00Z");
        Instrument instrument = new Instrument();
        instrument.setSymbol("AAPL");
        Investor account = new Investor();

        OrderEvent event = new OrderEvent(tradeDate, OrderStatus.FILLED, Side.SELL, 3, new BigDecimal("42.50"),
                instrument, account);

        assertEquals(tradeDate, event.getTradeDate());
        assertEquals(OrderStatus.FILLED, event.getStatus());
        assertEquals(Side.SELL, event.getSide());
        assertEquals(3, event.getQuantity());
        assertEquals(new BigDecimal("42.50"), event.getAmount());
        assertSame(instrument, event.getInstrument());
        assertSame(account, event.getAccount());
        assertNotNull(event.getSettlementDate());
        assertNull(event.getOrderId());
    }

    @Test
    void testInstrumentSymbol() {
        Instrument instrument = new Instrument();
        instrument.setSymbol("AAPL");
        OrderEvent event = new OrderEvent();

        assertNull(event.getInstrumentSymbol());
        event.setInstrument(instrument);
        assertEquals("AAPL", event.getInstrumentSymbol());
    }
}
