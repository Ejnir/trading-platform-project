package com.neueda.leap.service;

import org.springframework.http.HttpStatus;
import org.springframework.stereotype.Component;
import org.springframework.web.context.request.RequestContextHolder;
import org.springframework.web.context.request.ServletRequestAttributes;
import org.springframework.web.server.ResponseStatusException;

import java.util.UUID;

/**
 * Temporary stand-in for real authentication: the "logged in" user is taken from the
 * X-User-Id header. Replace the body of {@link #getCurrentUserId()} when real auth is added.
 */
@Component
public class CurrentUserProvider {
    public static final String HEADER = "X-User-Id";

    public UUID getCurrentUserId() {
        if (!(RequestContextHolder.getRequestAttributes() instanceof ServletRequestAttributes attrs)) {
            throw new ResponseStatusException(HttpStatus.UNAUTHORIZED, "No current user");
        }
        String value = attrs.getRequest().getHeader(HEADER);
        if (value == null || value.isBlank()) {
            throw new ResponseStatusException(HttpStatus.UNAUTHORIZED, HEADER + " header is required");
        }
        try {
            return UUID.fromString(value.trim());
        } catch (IllegalArgumentException e) {
            throw new ResponseStatusException(HttpStatus.UNAUTHORIZED, "Invalid " + HEADER + " header");
        }
    }
}
