package com.neueda.leap.rest;

import com.neueda.leap.entity.User;
import com.neueda.leap.service.CurrentUserProvider;
import com.neueda.leap.service.UserService;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.webmvc.test.autoconfigure.WebMvcTest;
import org.springframework.http.HttpStatus;
import org.springframework.test.context.bean.override.mockito.MockitoBean;
import org.springframework.test.web.servlet.MockMvc;
import org.springframework.web.server.ResponseStatusException;

import java.util.UUID;
import java.util.stream.Stream;

import static org.mockito.Mockito.when;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

@WebMvcTest(UserController.class)
class UserControllerTest {

    private final UUID user = new UUID(6, 7);

    @Autowired
    private MockMvc mockMvc;
    @MockitoBean
    private UserService userService;
    @MockitoBean
    private CurrentUserProvider currentUserProvider;

    @Test
    void testGetCurrentUser() throws Exception {
        when(currentUserProvider.getCurrentUserId()).thenReturn(user);
        when(userService.getUserById(user)).thenReturn(Stream.of(new User(user, "username", "pw", "a@b.com")));

        mockMvc.perform(get("/users"))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.length()").value(1))
                .andExpect(jsonPath("$[0].username").value("username"))
                .andExpect(jsonPath("$[0].email").value("a@b.com"))
                .andExpect(jsonPath("$[0].hashedPassword").doesNotExist());
    }

    @Test
    void testUnauthorized() throws Exception {
        when(currentUserProvider.getCurrentUserId())
                .thenThrow(new ResponseStatusException(HttpStatus.UNAUTHORIZED));

        mockMvc.perform(get("/users")).andExpect(status().isUnauthorized());
    }
}
