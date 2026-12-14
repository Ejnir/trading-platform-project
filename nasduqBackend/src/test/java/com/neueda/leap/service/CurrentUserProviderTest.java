package com.neueda.leap.service;

import com.neueda.leap.entity.User;
import com.neueda.leap.repo.UserRepo;
import org.junit.jupiter.api.AfterEach;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.junit.jupiter.params.ParameterizedTest;
import org.junit.jupiter.params.provider.NullSource;
import org.junit.jupiter.params.provider.ValueSource;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;
import org.springframework.http.HttpStatus;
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
class CurrentUserProviderTest {

    private final UUID userId = new UUID(6, 7);
    private final String signingSecret = "test-secret-test-secret-test-secret";
    private final String username = "username1";

    @Mock
    private UserRepo userRepo;

    private CurrentUserProvider provider;

    @BeforeEach
    void setUp() {
        provider = new CurrentUserProvider(userRepo, signingSecret);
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
        return token(signingSecret, "{\"alg\":\"HS256\",\"typ\":\"JWT\"}",
                "{\"sub\":\"" + username + "\",\"ver\":0,\"exp\":" + exp + "}");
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
        when(userRepo.findByUsername(username))
                .thenReturn(List.of(new User(userId, username, "pw", "email")));
        request("Bearer " + validToken());

        assertEquals(userId, provider.getCurrentUserId());
    }

    @Test
    void testNoRequestContext() {
        assertThrows(ResponseStatusException.class, () -> provider.getCurrentUserId());
    }

    @ParameterizedTest
    @NullSource
    @ValueSource(strings = {"Basic abc", "Bearer not-a-jwt"})
    void testInvalidAuthorizationHeader(String authorization) {
        request(authorization);

        assertThrows(ResponseStatusException.class, () -> provider.getCurrentUserId());
    }

    @Test
    void testWrongSignature() throws Exception {
        long exp = System.currentTimeMillis() / 1000 + 3600;
        request("Bearer " + token("another-secret-another-secret-12", "{\"alg\":\"HS256\"}",
                "{\"sub\":\"" + username + "\",\"exp\":" + exp + "}"));

        assertThrows(ResponseStatusException.class, () -> provider.getCurrentUserId());
    }

    @Test
    void testExpiredToken() throws Exception {
        long exp = System.currentTimeMillis() / 1000 - 10;
        request("Bearer " + token(signingSecret, "{\"alg\":\"HS256\"}",
                "{\"sub\":\"" + username + "\",\"exp\":" + exp + "}"));

        assertThrows(ResponseStatusException.class, () -> provider.getCurrentUserId());
    }

    @Test
    void testUnknownUser() throws Exception {
        when(userRepo.findByUsername(username)).thenReturn(List.of());
        request("Bearer " + validToken());

        assertThrows(ResponseStatusException.class, () -> provider.getCurrentUserId());
    }

    @Test
    void testRevokedSessionVersion() throws Exception {
        User user = new User(userId, username, "pw", "email");
        user.setSessionVersion(1);
        when(userRepo.findByUsername(username)).thenReturn(List.of(user));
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

    @Test
    void testNullSecretIsRejectedAtConstruction() {
        assertThrows(IllegalStateException.class, () -> new CurrentUserProvider(userRepo, null));
    }

    private void assertRejected(String authorization) {
        request(authorization);

        ResponseStatusException e = assertThrows(ResponseStatusException.class, () -> provider.getCurrentUserId());
        assertEquals(HttpStatus.UNAUTHORIZED, e.getStatusCode());
    }

    private long expiresIn(long seconds) {
        return System.currentTimeMillis() / 1000 + seconds;
    }

    private String signed(String payload) throws Exception {
        return "Bearer " + token(signingSecret, "{\"alg\":\"HS256\"}", payload);
    }

    @Test
    void testBlankBearerTokenIsRejected() {
        assertRejected("Bearer    ");
    }

    @Test
    void testBearerSchemeIsCaseInsensitive() throws Exception {
        when(userRepo.findByUsername(username)).thenReturn(List.of(new User(userId, username, "pw", "email")));

        request("bearer " + validToken());

        assertEquals(userId, provider.getCurrentUserId());
    }

    @Test
    void testTokenWithoutExpiryIsRejected() throws Exception {
        assertRejected(signed("{\"sub\":\"" + username + "\",\"ver\":0}"));
    }

    @Test
    void testTokenWithNullExpiryIsRejected() throws Exception {
        assertRejected(signed("{\"sub\":\"" + username + "\",\"ver\":0,\"exp\":null}"));
    }

    @Test
    void testTokenWithoutSubjectIsRejected() throws Exception {
        assertRejected(signed("{\"ver\":0,\"exp\":" + expiresIn(3600) + "}"));
    }

    @Test
    void testTokenWithNullSubjectIsRejected() throws Exception {
        assertRejected(signed("{\"sub\":null,\"ver\":0,\"exp\":" + expiresIn(3600) + "}"));
    }

    @Test
    void testTokenWithoutSessionVersionIsRejected() throws Exception {
        when(userRepo.findByUsername(username)).thenReturn(List.of(new User(userId, username, "pw", "email")));

        assertRejected(signed("{\"sub\":\"" + username + "\",\"exp\":" + expiresIn(3600) + "}"));
    }

    @Test
    void testCorrectlySignedTokenWithAnotherAlgorithmIsRejected() throws Exception {
        String payload = "{\"sub\":\"" + username + "\",\"ver\":0,\"exp\":" + expiresIn(3600) + "}";

        assertRejected("Bearer " + token(signingSecret, "{\"alg\":\"none\"}", payload));
    }

    @Test
    void testTokenWithUnreadableHeaderIsRejected() throws Exception {
        String payload = "{\"sub\":\"" + username + "\",\"ver\":0,\"exp\":" + expiresIn(3600) + "}";

        assertRejected("Bearer " + token(signingSecret, "not json", payload));
    }

    @Test
    void testTokenWithUndecodableSignatureIsRejected() throws Exception {
        String valid = validToken();

        assertRejected("Bearer " + valid.substring(0, valid.lastIndexOf('.') + 1) + "***");
    }

    @Test
    void testTokenWithTamperedPayloadIsRejected() throws Exception {
        String[] parts = validToken().split("\\.");
        String forged = b64("{\"sub\":\"admin\",\"ver\":0,\"exp\":" + expiresIn(3600) + "}");

        assertRejected("Bearer " + parts[0] + "." + forged + "." + parts[2]);
    }
}
