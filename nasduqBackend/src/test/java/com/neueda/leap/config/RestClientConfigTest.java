package com.neueda.leap.config;

import com.fasterxml.jackson.databind.ObjectMapper;
import org.junit.jupiter.api.Test;
import org.springframework.web.client.RestClient;

import java.time.Instant;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertNotNull;
import static org.junit.jupiter.api.Assertions.assertNotSame;
import static org.junit.jupiter.api.Assertions.assertThrows;

class RestClientConfigTest {

    private final RestClientConfig config = new RestClientConfig();

    static class Sample {
        public String name;
    }

    @Test
    void testEachBuilderIsIndependent() {
        RestClient.Builder first = config.restClientBuilder();

        assertNotNull(first);
        assertNotSame(first, config.restClientBuilder());
    }

    @Test
    void testObjectMapperIgnoresUnknownProperties() throws Exception {
        ObjectMapper mapper = config.objectMapper();

        Sample sample = mapper.readValue("{\"name\":\"AAPL\",\"unexpected\":1}", Sample.class);

        assertEquals("AAPL", sample.name);
    }

    @Test
    void testObjectMapperUnderstandsJavaTimeTypes() throws Exception {
        ObjectMapper mapper = config.objectMapper();

        assertEquals(Instant.parse("2026-12-01T10:00:00Z"),
                mapper.readValue("\"2026-12-01T10:00:00Z\"", Instant.class));
    }

    @Test
    void testObjectMapperStillRejectsMalformedJson() {
        ObjectMapper mapper = config.objectMapper();

        assertThrows(com.fasterxml.jackson.core.JsonProcessingException.class,
                () -> mapper.readValue("{not json", Sample.class));
    }
}
