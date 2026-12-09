package com.neueda.leap;

import org.junit.jupiter.api.Test;
import org.springframework.boot.autoconfigure.SpringBootApplication;
import org.springframework.scheduling.annotation.EnableScheduling;

import static org.junit.jupiter.api.Assertions.assertTrue;

class NasduqTradingPlatformTest {

    // The order processor only runs if scheduling is switched on here.
    @Test
    void testSchedulingIsEnabled() {
        assertTrue(NasduqTradingPlatform.class.isAnnotationPresent(EnableScheduling.class));
    }

    @Test
    void testIsTheSpringBootEntryPoint() {
        assertTrue(NasduqTradingPlatform.class.isAnnotationPresent(SpringBootApplication.class));
    }
}
