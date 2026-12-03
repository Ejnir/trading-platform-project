package com.neueda.leap.service;

import com.neueda.leap.entity.User;
import com.neueda.leap.repo.UserRepo;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;

import java.util.List;
import java.util.Optional;
import java.util.UUID;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertTrue;
import static org.mockito.Mockito.when;

@ExtendWith(MockitoExtension.class)
class UserServiceTest {

    private final UUID userId = new UUID(6, 7);
    private final UUID wrongUserId = new UUID(67, 7);

    @Mock
    private UserRepo userRepo;

    private User user;
    private UserService userService;

    @BeforeEach
    void setUp() {
        user = new User(userId, "username", "pw", "email");
        userService = new UserService(userRepo);
    }

    @Test
    void testGetAllUsers() {
        when(userRepo.findAll()).thenReturn(List.of(user));

        assertEquals(List.of(user), userService.getAllUsers().toList());
    }

    @Test
    void testGetUserById() {
        when(userRepo.findById(userId)).thenReturn(Optional.of(user));

        assertEquals(List.of(user), userService.getUserById(userId).toList());
        assertTrue(userService.getUserById(wrongUserId).toList().isEmpty());
    }
}
