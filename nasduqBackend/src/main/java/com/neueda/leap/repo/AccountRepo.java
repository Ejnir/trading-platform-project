package com.neueda.leap.repo;

import com.neueda.leap.entity.Account;
import jakarta.persistence.LockModeType;
import org.springframework.data.jpa.repository.Lock;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;
import org.springframework.data.jpa.repository.JpaRepository;

import java.util.UUID;
import java.util.List;

public interface AccountRepo extends JpaRepository<Account, UUID> {
    List<Account> findByUserUserId(UUID userId);

    @Lock(LockModeType.PESSIMISTIC_WRITE)
    @Query("select a from Account a where a.accountId = :accountId")
    java.util.Optional<Account> findByIdForUpdate(@Param("accountId") UUID accountId);
}
