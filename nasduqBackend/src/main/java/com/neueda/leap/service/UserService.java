package com.neueda.leap.service;

import com.neueda.leap.entity.User;
import com.neueda.leap.repo.UserRepo;
import org.springframework.stereotype.Service;

import java.util.UUID;
import java.util.stream.Stream;

@Service
public class UserService {
    private final UserRepo userRepo;

    public UserService(UserRepo userRepo) {
        this.userRepo = userRepo;
    }

    public Stream<User> getAllUsers() {
        return userRepo.findAll().stream();
    }

    public Stream<User> getUserById(UUID userId) {
        return userRepo.findById(userId).stream();
    }
}
