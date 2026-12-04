package com.neueda.leap.config;

import org.junit.jupiter.api.Test;
import org.junit.jupiter.params.ParameterizedTest;
import org.junit.jupiter.params.provider.NullAndEmptySource;
import org.junit.jupiter.params.provider.ValueSource;

import java.util.concurrent.ExecutionException;

import static org.junit.jupiter.api.Assertions.assertThrows;
import static org.junit.jupiter.api.Assertions.assertTrue;

class ValkeyConfigTest {

    private final ValkeyConfig config = new ValkeyConfig();

    @ParameterizedTest
    @NullAndEmptySource
    @ValueSource(strings = {"   "})
    void testBlankPasswordIsRejectedBeforeConnecting(String password) {
        IllegalStateException e = assertThrows(IllegalStateException.class,
                () -> config.glideClient("localhost", 6379, password));

        assertTrue(e.getMessage().contains("VALKEY_PASSWORD"));
    }

    @Test
    void testUnreachableServerFailsInsteadOfReturningAClient() {
        assertThrows(ExecutionException.class, () -> config.glideClient("127.0.0.1", 1, "password"));
    }
}
