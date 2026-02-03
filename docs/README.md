# 문서 (docs)

프로젝트 문서·설정 정리용 디렉터리입니다.

| 파일 | 설명 |
|------|------|
| [README.md](README.md) | docs 인덱스 (이 파일) |
| [TODO.md](TODO.md) | TODO 및 구현 현황 |
| [SPRING_INTEGRATION_MANUAL.md](SPRING_INTEGRATION_MANUAL.md) | **Spring 연동 메뉴얼** (evtx-service API, 설정, WebClient 예시) |
| [docker-compose.yml](docker-compose.yml) | Docker Compose 정의 (evtx-service, spring-boot-app) |

## Docker Compose 사용

**프로젝트 루트**에서 다음처럼 실행하세요.

```bash
docker-compose -f docs/docker-compose.yml up -d
docker-compose -f docs/docker-compose.yml down
```

Makefile을 쓰면 `make up` / `make down` 등으로 `docs/docker-compose.yml`을 자동 사용합니다.

## 루트 문서

- [../README.md](../README.md) — 프로젝트 개요, 빠른 시작, API, 트러블슈팅
