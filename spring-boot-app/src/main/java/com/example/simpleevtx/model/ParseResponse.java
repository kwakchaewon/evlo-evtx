package com.example.simpleevtx.model;

import com.fasterxml.jackson.annotation.JsonProperty;
import lombok.AllArgsConstructor;
import lombok.Data;
import lombok.NoArgsConstructor;

import java.util.List;

@Data
@NoArgsConstructor
@AllArgsConstructor
public class ParseResponse {
    @JsonProperty("events")
    private List<Event> events;

    @JsonProperty("count")
    private Integer count;

    @JsonProperty("totalCount")
    private Integer totalCount;
}
