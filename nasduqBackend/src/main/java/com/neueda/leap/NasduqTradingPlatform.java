package com.neueda.leap;

import org.springframework.boot.SpringApplication;
import org.springframework.boot.autoconfigure.SpringBootApplication;
import org.springframework.scheduling.annotation.EnableScheduling;

@EnableScheduling
@SpringBootApplication
public class NasduqTradingPlatform {
    public static void main(String[] args) {
        SpringApplication.run(NasduqTradingPlatform.class, args);
    }
}
