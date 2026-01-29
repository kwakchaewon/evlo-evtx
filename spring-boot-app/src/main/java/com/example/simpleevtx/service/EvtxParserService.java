package com.example.simpleevtx.service;

import com.example.simpleevtx.config.EvtxServiceProperties;
import com.example.simpleevtx.model.Event;
import com.example.simpleevtx.model.ParseResponse;
import com.fasterxml.jackson.databind.ObjectMapper;
import io.github.resilience4j.circuitbreaker.annotation.CircuitBreaker;
import io.github.resilience4j.retry.annotation.Retry;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.core.io.FileSystemResource;
import org.springframework.http.MediaType;
import org.springframework.http.codec.multipart.FilePart;
import org.springframework.stereotype.Service;
import org.springframework.util.LinkedMultiValueMap;
import org.springframework.util.MultiValueMap;
import org.springframework.web.reactive.function.BodyInserters;
import org.springframework.web.reactive.function.client.WebClient;
import org.springframework.web.reactive.function.client.WebClientResponseException;
import reactor.core.publisher.Mono;
import reactor.util.retry.RetrySpec;

import java.io.File;
import java.io.IOException;
import java.nio.file.Files;
import java.nio.file.Path;
import java.time.Duration;
import java.util.Collections;
import java.util.List;

@Slf4j
@Service
@RequiredArgsConstructor
public class EvtxParserService {

    @org.springframework.beans.factory.annotation.Qualifier("evtxWebClient")
    private final WebClient webClient;
    private final EvtxServiceProperties properties;
    private final ObjectMapper objectMapper;

    /**
     * EVTX 파일을 파싱하여 이벤트 리스트를 반환
     * 
     * @param filePart 업로드된 파일
     * @param maxEvents 최대 이벤트 수 (선택)
     * @param offset 오프셋 (선택)
     * @return 파싱된 이벤트 리스트
     */
    @CircuitBreaker(name = "evtxParser", fallbackMethod = "fallbackParse")
    @Retry(name = "evtxParser")
    public Mono<List<Event>> parseEvtxFile(FilePart filePart, Integer maxEvents, Integer offset) {
        log.info("EVTX 파일 파싱 시작: filename={}, maxEvents={}, offset={}", 
                filePart.filename(), maxEvents, offset);

        // 임시 파일로 저장
        try {
            Path tempFile = Files.createTempFile("evtx_", ".evtx");
            final Path pathForLambda = tempFile;

            // 파일 내용을 임시 파일에 저장
            return filePart.transferTo(tempFile)
                    .then(Mono.fromCallable(() -> {
                        // 멀티파트 요청 생성
                        MultiValueMap<String, Object> body = new LinkedMultiValueMap<>();
                        body.add("file", new FileSystemResource(pathForLambda.toFile()));

                        int maxAttempts = properties.getRetry().getMaxAttempts();
                        long waitMs = properties.getRetry().getWaitDuration();

                        // WebClient로 파싱 서비스 호출
                        return webClient.post()
                                .uri(uriBuilder -> {
                                    uriBuilder.path("/parse");
                                    if (maxEvents != null) {
                                        uriBuilder.queryParam("maxEvents", maxEvents);
                                    }
                                    if (offset != null) {
                                        uriBuilder.queryParam("offset", offset);
                                    }
                                    return uriBuilder.build();
                                })
                                .contentType(MediaType.MULTIPART_FORM_DATA)
                                .body(BodyInserters.fromMultipartData(body))
                                .retrieve()
                                .bodyToMono(ParseResponse.class)
                                .timeout(Duration.ofMillis(properties.getTimeoutMs()))
                                .retryWhen(RetrySpec.backoff(maxAttempts, Duration.ofMillis(waitMs))
                                        .filter(throwable ->
                                                throwable instanceof WebClientResponseException &&
                                                ((WebClientResponseException) throwable).getStatusCode().is5xxServerError()
                                        ))
                                .block(); // 동기적으로 처리
                    }))
                    .map(ParseResponse::getEvents)
                    .doFinally(signalType -> {
                        try {
                            Files.deleteIfExists(pathForLambda);
                            log.debug("임시 파일 삭제 완료: {}", pathForLambda);
                        } catch (IOException e) {
                            log.warn("임시 파일 삭제 실패: {}", pathForLambda, e);
                        }
                    })
                    .onErrorMap(this::handleError);

        } catch (IOException e) {
            log.error("임시 파일 생성 실패", e);
            return Mono.error(new RuntimeException("임시 파일 생성 실패: " + e.getMessage(), e));
        }
    }

