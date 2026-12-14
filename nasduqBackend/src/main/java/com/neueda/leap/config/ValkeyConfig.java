package com.neueda.leap.config;

import java.util.concurrent.ExecutionException;

import org.springframework.beans.factory.annotation.Value;
import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;

import glide.api.GlideClient;
import glide.api.models.configuration.GlideClientConfiguration;
import glide.api.models.configuration.NodeAddress;
import glide.api.models.configuration.ServerCredentials;

@Configuration
public class ValkeyConfig {

    @Bean(destroyMethod = "close")
    public GlideClient glideClient(
            @Value("${valkey.host:localhost}") String host,
            @Value("${valkey.port:6379}") int port,
            @Value("${valkey.password:}") String password) throws ExecutionException, InterruptedException {
        if (password == null || password.isBlank()) {
            throw new IllegalStateException("VALKEY_PASSWORD must be set and non-blank");
        }
        GlideClientConfiguration config = GlideClientConfiguration.builder()
                .address(NodeAddress.builder().host(host).port(port).build())
                .credentials(ServerCredentials.builder().password(password).build())
                .build();
        return GlideClient.createClient(config).get();
    }
}
