package com.neueda.leap.repo;

import org.springframework.data.jpa.repository.JpaRepository;
import java.util.List;
import java.util.UUID;
import com.neueda.leap.entity.CashMovement;

public interface CashMovementRepo extends JpaRepository<CashMovement, UUID> {
    List<CashMovement> findByAccountAccountId(UUID accountId);
    List<CashMovement> findByAccountAccountIdOrderByOccurredAtAsc(UUID accountId);
    List<CashMovement> findByOrderEventEventId(UUID orderId);

    long countByAccountAccountIdAndOccurredAtIsNull(UUID accountId);
}
