package com.neueda.leap.repo;
import com.neueda.leap.entity.Market;
import org.springframework.data.jpa.repository.JpaRepository;
import java.util.UUID;
import java.util.List;
import java.util.Optional;

public interface MarketRepo extends JpaRepository<Market, UUID> {
    List<Market> findByMarketId(UUID marketId);
    Optional<Market> findByMarketSymbol(String marketSymbol);
    List<Market> findAllByOrderByMarketSymbolAsc();

}