    /**
     * 파일 경로를 사용하여 EVTX 파일 파싱
     * 
     * @param filePath 공유 볼륨의 파일 경로
     * @param maxEvents 최대 이벤트 수 (선택)
     * @param offset 오프셋 (선택)
     * @return 파싱된 이벤트 리스트
     */
    @CircuitBreaker(name = "evtxParser", fallbackMethod = "fallbackParseByPath")
    @Retry(name = "evtxParser")
    public Mono<List<Event>> parseEvtxByPath(String filePath, Integer maxEvents, Integer offset) {
        log.info("EVTX 파일 경로로 파싱 시작: filePath={}, maxEvents={}, offset={}", 
                filePath, maxEvents, offset);

        return webClient.post()
                .uri(uriBuilder -> {
                    uriBuilder.path("/parse")
                            .queryParam("filePath", filePath);
                    if (maxEvents != null) {
                        uriBuilder.queryParam("maxEvents", maxEvents);
                    }
                    if (offset != null) {
                        uriBuilder.queryParam("offset", offset);
                    }
                    return uriBuilder.build();
                })
                .retrieve()
                .bodyToMono(ParseResponse.class)
                .timeout(Duration.ofMillis(properties.getTimeoutMs()))
                .retryWhen(RetrySpec.backoff(
                        properties.getRetry().getMaxAttempts(),
                        Duration.ofMillis(properties.getRetry().getWaitDuration())
                ).filter(throwable -> 
                    throwable instanceof WebClientResponseException &&
                    ((WebClientResponseException) throwable).getStatusCode().is5xxServerError()
                ))
                .map(ParseResponse::getEvents)
                .onErrorMap(this::handleError);
    }

    /**
     * Circuit Breaker Fallback - 파일 업로드 방식
     */
    private Mono<List<Event>> fallbackParse(FilePart filePart, Integer maxEvents, Integer offset, Exception e) {
        log.error("EVTX 파싱 실패 (Circuit Breaker 활성화), fallback 실행: {}", e.getMessage());
        return Mono.just(Collections.emptyList());
    }

    /**
     * Circuit Breaker Fallback - 파일 경로 방식
     */
    private Mono<List<Event>> fallbackParseByPath(String filePath, Integer maxEvents, Integer offset, Exception e) {
        log.error("EVTX 파싱 실패 (Circuit Breaker 활성화), fallback 실행: filePath={}, error={}", 
                filePath, e.getMessage());
        return Mono.just(Collections.emptyList());
    }

    /**
     * 에러 처리 및 변환
     */
    private Throwable handleError(Throwable throwable) {
        if (throwable instanceof WebClientResponseException) {
            WebClientResponseException ex = (WebClientResponseException) throwable;
            log.error("EVTX 파싱 서비스 호출 실패: status={}, body={}", 
                    ex.getStatusCode(), ex.getResponseBodyAsString());
            return new RuntimeException(
                    String.format("EVTX 파싱 서비스 오류 (HTTP %s): %s", 
                            ex.getStatusCode(), ex.getResponseBodyAsString()), 
                    ex);
        }
        if (throwable instanceof java.util.concurrent.TimeoutException) {
            log.error("EVTX 파싱 서비스 타임아웃");
            return new RuntimeException("EVTX 파싱 서비스 응답 타임아웃", throwable);
        }
        return throwable;
    }
}
