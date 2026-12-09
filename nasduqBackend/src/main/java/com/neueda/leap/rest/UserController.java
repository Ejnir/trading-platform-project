package com.neueda.leap.rest;

import com.neueda.leap.dtos.UserResponse;
import com.neueda.leap.service.CurrentUserProvider;
import com.neueda.leap.service.UserService;
import lombok.AllArgsConstructor;
import org.springframework.web.bind.annotation.*;

import java.util.List;

@RestController
@RequestMapping("/users")
@AllArgsConstructor
public class UserController {

    private final UserService userService;
    private final CurrentUserProvider currentUserProvider;

    @GetMapping
    public List<UserResponse> getAllUsers() {
        return userService.getUserById(currentUserProvider.getCurrentUserId())
                .map(UserResponse::from)
                .toList();
    }
}
