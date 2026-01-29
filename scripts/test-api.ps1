# EVTX 파싱 서비스 테스트 스크립트 (PowerShell)

param(
    [string]$BaseUrl = "http://localhost:8080",
    [string]$EvtxServiceUrl = "http://localhost:8081"
)

Write-Host "=== EVTX 파싱 시스템 테스트 ===" -ForegroundColor Green
Write-Host "Spring Boot URL: $BaseUrl"
Write-Host "Python Service URL: $EvtxServiceUrl"
Write-Host ""

# 1. Python 서비스 헬스체크
Write-Host "1. Python EVTX 서비스 헬스체크..." -ForegroundColor Yellow
try {
    $response = Invoke-RestMethod -Uri "$EvtxServiceUrl/healthz" -Method Get
    $response | ConvertTo-Json
} catch {
    Write-Host "오류: $_" -ForegroundColor Red
}
Write-Host ""

# 2. Spring Boot 애플리케이션 확인
Write-Host "2. Spring Boot 애플리케이션 확인..." -ForegroundColor Yellow
try {
    $response = Invoke-RestMethod -Uri "$BaseUrl/actuator/health" -Method Get -ErrorAction SilentlyContinue
    $response | ConvertTo-Json
} catch {
    Write-Host "Health endpoint not available" -ForegroundColor Gray
}
Write-Host ""

# 3. EVTX 파일 파싱 테스트
if (Test-Path "sample.evtx") {
    Write-Host "3. EVTX 파일 파싱 테스트 (파일 업로드)..." -ForegroundColor Yellow
    try {
        $formData = @{
            file = Get-Item "sample.evtx"
        }
        $response = Invoke-RestMethod -Uri "$BaseUrl/api/evtx/parse?maxEvents=10" -Method Post -Form $formData
        $response | ConvertTo-Json -Depth 10
    } catch {
        Write-Host "오류: $_" -ForegroundColor Red
    }
    Write-Host ""
} else {
    Write-Host "3. 샘플 EVTX 파일이 없어 파싱 테스트를 건너뜁니다." -ForegroundColor Gray
    Write-Host "   sample.evtx 파일을 준비하세요." -ForegroundColor Gray
    Write-Host ""
}

# 4. Python 서비스 직접 호출 테스트
if (Test-Path "sample.evtx") {
    Write-Host "4. Python 서비스 직접 호출 테스트..." -ForegroundColor Yellow
    try {
        $formData = @{
            file = Get-Item "sample.evtx"
        }
        $response = Invoke-RestMethod -Uri "$EvtxServiceUrl/parse?maxEvents=5" -Method Post -Form $formData
        $response | ConvertTo-Json -Depth 10
    } catch {
        Write-Host "오류: $_" -ForegroundColor Red
    }
    Write-Host ""
}

Write-Host "=== 테스트 완료 ===" -ForegroundColor Green
