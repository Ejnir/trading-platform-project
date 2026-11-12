package com.neueda.leap.rest;

import com.neueda.leap.DTOs.UserCreateRequest;
import com.neueda.leap.DTOs.UserResponse;
import com.neueda.leap.entity.User;
import com.neueda.leap.repo.UserRepo;
import com.neueda.leap.service.UserService;
import jakarta.validation.Valid;
import org.springframework.web.bind.annotation.*;

import java.util.List;

@RestController
@RequestMapping("/users")
public class UserController {

    private final UserRepo userRepo;
    private final UserService userService;

    public UserController(UserRepo userRepo, UserService userService) {
        this.userRepo = userRepo;
        this.userService = userService;
    }

    @GetMapping
    public List<UserResponse> getAllUsers() {
        return userRepo.findAll().stream()
                .map(UserResponse::from)
                .toList();
    }

    @PostMapping
    public UserResponse addUser(@Valid @RequestBody UserCreateRequest request) {
        User user = userService.create(request);
        return UserResponse.from(user);
    }
}
