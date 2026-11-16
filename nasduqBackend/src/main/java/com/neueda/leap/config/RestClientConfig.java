package com.neueda.leap.config;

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
}
