package com.neueda.leap.config;

import com.fasterxml.jackson.databind.DeserializationFeature;
import com.fasterxml.jackson.databind.ObjectMapper;
import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;
import org.springframework.web.client.RestClient;

@Configuration
public class RestClientConfig {

    // Boot 4 no longer auto-configures RestClient.Builder with only the webmvc starter.
    @Bean
    public RestClient.Builder restClientBuilder() {
        return RestClient.builder();
    }

    // Boot 4 auto-configures Jackson 3 only; PriceService uses the Jackson 2 ObjectMapper.
    @Bean
    public ObjectMapper objectMapper() {
        return new ObjectMapper().findAndRegisterModules()
                .configure(DeserializationFeature.FAIL_ON_UNKNOWN_PROPERTIES, false);
    }
}
