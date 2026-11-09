package com.neueda.leap.repo;

import com.neueda.leap.entity.Holding;
import org.springframework.data.jpa.repository.JpaRepository;

import java.util.List;
import java.util.Optional;
import java.util.UUID;

public interface HoldingsRepo extends JpaRepository<Holding, UUID>{
    List<Holding> findByAccountId(UUID accountId);
    List<Holding> findByInstrumentId(UUID instrumentId);
    Optional<Holding> findByAccountIdAndInstrumentId(UUID accountId, UUID instrumentId);
}