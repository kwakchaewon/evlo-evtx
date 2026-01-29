package com.example.simpleevtx;

import org.springframework.boot.SpringApplication;
import org.springframework.boot.autoconfigure.SpringBootApplication;
import org.springframework.boot.context.properties.EnableConfigurationProperties;

@SpringBootApplication
@EnableConfigurationProperties
public class SimpleEvtxApplication {

    public static void main(String[] args) {
        SpringApplication.run(SimpleEvtxApplication.class, args);
    }
}
