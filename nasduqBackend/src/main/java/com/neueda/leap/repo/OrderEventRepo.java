package com.neueda.leap.repo;

import org.springframework.data.jpa.repository.JpaRepository;
import java.util.List;
import java.util.UUID;
import com.neueda.leap.entity.OrderEvent;
import com.neueda.leap.enums.OrderStatus;

public interface OrderEventRepo extends JpaRepository<OrderEvent, UUID> {
    List<OrderEvent> findByAccountAccountIdOrderByTradeDateDesc(UUID accountId);

    List<OrderEvent> findByAccountAccountIdAndStatusOrderBySettlementDateAsc(UUID accountId, OrderStatus status);

    List<OrderEvent> findAllByOrderByTradeDateDesc();
}