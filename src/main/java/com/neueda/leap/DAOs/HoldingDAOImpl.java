package com.neueda.leap.DAOs;
import com.neueda.leap.entity.Holding;

import java.util.ArrayList;
import java.util.List;

import java.sql.Connection;
import java.sql.DriverManager;
import java.sql.PreparedStatement;
import java.sql.ResultSet;
import java.sql.SQLException;


public class HoldingDAOImpl implements HoldingDAO {
    private static final String DB_URL = "";
    private static final String DB_USER = "";
    private static final String DB_PASSWORD = "";

    // Need to update to reflect change sin db-schema.sql
    @Override
    public List<Holding> getAllHoldings() {
        List<Holding> positions = new ArrayList<>();
        try (Connection conn = DriverManager.getConnection(DB_URL, DB_USER, DB_PASSWORD);
            PreparedStatement stmt = conn.prepareStatement("SELECT * FROM positions");
            ResultSet rs = stmt.executeQuery()) {
                while (rs.next()) {
                    int accountId = rs.getInt("account_id");
                    String symbol = rs.getString("symbol"); 
                    int quantity = rs.getInt("quantity");
                    double averageCost = rs.getDouble("average_cost");
                    // Need to add more fields

                    Holding holding = new Holding(accountId, symbol, quantity, averageCost);
                    positions.add(holding);
                }
            } catch (SQLException e) {
                // Handle SQLException 
            }
            return positions;
    }

    @Override 
    public List<Holding> getHoldingsByAccountId(int id) {
        List<Holding> positions = new ArrayList<>();
         try (Connection conn = DriverManager.getConnection(DB_URL, DB_USER, DB_PASSWORD);
            PreparedStatement stmt = conn.prepareStatement("SELECT * FROM positions WHERE positions.account_id = ?")) {
                stmt.setInt(1, id);
            try (ResultSet rs = stmt.executeQuery()) {
                if (rs.next()) {
                    int accountId = rs.getInt("account_id");
                    String symbol = rs.getString("symbol"); 
                    int quantity = rs.getInt("quantity");
                    double averageCost = rs.getDouble("average_cost");
                    // Need to add more fields

                    Holding position = new Holding(accountId, symbol, quantity, averageCost);
                    positions.add(position);
                }
            }
        } catch (SQLException e) {
            // Handle SQLException
        }
        return positions;
    }

    @Override 
    public List<Holding> getPositionsBySymbol(String instrumentSymbol) {
        List<Holding> positions = new ArrayList<>();
         try (Connection conn = DriverManager.getConnection(DB_URL, DB_USER, DB_PASSWORD);
            PreparedStatement stmt = conn.prepareStatement("SELECT * FROM positions WHERE positions.symbol = ?")) {
                stmt.setString(1, instrumentSymbol);
            try (ResultSet rs = stmt.executeQuery()) {
                if (rs.next()) {
                    int accountId = rs.getInt("account_id");
                    String symbol = rs.getString("symbol"); 
                    int quantity = rs.getInt("quantity");
                    double averageCost = rs.getDouble("average_cost");
                    // Need to add more fields

                    Holding holding = new Holding(accountId, symbol, quantity, averageCost);
                    positions.add(holding);
                }
            }
        } catch (SQLException e) {
            // Handle SQLException
        }
        return positions;
    }

     @Override 
    public Holding getHoldingByAccountIdAndSymbol(int id, String instrumentSymbol) {
        Holding holding = null;
         try (Connection conn = DriverManager.getConnection(DB_URL, DB_USER, DB_PASSWORD);
            PreparedStatement stmt = conn.prepareStatement("SELECT * FROM positions WHERE positions.account_id = ? AND positions.symbol = ?")) {
                stmt.setInt(1, id);
                stmt.setString(2, instrumentSymbol);
            try (ResultSet rs = stmt.executeQuery()) {
                if (rs.next()) {
                    int accountId = rs.getInt("account_id");
                    String symbol = rs.getString("symbol"); 
                    int quantity = rs.getInt("quantity");
                    double averageCost = rs.getDouble("average_cost");
                    // Need to add more fields

                    holding = new Holding(accountId, symbol, quantity, averageCost);
                }
            }
        } catch (SQLException e) {
            // Handle SQLException
        }
        return holding;
    }

    @Override 
    public void addHolding(Holding holding) {
        try (Connection conn = DriverManager.getConnection(DB_URL, DB_USER, DB_PASSWORD);
                PreparedStatement stmt = conn.prepareStatement("INSERT INTO positions (account_id, symbol, quantity, average_cost) VALUES (?, ?, ?, ?)")) {
            stmt.setInt(1, holding.getAccountId());
            stmt.setString(2, holding.getUsername());
            stmt.setInt(3, holding.getQuantity());
            stmt.setInt(4, holding.getAverageCost());
            stmt.executeUpdate();
        } catch (SQLException e) {
            // Handle SQLException
        }
    }
   
}
