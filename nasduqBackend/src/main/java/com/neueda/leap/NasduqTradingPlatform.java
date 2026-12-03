package com.neueda.leap;

import org.springframework.boot.SpringApplication;
import org.springframework.boot.autoconfigure.SpringBootApplication;
import org.springframework.scheduling.annotation.EnableScheduling;

@EnableScheduling
@SpringBootApplication
public class NasduqTradingPlatform {
    public static void main(String[] args) {
        System.out.println("Hello world from Team rm rf's trading platform, NasDuq!");
        SpringApplication.run(NasduqTradingPlatform.class, args);
    }
}
