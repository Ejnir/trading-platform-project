package com.neueda.leap.repo;

import com.neueda.leap.entity.User;
import org.springframework.data.jpa.repository.JpaRepository;
import java.util.List;

import java.util.UUID;

public interface UserRepo extends JpaRepository<User, UUID> {
    List<User> findByUserId(UUID userId);
    List<User> findByUsername(String username);
}
