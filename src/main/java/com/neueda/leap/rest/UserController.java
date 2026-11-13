package com.neueda.leap.rest;

import com.neueda.leap.DTOs.UserCreateRequest;
import com.neueda.leap.DTOs.UserResponse;
import com.neueda.leap.entity.User;
import com.neueda.leap.repo.UserRepo;
import com.neueda.leap.service.UserService;
import jakarta.validation.Valid;
import lombok.AllArgsConstructor;
import org.springframework.web.bind.annotation.*;

import java.util.List;

@RestController
@RequestMapping("/users")
@AllArgsConstructor
public class UserController {

    private final UserService userService;

    @GetMapping
    public List<UserResponse> getAllUsers() {
        return userService.getAllUsers()
                .map(UserResponse::from)
                .toList();
    }

    @PostMapping
    public UserResponse addUser(@Valid @RequestBody UserCreateRequest request) {
        User user = userService.create(request);
        return UserResponse.from(user);
    }
}
