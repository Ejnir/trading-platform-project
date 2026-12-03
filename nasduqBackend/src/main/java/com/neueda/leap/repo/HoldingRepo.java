package com.neueda.leap.repo;

import com.neueda.leap.entity.Holding;
import jakarta.persistence.LockModeType;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Lock;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;

import java.util.List;
import java.util.Optional;
import java.util.UUID;

public interface HoldingRepo extends JpaRepository<Holding, UUID>{
    List<Holding> findByAccountAccountId(UUID accountId);
    List<Holding> findByAccountUserUserId(UUID userId);
    List<Holding> findByInstrumentInstrumentId(UUID instrumentId);
    Optional<Holding> findByAccountAccountIdAndInstrumentInstrumentId(UUID accountId, UUID instrumentId);

    @Lock(LockModeType.PESSIMISTIC_WRITE)
    @Query("select h from Holding h where h.account.accountId = :accountId and h.instrument.instrumentId = :instrumentId")
    Optional<Holding> findForUpdateByAccountAndInstrument(@Param("accountId") UUID accountId,
                                                          @Param("instrumentId") UUID instrumentId);
}