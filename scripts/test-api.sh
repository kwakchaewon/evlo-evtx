#!/bin/bash

# EVTX 파싱 서비스 테스트 스크립트

BASE_URL=${1:-"http://localhost:8080"}
EVTX_SERVICE_URL=${2:-"http://localhost:8081"}

echo "=== EVTX 파싱 시스템 테스트 ==="
echo "Spring Boot URL: $BASE_URL"
echo "Python Service URL: $EVTX_SERVICE_URL"
echo ""

# 1. Python 서비스 헬스체크
echo "1. Python EVTX 서비스 헬스체크..."
curl -s "$EVTX_SERVICE_URL/healthz" | jq .
echo ""

# 2. Spring Boot 애플리케이션 헬스체크 (존재한다면)
echo "2. Spring Boot 애플리케이션 확인..."
curl -s "$BASE_URL/actuator/health" | jq . 2>/dev/null || echo "Health endpoint not available"
echo ""

# 3. EVTX 파일 파싱 테스트 (파일이 있는 경우)
if [ -f "sample.evtx" ]; then
    echo "3. EVTX 파일 파싱 테스트 (파일 업로드)..."
    curl -X POST "$BASE_URL/api/evtx/parse?maxEvents=10" \
        -F "file=@sample.evtx" \
        -H "Accept: application/json" | jq .
    echo ""
else
    echo "3. 샘플 EVTX 파일이 없어 파싱 테스트를 건너뜁니다."
    echo "   sample.evtx 파일을 준비하세요."
    echo ""
fi

# 4. Python 서비스 직접 호출 테스트
if [ -f "sample.evtx" ]; then
    echo "4. Python 서비스 직접 호출 테스트..."
    curl -X POST "$EVTX_SERVICE_URL/parse?maxEvents=5" \
        -F "file=@sample.evtx" \
        -H "Accept: application/json" | jq .
    echo ""
fi

echo "=== 테스트 완료 ==="
