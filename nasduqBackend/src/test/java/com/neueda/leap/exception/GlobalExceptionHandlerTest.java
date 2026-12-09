package com.neueda.leap.exception;

import jakarta.validation.ConstraintViolation;
import jakarta.validation.ConstraintViolationException;
import jakarta.validation.Valid;
import jakarta.validation.Validation;
import jakarta.validation.constraints.NotBlank;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.springframework.http.HttpStatus;
import org.springframework.http.MediaType;
import org.springframework.test.web.servlet.MockMvc;
import org.springframework.test.web.servlet.setup.MockMvcBuilders;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RestController;
import org.springframework.web.server.ResponseStatusException;

import java.util.Set;

import static org.hamcrest.Matchers.containsString;
import static org.hamcrest.Matchers.matchesPattern;
import static org.hamcrest.Matchers.not;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.content;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

class GlobalExceptionHandlerTest {

    record Payload(@NotBlank String name) {
    }

    @RestController
    static class FailingController {
        @GetMapping("/constraint")
        String constraint() {
            Set<ConstraintViolation<Payload>> violations = Validation.buildDefaultValidatorFactory()
                    .getValidator().validate(new Payload(" "));
            throw new ConstraintViolationException(violations);
        }

        @GetMapping("/unexpected")
        String unexpected() {
            throw new IllegalStateException("could not run SELECT * FROM users WHERE password='hunter2'");
        }

        @GetMapping("/missing")
        String missing() {
            throw new ResponseStatusException(HttpStatus.NOT_FOUND, "nothing here");
        }

        @PostMapping("/body")
        String body(@Valid @RequestBody Payload payload) {
            return payload.name();
        }
    }

    private MockMvc mockMvc;

    @BeforeEach
    void setUp() {
        mockMvc = MockMvcBuilders.standaloneSetup(new FailingController())
                .setControllerAdvice(new GlobalExceptionHandler())
                .build();
    }

    @Test
    void testConstraintViolationsBecomeABadRequestListingEachField() throws Exception {
        mockMvc.perform(get("/constraint"))
                .andExpect(status().isBadRequest())
                .andExpect(jsonPath("$.name").value("must not be blank"));
    }

    @Test
    void testUnexpectedErrorsAreHiddenBehindAReference() throws Exception {
        mockMvc.perform(get("/unexpected"))
                .andExpect(status().isInternalServerError())
                .andExpect(jsonPath("$.message").value("An unexpected error occurred."))
                .andExpect(jsonPath("$.reference").value(matchesPattern(
                        "[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}")))
                .andExpect(content().string(not(containsString("hunter2"))))
                .andExpect(content().string(not(containsString("SELECT"))));
    }

    @Test
    void testEachFailureGetsItsOwnReference() throws Exception {
        String first = mockMvc.perform(get("/unexpected")).andReturn().getResponse().getContentAsString();
        String second = mockMvc.perform(get("/unexpected")).andReturn().getResponse().getContentAsString();

        org.junit.jupiter.api.Assertions.assertNotEquals(first, second);
    }

    @Test
    void testDeliberateStatusExceptionsAreNotTurnedIntoServerErrors() throws Exception {
        mockMvc.perform(get("/missing")).andExpect(status().isNotFound());
    }

    @Test
    void testInvalidRequestBodyIsABadRequest() throws Exception {
        mockMvc.perform(post("/body").contentType(MediaType.APPLICATION_JSON).content("{\"name\":\"\"}"))
                .andExpect(status().isBadRequest());
    }

    @Test
    void testValidRequestBodyPassesThrough() throws Exception {
        mockMvc.perform(post("/body").contentType(MediaType.APPLICATION_JSON).content("{\"name\":\"ok\"}"))
                .andExpect(status().isOk());
    }
}
