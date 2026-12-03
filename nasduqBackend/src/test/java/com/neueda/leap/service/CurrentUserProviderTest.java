package com.neueda.leap.service;

import com.neueda.leap.entity.User;
import com.neueda.leap.repo.UserRepo;
import org.junit.jupiter.api.AfterEach;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;
import org.springframework.mock.web.MockHttpServletRequest;
import org.springframework.web.context.request.RequestContextHolder;
import org.springframework.web.context.request.ServletRequestAttributes;
import org.springframework.web.server.ResponseStatusException;

import javax.crypto.Mac;
import javax.crypto.spec.SecretKeySpec;
import java.nio.charset.StandardCharsets;
import java.util.Base64;
import java.util.List;
import java.util.UUID;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertThrows;
import static org.mockito.Mockito.when;

@ExtendWith(MockitoExtension.class)
public class CurrentUserProviderTest {

    private final UUID USER = new UUID(6, 7);
    private final String SECRET = "test-secret-test-secret-test-secret";
    private final String USERNAME = "username1";

    @Mock
    private UserRepo userRepo;

    private CurrentUserProvider provider;

    @BeforeEach
    void setUp() {
        provider = new CurrentUserProvider(userRepo, SECRET);
    }

    @AfterEach
    void tearDown() {
        RequestContextHolder.resetRequestAttributes();
    }

    private String b64(String json) {
        return Base64.getUrlEncoder().withoutPadding().encodeToString(json.getBytes(StandardCharsets.UTF_8));
    }

    private String token(String secret, String header, String payload) throws Exception {
        String unsigned = b64(header) + "." + b64(payload);
        Mac mac = Mac.getInstance("HmacSHA256");
        mac.init(new SecretKeySpec(secret.getBytes(StandardCharsets.UTF_8), "HmacSHA256"));
        String signature = Base64.getUrlEncoder().withoutPadding()
                .encodeToString(mac.doFinal(unsigned.getBytes(StandardCharsets.US_ASCII)));
        return unsigned + "." + signature;
    }

    private String validToken() throws Exception {
        long exp = System.currentTimeMillis() / 1000 + 3600;
        return token(SECRET, "{\"alg\":\"HS256\",\"typ\":\"JWT\"}",
                "{\"sub\":\"" + USERNAME + "\",\"ver\":0,\"exp\":" + exp + "}");
    }

    private void request(String authorization) {
        MockHttpServletRequest request = new MockHttpServletRequest();
        if (authorization != null) {
            request.addHeader("Authorization", authorization);
        }
        RequestContextHolder.setRequestAttributes(new ServletRequestAttributes(request));
    }

    @Test
    void testGetCurrentUserId() throws Exception {
        when(userRepo.findByUsername(USERNAME))
                .thenReturn(List.of(new User(USER, USERNAME, "pw", "email")));
        request("Bearer " + validToken());

        assertEquals(USER, provider.getCurrentUserId());
    }

    @Test
    void testNoRequestContext() {
        assertThrows(ResponseStatusException.class, () -> provider.getCurrentUserId());
    }

    @Test
    void testMissingHeader() {
        request(null);

        assertThrows(ResponseStatusException.class, () -> provider.getCurrentUserId());
    }

    @Test
    void testNonBearerHeader() {
        request("Basic abc");

        assertThrows(ResponseStatusException.class, () -> provider.getCurrentUserId());
    }

    @Test
    void testMalformedToken() {
        request("Bearer not-a-jwt");

        assertThrows(ResponseStatusException.class, () -> provider.getCurrentUserId());
    }

    @Test
    void testWrongSignature() throws Exception {
        long exp = System.currentTimeMillis() / 1000 + 3600;
        request("Bearer " + token("another-secret-another-secret-12", "{\"alg\":\"HS256\"}",
                "{\"sub\":\"" + USERNAME + "\",\"exp\":" + exp + "}"));

        assertThrows(ResponseStatusException.class, () -> provider.getCurrentUserId());
    }

    @Test
    void testExpiredToken() throws Exception {
        long exp = System.currentTimeMillis() / 1000 - 10;
        request("Bearer " + token(SECRET, "{\"alg\":\"HS256\"}",
                "{\"sub\":\"" + USERNAME + "\",\"exp\":" + exp + "}"));

        assertThrows(ResponseStatusException.class, () -> provider.getCurrentUserId());
    }

    @Test
    void testUnknownUser() throws Exception {
        when(userRepo.findByUsername(USERNAME)).thenReturn(List.of());
        request("Bearer " + validToken());

        assertThrows(ResponseStatusException.class, () -> provider.getCurrentUserId());
    }

    @Test
    void testRevokedSessionVersion() throws Exception {
        User user = new User(USER, USERNAME, "pw", "email");
        user.setSessionVersion(1);
        when(userRepo.findByUsername(USERNAME)).thenReturn(List.of(user));
        request("Bearer " + validToken());

        assertThrows(ResponseStatusException.class, () -> provider.getCurrentUserId());
    }

    @Test
    void testBlankSecretIsRejectedAtConstruction() {
        assertThrows(IllegalStateException.class, () -> new CurrentUserProvider(userRepo, ""));
        assertThrows(IllegalStateException.class, () -> new CurrentUserProvider(userRepo, "                                "));
    }

    @Test
    void testShortSecretIsRejectedAtConstruction() {
        assertThrows(IllegalStateException.class, () -> new CurrentUserProvider(userRepo, "short-secret"));
    }
}
