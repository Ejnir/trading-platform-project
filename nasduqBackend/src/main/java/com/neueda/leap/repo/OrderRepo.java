package com.neueda.leap.repo;

import com.neueda.leap.entity.Order;
import com.neueda.leap.enums.OrderStatus;
import com.neueda.leap.enums.Side;
import org.springframework.data.jpa.repository.JpaRepository;

import java.time.Instant;
import java.util.List;
import java.util.UUID;

public interface OrderRepo extends JpaRepository<Order, UUID>{
    List<Order> findByAccountAccountId(UUID accountId);
    List<Order> findAllByOrderByTradeDateDesc();
    List<Order> findByStatusAndTradeDateBefore(OrderStatus status, Instant cutoff);
    List<Order> findByAccountAccountIdAndSideAndStatusIn(UUID accountId, Side side, List<OrderStatus> statuses);
}
