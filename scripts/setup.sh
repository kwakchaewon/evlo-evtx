#!/bin/bash

# 프로젝트 설정 스크립트

set -e

echo "=== Simple EVTX 프로젝트 설정 ==="

# Docker 및 Docker Compose 확인
if ! command -v docker &> /dev/null; then
    echo "오류: Docker가 설치되어 있지 않습니다."
    exit 1
fi

if ! command -v docker-compose &> /dev/null; then
    echo "오류: Docker Compose가 설치되어 있지 않습니다."
    exit 1
fi

echo "✓ Docker 및 Docker Compose 확인 완료"

# Python 의존성 설치 (로컬 개발용)
if [ "$1" = "--local" ]; then
    echo "로컬 개발 환경 설정 중..."
    
    if [ -d "evtx-service" ]; then
        cd evtx-service
        if [ ! -d "venv" ]; then
            python3 -m venv venv
        fi
        source venv/bin/activate
        pip install -r requirements.txt
        echo "✓ Python 의존성 설치 완료"
        deactivate
        cd ..
    fi
fi

# Docker 이미지 빌드
echo "Docker 이미지 빌드 중..."
docker-compose -f docs/docker-compose.yml build

echo ""
echo "=== 설정 완료 ==="
echo ""
echo "서비스를 시작하려면 다음 명령어를 실행하세요:"
echo "  docker-compose -f docs/docker-compose.yml up -d"
echo ""
echo "또는 Makefile을 사용하세요:"
echo "  make up"
