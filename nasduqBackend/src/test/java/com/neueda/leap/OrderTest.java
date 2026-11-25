package com.neueda.leap;

import com.neueda.leap.DTOs.data.Quote;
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
import com.neueda.leap.service.HoldingService;
import com.neueda.leap.service.OrderService;
import com.neueda.leap.service.PriceService;
import org.junit.jupiter.api.Test;
import org.mockito.ArgumentCaptor;

import java.math.BigDecimal;
import java.time.Instant;
import java.util.Optional;
import java.util.UUID;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.Mockito.mock;
import static org.mockito.Mockito.verify;
import static org.mockito.Mockito.when;

public class OrderTest {

	@Test
	void sellOrderReducesHoldingAndCreditsCashAtTheMarketPrice() {
		OrderRepo orderRepo = mock(OrderRepo.class);
		InstrumentRepo instrumentRepo = mock(InstrumentRepo.class);
		AccountRepo accountRepo = mock(AccountRepo.class);
		OrderEventRepo orderEventRepo = mock(OrderEventRepo.class);
		HoldingService holdingService = mock(HoldingService.class);
		PriceService priceService = mock(PriceService.class);
		OrderService orderService = new OrderService(
				orderRepo, instrumentRepo, accountRepo, orderEventRepo, holdingService, priceService);

		UUID accountId = UUID.randomUUID();
		UUID instrumentId = UUID.randomUUID();
		Investor investor = mock(Investor.class);
		Instrument instrument = mock(Instrument.class);
		when(investor.getAccountId()).thenReturn(accountId);
		when(investor.getCashBalance()).thenReturn(new BigDecimal("1000.00"));
		when(accountRepo.findById(accountId)).thenReturn(Optional.of(investor));
		when(instrumentRepo.findById(instrumentId)).thenReturn(Optional.of(instrument));
		when(instrument.getInstrumentId()).thenReturn(instrumentId);
		when(instrument.getSymbol()).thenReturn("NDQ");
		when(priceService.getInstrumentQuote(instrument)).thenReturn(
				new Quote("NDQ", new BigDecimal("123.45"), "USD", null, null, null, Instant.now(), "OPEN"));
		when(orderRepo.save(any(Order.class))).thenAnswer(invocation -> invocation.getArgument(0));
		when(orderEventRepo.save(any(OrderEvent.class))).thenAnswer(invocation -> invocation.getArgument(0));

		Order order = new Order();
		order.setSide(Side.SELL);
		order.setQuantity(2);
		order.setTradeDate(Instant.now());

		Order result = orderService.placeOrder(accountId, instrumentId, order);

		assertEquals(OrderStatus.FILLED, result.getStatus());
		verify(holdingService).reduceHolding(accountId, instrumentId, 2);
		verify(investor).setCashBalance(new BigDecimal("1246.90"));
		verify(orderRepo).delete(order);

		ArgumentCaptor<OrderEvent> eventCaptor = ArgumentCaptor.forClass(OrderEvent.class);
		verify(orderEventRepo).save(eventCaptor.capture());
		assertEquals(Side.SELL, eventCaptor.getValue().getSide());
		assertEquals(OrderStatus.FILLED, eventCaptor.getValue().getStatus());
		assertEquals(new BigDecimal("246.90"), eventCaptor.getValue().getAmount());
	}

}
