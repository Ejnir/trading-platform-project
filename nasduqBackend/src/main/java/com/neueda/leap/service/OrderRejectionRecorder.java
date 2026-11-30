package com.neueda.leap.service;

import com.neueda.leap.entity.Order;
import com.neueda.leap.entity.OrderEvent;
import com.neueda.leap.enums.OrderStatus;
import com.neueda.leap.repo.AccountRepo;
import com.neueda.leap.repo.InstrumentRepo;
import com.neueda.leap.repo.OrderEventRepo;
import lombok.AllArgsConstructor;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Propagation;
import org.springframework.transaction.annotation.Transactional;

import java.math.BigDecimal;

@Service
@AllArgsConstructor
public class OrderRejectionRecorder {
    private final OrderEventRepo orderEventRepo;
    private final AccountRepo accountRepo;
    private final InstrumentRepo instrumentRepo;

    @Transactional(propagation = Propagation.REQUIRES_NEW)
    public void recordInsufficientBuyingPower(Order order, BigDecimal orderTotal) {
        OrderEvent event = new OrderEvent(order.getTradeDate(), OrderStatus.REJECTED, order.getSide(),
            order.getQuantity(), instrumentRepo.getReferenceById(order.getInstrument().getInstrumentId()),
            accountRepo.getReferenceById(order.getAccount().getAccountId()));
        event.setAmount(orderTotal);
        orderEventRepo.save(event);
    }
}