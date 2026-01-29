# 커밋 및 푸시 (원격: https://github.com/kwakchaewon/evlo-evtx)
# 사용: cd E:\dev\simple-evtx; .\scripts\git-commit-push.ps1
#       .\scripts\git-commit-push.ps1 -m "커밋 메시지"

param([string]$m = "docs: move TODO, docker-compose to docs/; update Makefile, README, setup")

$ErrorActionPreference = "Stop"
$root = Split-Path $PSScriptRoot -Parent
Set-Location $root

foreach ($lock in @(".git\index.lock", ".git\HEAD.lock")) {
    $p = Join-Path $root $lock
    if (Test-Path $p) {
        Remove-Item -Force $p -ErrorAction SilentlyContinue
        if (Test-Path $p) {
            Write-Host "삭제 실패: $lock (Cursor/IDE 종료 후 재시도)" -ForegroundColor Yellow
            exit 1
        }
        Write-Host "Removed $lock" -ForegroundColor Gray
    }
}

git add .
git status
git commit -m $m
if ($LASTEXITCODE -ne 0) {
    Write-Host "커밋 실패 또는 변경 없음." -ForegroundColor Red
    exit 1
}
git push origin main
Write-Host "Done. Pushed to https://github.com/kwakchaewon/evlo-evtx" -ForegroundColor Green
