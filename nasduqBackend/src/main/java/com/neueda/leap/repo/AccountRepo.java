package com.neueda.leap.repo;

import com.neueda.leap.entity.Account;
import com.neueda.leap.entity.Holding;
import org.springframework.data.jpa.repository.JpaRepository;

import java.util.UUID;
import java.util.List;

public interface AccountRepo extends JpaRepository<Account, UUID> {
    List<Account> findByUserUserId(UUID userId);
}
