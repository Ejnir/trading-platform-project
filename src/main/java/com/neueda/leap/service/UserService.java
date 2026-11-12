package com.neueda.leap.service;

import com.neueda.leap.DTOs.UserCreateRequest;
import com.neueda.leap.entity.User;
import com.neueda.leap.repo.UserRepo;
import org.springframework.security.crypto.password.PasswordEncoder;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

@Service
public class UserService {
    private final UserRepo userRepo;
    private final PasswordEncoder passwordEncoder;

    public UserService(UserRepo userRepo, PasswordEncoder passwordEncoder) {
        this.userRepo = userRepo;
        this.passwordEncoder = passwordEncoder;
    }

    @Transactional
    public User create(UserCreateRequest request) {
        User user = new User(null, request.username(),
                passwordEncoder.encode(request.password()), request.email());
        return userRepo.save(user);
    }
}
