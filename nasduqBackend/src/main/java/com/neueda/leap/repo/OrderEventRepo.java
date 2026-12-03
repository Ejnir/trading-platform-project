package com.neueda.leap.repo;

import org.springframework.data.jpa.repository.JpaRepository;
import java.util.List;
import java.util.UUID;
import com.neueda.leap.entity.OrderEvent;

public interface OrderEventRepo extends JpaRepository<OrderEvent, UUID> {
    List<OrderEvent> findByAccountAccountIdOrderByTradeDateDesc(UUID accountId);

    List<OrderEvent> findAllByOrderByTradeDateDesc();
}