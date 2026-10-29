package com.neueda.leap.DAO;
import java.util.List;

public interface PositionDAO {
    List<Position> getAllPositions();
    List<Position> getPositionsByAccountId(int id);
    List<Position> getPositionsBySymbol(String instrumentSymbol);
    Position getPositionByAccountIdAndSymbol(int id, String instrumentSymbol);
    void addPosition(Position position);
}