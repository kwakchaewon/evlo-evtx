# Git 초기화 후 https://github.com/kwakchaewon/evlo-evtx 로 푸시
# Cursor/IDE를 닫거나, 새 PowerShell 창에서 프로젝트 루트로 이동 후 실행하세요.
# 예: cd E:\dev\simple-evtx; .\scripts\git-push-init.ps1

$ErrorActionPreference = "Stop"
$root = Split-Path $PSScriptRoot -Parent
Set-Location $root

Write-Host "Working directory: $root" -ForegroundColor Cyan

# 1. .git 정리 (HEAD.lock 제거 시도 후, 필요 시 .git 삭제)
if (Test-Path .git) {
    Remove-Item -Force .git\HEAD.lock -ErrorAction SilentlyContinue
    $lockGone = -not (Test-Path .git\HEAD.lock)
    if (-not $lockGone) {
        Write-Host "HEAD.lock이 잠겨 있습니다. Cursor/IDE를 닫고 다시 실행하세요." -ForegroundColor Yellow
        Write-Host "또는 수동으로 삭제: del /F .git\HEAD.lock" -ForegroundColor Yellow
        exit 1
    }
    # 깨진 .git이면 삭제 후 재생성
    cmd /c "git status >nul 2>&1"
    if ($LASTEXITCODE -ne 0) {
        Write-Host "Removing broken .git ..." -ForegroundColor Yellow
        Remove-Item -Recurse -Force .git -ErrorAction SilentlyContinue
    }
}

# 2. Git 초기화 (필요 시)
if (-not (Test-Path .git)) {
    git init
    git remote add origin https://github.com/kwakchaewon/evlo-evtx.git
}

# 3. 기존 원격이 있으면 URL만 갱신
git remote set-url origin https://github.com/kwakchaewon/evlo-evtx.git 2>$null

# 4. 커밋 및 푸시
git add .
git status
# 이 저장소에만 로컬 user 설정 (전역 미설정 시 커밋 가능하도록)
git config user.email "dev@local"
git config user.name "Dev"
git commit -m "Initial commit: EVTX parser service + Spring Boot API"
if ($LASTEXITCODE -ne 0) {
    cmd /c "git rev-parse --verify HEAD >nul 2>&1"
    if ($LASTEXITCODE -eq 0) {
        Write-Host "No changes to commit. Pushing existing commits..." -ForegroundColor Cyan
    } else {
        Write-Host "Commit failed. Check 'git status'." -ForegroundColor Red
        exit 1
    }
}
git branch -M main
git push -u origin main

Write-Host "Done. Remote: https://github.com/kwakchaewon/evlo-evtx" -ForegroundColor Green
