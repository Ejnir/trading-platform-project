package com.neueda.leap.DAOs;
import java.util.List;
import java.sql.Connection;
import java.sql.DriverManager;
import java.sql.PreparedStatement;
import java.sql.ResultSet;
import java.sql.SQLException;


public class UserDAOImpl implements UserDAO {
    private static final String DB_URL = "";
    private static final String DB_USER = "";
    private static final String DB_PASSWORD = "";

    // Need to update to reflect change sin db-schema.sql
    @Override
    public List<User> getAllUsers() {
        List<User> users = new ArrayList<>();
        try (Connection conn = DriverManager.getConnection(DB_URL, DB_USER, DB_PASSWORD);
            PreparedStatement stmt = conn.prepareStatement("SELECT * FROM users");
            ResultSet rs = stmt.executeQuery()) {
                while (rs.next()) {
                    int userId = rs.getInt("user_id");
                    String full_name = rs.getString("full_name"); // Double check if field is 'full_name'
                    String username = rs.getString("username");
                    // Need to add more fields

                    User user = new User(userId, full_name, username);
                    users.add(user);
                }
            } catch (SQLException e) {
                // Handle SQLException 
            }
            return users;
    }

    @Override 
    public User getUserById(int id) {
        User user = null;
         try (Connection conn = DriverManager.getConnection(DB_URL, DB_USER, DB_PASSWORD);
            PreparedStatement stmt = conn.prepareStatement("SELECT * FROM users WHERE users.user_id = ?")) {
                stmt.setInt(1, id);
            try (ResultSet rs = stmt.executeQuery()) {
                if (rs.next()) {
                    String full_name = rs.getString("full_name");
                    String username = rs.getString("username");
                    // Add more fields 
                    
                    user = new User(id, full_name, username);
                }
            }
        } catch (SQLException e) {
            // Handle SQLException
        }
        return user;
    }

    @Override 
    public void addUser(User user) {
        try (Connection conn = DriverManager.getConnection(DB_URL, DB_USER, DB_PASSWORD);
                PreparedStatement stmt = conn.prepareStatement("INSERT INTO users (first_name, username) VALUES (?, ?)")) {
            stmt.setString(1, user.getName());
            stmt.setString(2, user.getUsername());
            stmt.executeUpdate();
        } catch (SQLException e) {
            // Handle SQLException
        }
    }


    @Override
    public void updateUser(User user) {
        try (Connection conn = DriverManager.getConnection(DB_URL, DB_USER, DB_PASSWORD);
                PreparedStatement stmt = conn.prepareStatement("UPDATE users SET first_name = ?, username = ? WHERE user_id = ?")) {
            stmt.setString(1, user.getName());
            stmt.setString(2, user.getUsername());
            stmt.setInt(3, user.getId());
            stmt.executeUpdate();
            } catch (SQLException e) {
                // Handle SQLException 
            }
    }

    @Override 
    public void deleteUser(int id) {
        try (Connection conn = DriverManager.getConnection(DB_URL, DB_USER, DB_PASSWORD);
                PreparedStatement stmt = conn.prepareStatement("DELETE * FROM users WHERE user_id = ?")) {
            stmt.setInt(1, id);
            stmt.executeUpdate();
        } catch (SQLException e) {
            // Handle SQL Exception
        }
    }
   
}
