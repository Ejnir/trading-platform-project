package com.neueda.leap.repo;

import com.neueda.leap.entity.Holding;
import org.springframework.data.jpa.repository.JpaRepository;

import java.util.List;
import java.util.Optional;
import java.util.UUID;

public interface HoldingRepo extends JpaRepository<Holding, UUID>{
    List<Holding> findByAccountAccountId(UUID accountId);
    List<Holding> findByAccountUserUserId(UUID userId);
    List<Holding> findByInstrumentInstrumentId(UUID instrumentId);
    Optional<Holding> findByAccountAccountIdAndInstrumentInstrumentId(UUID accountId, UUID instrumentId);
}