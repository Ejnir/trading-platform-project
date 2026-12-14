package com.neueda.leap.repo;

import com.neueda.leap.entity.OrderStatusHistory;
import org.springframework.data.jpa.repository.JpaRepository;

import java.util.Collection;
import java.util.List;
import java.util.UUID;

public interface OrderStatusHistoryRepo extends JpaRepository<OrderStatusHistory, UUID> {
    List<OrderStatusHistory> findByOrderIdInOrderByChangedAtAsc(Collection<UUID> orderIds);
}
