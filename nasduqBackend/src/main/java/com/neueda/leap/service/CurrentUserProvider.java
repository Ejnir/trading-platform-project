package com.neueda.leap.service;

import com.fasterxml.jackson.databind.JsonNode;
import com.fasterxml.jackson.databind.ObjectMapper;
import com.neueda.leap.entity.User;
import com.neueda.leap.repo.UserRepo;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.http.HttpStatus;
import org.springframework.stereotype.Component;
import org.springframework.web.context.request.RequestContextHolder;
import org.springframework.web.context.request.ServletRequestAttributes;
import org.springframework.web.server.ResponseStatusException;

import javax.crypto.Mac;
import javax.crypto.spec.SecretKeySpec;
import java.nio.charset.StandardCharsets;
import java.security.GeneralSecurityException;
import java.security.MessageDigest;
import java.util.Base64;
import java.util.UUID;

/**
 * Resolves the logged-in user from the HS256 bearer JWT issued by the auth service
 * (shared secret in jwt.secret, subject = username).
 */
@Component
public class CurrentUserProvider {
    private static final String BEARER = "Bearer ";

    private final UserRepo userRepo;
    private final ObjectMapper objectMapper = new ObjectMapper();
    private final String secret;

    public CurrentUserProvider(UserRepo userRepo, @Value("${jwt.secret}") String secret) {
        if (secret == null || secret.isBlank() || secret.getBytes(StandardCharsets.UTF_8).length < 32) {
            throw new IllegalStateException("JWT_SECRET must be set and contain at least 32 bytes");
        }
        this.userRepo = userRepo;
        this.secret = secret;
    }

    public UUID getCurrentUserId() {
        if (!(RequestContextHolder.getRequestAttributes() instanceof ServletRequestAttributes attrs)) {
            throw unauthorized();
        }
        String header = attrs.getRequest().getHeader("Authorization");
        if (header == null || !header.regionMatches(true, 0, BEARER, 0, BEARER.length())) {
            throw unauthorized();
        }
        String token = header.substring(BEARER.length()).trim();
        if (token.isBlank()) throw unauthorized();
        String username = verifyAndGetSubject(token);
        JsonNode payload = decodePayload(token.split("\\.")[1]);
        int tokenVersion = payload.path("ver").asInt(-1);
        User user = userRepo.findByUsername(username).stream()
                .findFirst()
            .orElseThrow(CurrentUserProvider::unauthorized);
        if (tokenVersion < 0 || tokenVersion != user.getSessionVersion()) {
            throw unauthorized();
        }
        return user.getUserId();
    }

    private String verifyAndGetSubject(String token) {
        if (secret.isBlank()) {
            throw unauthorized();
        }
        String[] parts = token.split("\\.");
        if (parts.length != 3) {
            throw unauthorized();
        }
        try {
            Mac mac = Mac.getInstance("HmacSHA256");
            mac.init(new SecretKeySpec(secret.getBytes(StandardCharsets.UTF_8), "HmacSHA256"));
            byte[] expected = mac.doFinal((parts[0] + "." + parts[1]).getBytes(StandardCharsets.US_ASCII));
            byte[] actual = Base64.getUrlDecoder().decode(parts[2]);
            JsonNode headerJson = objectMapper.readTree(Base64.getUrlDecoder().decode(parts[0]));
            if (!"HS256".equals(headerJson.path("alg").asText()) || !MessageDigest.isEqual(expected, actual)) {
                throw unauthorized();
            }
            JsonNode payload = decodePayload(parts[1]);
            if (!payload.hasNonNull("exp") || payload.get("exp").asLong() <= System.currentTimeMillis() / 1000
                    || !payload.hasNonNull("sub")) {
                throw unauthorized();
            }
            return payload.get("sub").asText();
        } catch (GeneralSecurityException | IllegalArgumentException | java.io.IOException e) {
            throw unauthorized();
        }
    }

    private JsonNode decodePayload(String token) {
        try {
            return objectMapper.readTree(Base64.getUrlDecoder().decode(token));
        } catch (java.io.IOException | IllegalArgumentException e) {
            throw unauthorized();
        }
    }

    private static ResponseStatusException unauthorized() {
        return new ResponseStatusException(HttpStatus.UNAUTHORIZED, "Invalid or missing access token");
    }
}
