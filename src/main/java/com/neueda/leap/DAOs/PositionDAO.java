package com.neueda.leap.DAOs;
import java.util.List;

public interface PositionDAO {
    List<Position> getAllPositions();
    List<Position> getPositionsByAccountId(int id);
    List<Position> getPositionsBySymbol(String instrumentSymbol);
    Position getPositionByAccountIdAndSymbol(int id, String instrumentSymbol);
    void addPosition(Position position);
}