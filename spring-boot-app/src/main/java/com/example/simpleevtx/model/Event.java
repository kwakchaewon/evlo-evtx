package com.example.simpleevtx.model;

import com.fasterxml.jackson.annotation.JsonProperty;
import lombok.AllArgsConstructor;
import lombok.Data;
import lombok.NoArgsConstructor;

import java.time.LocalDateTime;

@Data
@NoArgsConstructor
@AllArgsConstructor
public class Event {
    @JsonProperty("eventId")
    private Integer eventId;

    @JsonProperty("level")
    private String level;

    @JsonProperty("timeCreated")
    private String timeCreated;

    @JsonProperty("provider")
    private String provider;

    @JsonProperty("computer")
    private String computer;

    @JsonProperty("channel")
    private String channel;

    @JsonProperty("message")
    private String message;

    @JsonProperty("rawXml")
    private String rawXml;
}
