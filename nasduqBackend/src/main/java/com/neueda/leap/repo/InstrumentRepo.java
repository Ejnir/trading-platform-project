package com.neueda.leap.repo;
import com.neueda.leap.entity.Instrument;
import org.springframework.data.jpa.repository.EntityGraph;
import org.springframework.data.jpa.repository.JpaRepository;

import java.util.Collection;
import java.util.List;
import java.util.UUID;
import java.util.Optional;
public interface InstrumentRepo extends JpaRepository<Instrument, UUID> {
    Instrument findByInstrumentId(UUID instrumentId);

    @EntityGraph(attributePaths = {"exchange", "exchange.market"})
    Optional<Instrument> findByInstrumentIdAndExchange_Market_MarketId(UUID instrumentId, UUID marketId);

    @EntityGraph(attributePaths = {"exchange"})
    List<Instrument> findBySymbolIn(Collection<String> symbols);

    @EntityGraph(attributePaths = {"exchange", "company", "marketPrices"})
    List<Instrument> findByTradableTrueAndExchange_Market_MarketIdOrderBySymbolAsc(UUID marketId);

    @EntityGraph(attributePaths = {"exchange"})
    List<Instrument> findByInstrumentIdInAndExchange_Market_MarketId(Collection<UUID> instrumentIds, UUID marketId);
}
