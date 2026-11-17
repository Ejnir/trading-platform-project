package com.neueda.leap.repo;
import com.neueda.leap.entity.Instrument;
import org.springframework.data.jpa.repository.JpaRepository;

import java.util.List;
import java.util.UUID;
public interface InstrumentRepo extends JpaRepository<Instrument, UUID> {
    Instrument findByInstrumentId(UUID instrumentId);
}
