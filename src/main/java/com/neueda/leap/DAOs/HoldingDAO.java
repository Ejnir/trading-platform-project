package com.neueda.leap.DAOs;
import com.neueda.leap.entity.Holding;

import java.util.List;

public interface HoldingDAO {
    List<Holding> getAllPositions();
    List<Holding> getPositionsByAccountId(int id);
    List<Holding> getPositionsBySymbol(String instrumentSymbol);
    Holding getPositionByAccountIdAndSymbol(int id, String instrumentSymbol);
    void addPosition(Holding holding);
}