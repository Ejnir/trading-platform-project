package com.neueda.leap.repo;

import org.springframework.data.jpa.repository.JpaRepository;
import java.util.List;
import java.util.UUID;
import com.neueda.leap.entity.StockExchange;

public interface StockExchangeRepo extends JpaRepository<StockExchange, UUID> {
    List<StockExchange> findByMarketMarketId(UUID marketId);
}