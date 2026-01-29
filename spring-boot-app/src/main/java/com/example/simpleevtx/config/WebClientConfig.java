package com.example.simpleevtx.config;

import lombok.RequiredArgsConstructor;
import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;
import org.springframework.web.reactive.function.client.WebClient;

@Configuration
@RequiredArgsConstructor
public class WebClientConfig {

    private final EvtxServiceProperties properties;

    @Bean(name = "evtxWebClient")
    public WebClient evtxWebClient() {
        return WebClient.builder()
                .baseUrl(properties.getUrl())
                .codecs(configurer -> configurer.defaultCodecs().maxInMemorySize(100 * 1024 * 1024)) // 100MB
                .build();
    }
}
