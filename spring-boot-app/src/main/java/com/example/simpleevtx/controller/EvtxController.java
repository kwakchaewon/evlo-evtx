package com.example.simpleevtx.controller;

import com.example.simpleevtx.model.Event;
import com.example.simpleevtx.service.EvtxParserService;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.http.MediaType;
import org.springframework.http.ResponseEntity;
import org.springframework.http.codec.multipart.FilePart;
import org.springframework.web.bind.annotation.*;
import reactor.core.publisher.Mono;

import java.util.List;

@Slf4j
@RestController
@RequestMapping("/api/evtx")
@RequiredArgsConstructor
public class EvtxController {

    private final EvtxParserService evtxParserService;

    /**
     * EVTX 파일 업로드 및 파싱
     */
    @PostMapping(value = "/parse", consumes = MediaType.MULTIPART_FORM_DATA_VALUE)
    public Mono<ResponseEntity<List<Event>>> parseEvtxFile(
            @RequestPart("file") FilePart file,
            @RequestParam(required = false) Integer maxEvents,
            @RequestParam(required = false) Integer offset) {
        
        log.info("EVTX 파싱 요청 수신: filename={}, maxEvents={}, offset={}", 
                file.filename(), maxEvents, offset);

        return evtxParserService.parseEvtxFile(file, maxEvents, offset)
                .map(ResponseEntity::ok)
                .onErrorResume(error -> {
                    log.error("EVTX 파싱 실패", error);
                    return Mono.just(ResponseEntity.internalServerError().build());
                });
    }

    /**
     * 파일 경로를 사용한 EVTX 파싱
     */
    @PostMapping("/parse-by-path")
    public Mono<ResponseEntity<List<Event>>> parseEvtxByPath(
            @RequestParam String filePath,
            @RequestParam(required = false) Integer maxEvents,
            @RequestParam(required = false) Integer offset) {
        
        log.info("EVTX 파싱 요청 수신 (경로): filePath={}, maxEvents={}, offset={}", 
                filePath, maxEvents, offset);

        return evtxParserService.parseEvtxByPath(filePath, maxEvents, offset)
                .map(ResponseEntity::ok)
                .onErrorResume(error -> {
                    log.error("EVTX 파싱 실패", error);
                    return Mono.just(ResponseEntity.internalServerError().build());
                });
    }
}
