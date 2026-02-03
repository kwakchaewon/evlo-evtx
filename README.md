# Simple EVTX

Windows 이벤트 로그(.evtx) 파일을 JSON으로 변환하는 마이크로서비스 애플리케이션입니다.  
Python EVTX 파서 서비스와 Spring Boot API를 Docker Compose로 함께 실행합니다.

---

## 목차

- [아키텍처](#아키텍처)
- [요구 사항](#요구-사항)
- [빠른 시작](#빠른-시작)
- [API 사용법](#api-사용법)
- [설정](#설정)
- [프로젝트 구조](#프로젝트-구조)
- [문서 (docs)](#문서-docs)
- [개발 및 테스트](#개발-및-테스트)
- [트러블슈팅](#트러블슈팅)

---

## 아키텍처

| 구성 요소 | 역할 |
|----------|------|
| **evtx-service** (Python) | FastAPI REST API. `python-evtx`로 EVTX → JSON 변환. 포트 **8081** |
| **spring-boot-app** (Java) | Spring Boot API. evtx-service 호출 후 결과 반환. 포트 **8080** |

- EVTX 파싱은 **Python 서비스 전용**, Spring Boot는 HTTP 클라이언트(WebClient)로만 연동
- Circuit Breaker, Retry, 타임아웃으로 evtx-service 장애·지연에 대응

---

## 요구 사항

- **Docker** & **Docker Compose**
- (로컬 실행 시) **Python 3.9+**, **Java 17**, **Maven 3.6+**

---

## 빠른 시작

### 1. Docker Compose로 한 번에 실행 (권장)

```bash
# 프로젝트 루트에서 (Compose 파일: docs/docker-compose.yml)
docker-compose -f docs/docker-compose.yml up -d
```

- `evtx-service`: http://localhost:8081  
- `spring-boot-app`: http://localhost:8080  

빌드까지 포함하려면:

```bash
docker-compose -f docs/docker-compose.yml up -d --build
```

### 2. Makefile 사용 (선택)

`make` 는 `docs/docker-compose.yml` 을 사용합니다.

```bash
make build    # 이미지 빌드
make up       # 백그라운드 실행
make logs     # 로그 스트리밍
make down     # 중지
make ps       # 컨테이너 상태
```

### 3. 개별 서비스 로컬 실행

**Python EVTX 서비스**

```bash
cd evtx-service
pip install -r requirements.txt
python -m uvicorn app.main:app --host 0.0.0.0 --port 8081
```

**Spring Boot**

```bash
cd spring-boot-app
mvn spring-boot:run
```

> Spring Boot는 `application.yml`의 `evtx.service.url`로 evtx-service에 연결합니다.  
> 로컬에서 Python만 띄우면 `http://localhost:8081`로 맞춰 두세요.

---

## API 사용법

### evtx-service (Python, :8081)

| 메서드 | 경로 | 설명 |
|--------|------|------|
| GET | `/healthz` | 헬스체크 |
| POST | `/parse` | EVTX 파싱 (파일 업로드 또는 `filePath` 쿼리) |

**헬스체크**

```bash
curl http://localhost:8081/healthz
```

**파일 업로드로 파싱**

```bash
curl -X POST "http://localhost:8081/parse?maxEvents=100&offset=0" \
  -F "file=@sample.evtx"
```

**PowerShell**

```powershell
Invoke-RestMethod -Uri "http://localhost:8081/healthz" -Method Get
$form = @{ file = Get-Item "sample.evtx" }; Invoke-RestMethod -Uri "http://localhost:8081/parse?maxEvents=10" -Method Post -Form $form
```

**공유 볼륨 경로로 파싱** (Docker 시 `/uploads` 등)

```bash
curl -X POST "http://localhost:8081/parse?filePath=/uploads/sample.evtx&maxEvents=100"
```

### spring-boot-app (Spring Boot, :8080)

| 메서드 | 경로 | 설명 |
|--------|------|------|
| POST | `/api/evtx/parse` | EVTX 파싱 (multipart `file` 업로드) |
| POST | `/api/evtx/parse-by-path` | EVTX 파싱 (`filePath` 쿼리) |

**파일 업로드**

```bash
curl -X POST "http://localhost:8080/api/evtx/parse?maxEvents=100&offset=0" \
  -F "file=@sample.evtx"
```

**파일 경로**

```bash
curl -X POST "http://localhost:8080/api/evtx/parse-by-path?filePath=/uploads/sample.evtx&maxEvents=100"
```

**쿼리 파라미터**

- `maxEvents`: 최대 이벤트 수 (생략 시 전체)
- `offset`: 건너뛸 이벤트 수 (기본 0)

---

## 응답 형식

```json
{
  "events": [
    {
      "eventId": 4624,
      "level": "Information",
      "timeCreated": "2024-01-01T12:34:56Z",
      "provider": "Microsoft-Windows-Security-Auditing",
      "computer": "WINHOST",
      "channel": "Security",
      "message": "SubjectUserName=admin | SubjectDomainName=DOMAIN",
      "rawXml": "<Event>...</Event>"
    }
  ],
  "count": 1,
  "totalCount": 1
}
```

Spring Boot `/api/evtx/*` 는 **`events` 배열만** 그대로 JSON으로 반환합니다.

---

## 설정

### Spring Boot (`application.yml`)

```yaml
evtx:
  service:
    url: http://evtx-service:8081
    timeoutMs: 30000
    retry:
      maxAttempts: 3
      waitDuration: 1000
    circuitBreaker:
      enabled: true
      failureRateThreshold: 50
      waitDurationInOpenState: 10000
      slidingWindowSize: 10
```

Docker Compose 환경 변수 예:

- `EVTX_SERVICE_URL`: evtx-service URL (기본 `http://evtx-service:8081`)
- `EVTX_SERVICE_TIMEOUT_MS`: 타임아웃(ms)

### evtx-service

- 포트: **8081** (Dockerfile / uvicorn 기본값)
- `PYTHONUNBUFFERED=1` 로 로그 버퍼링 비활성화

---

## 프로젝트 구조

```
simple-evtx/
├── docs/                      # 문서 및 Compose 설정
│   ├── README.md              # docs 인덱스
│   ├── TODO.md                # TODO 및 구현 현황
│   └── docker-compose.yml     # Docker Compose 정의
├── evtx-service/              # Python EVTX 파싱 서비스
│   ├── app/
│   │   ├── __init__.py
│   │   └── main.py            # FastAPI 앱
│   ├── tests/
│   │   ├── __init__.py
│   │   └── test_main.py
│   ├── requirements.txt
│   ├── pytest.ini
│   └── Dockerfile
├── spring-boot-app/           # Spring Boot API
│   ├── src/main/java/.../simpleevtx/
│   │   ├── config/            # WebClient, Resilience4j, properties
│   │   ├── controller/
│   │   ├── model/
│   │   └── service/
│   ├── src/main/resources/application.yml
│   ├── pom.xml
│   └── Dockerfile
├── scripts/
│   ├── setup.sh               # 초기 설정 (의존성, Docker 빌드)
│   ├── git-push-init.ps1      # Git 초기화 및 원격 푸시
│   ├── test-api.sh            # API 테스트 (Bash)
│   └── test-api.ps1           # API 테스트 (PowerShell)
├── Makefile
└── README.md
```

---

## 문서 (docs)

| 경로 | 설명 |
|------|------|
| [docs/README.md](docs/README.md) | docs 인덱스 |
| [docs/TODO.md](docs/TODO.md) | TODO 및 구현 현황 |
| [docs/SPRING_INTEGRATION_MANUAL.md](docs/SPRING_INTEGRATION_MANUAL.md) | **Spring 연동 메뉴얼** |
| [docs/docker-compose.yml](docs/docker-compose.yml) | Docker Compose 정의 |

---

## 개발 및 테스트

### 테스트

**evtx-service (pytest)**

```bash
cd evtx-service
pip install -r requirements.txt
pytest tests/ -v
```

**spring-boot-app (Maven)**

```bash
cd spring-boot-app
mvn test
```

### API 테스트 스크립트

- `scripts/test-api.sh`: Bash (Linux/macOS/Git Bash)
- `scripts/test-api.ps1`: PowerShell (Windows)

`sample.evtx`가 프로젝트 루트에 있으면 파싱 요청까지 실행됩니다.

```powershell
# PowerShell
.\scripts\test-api.ps1
```

### 로그

```bash
docker-compose -f docs/docker-compose.yml logs -f evtx-service
docker-compose -f docs/docker-compose.yml logs -f spring-boot-app
# 또는 make logs / make logs-python / make logs-spring
```

---

## 트러블슈팅

| 현상 | 확인 및 조치 |
|------|----------------|
| `docker daemon is not running` | Docker Desktop 실행 후 `docker info` 로 확인 |
| `python-evtx` 버전 오류 | `evtx-service/requirements.txt` 에서 `python-evtx==0.8.1` 사용 (PyPI 기준) |
| `evtx-parser-service` 바로 종료 | `docker-compose -f docs/docker-compose.yml logs evtx-service` 로 스택트레이스 확인. import 오류면 `Evtx.Evtx` / `log.records()` 사용 여부 점검 |
| `docker-compose up -d` 무한 대기 | `depends_on` 에 `condition: service_healthy` 사용 시 헬스체크 실패하면 대기함. 제거 후 컨테이너 생성만으로 기동하도록 변경 |
| Spring Boot에서 evtx-service 연결 실패 | evtx-service가 먼저 떠 있는지 확인. Docker 내부면 `EVTX_SERVICE_URL=http://evtx-service:8081` 유지 |

---

## 기술 스택

- **evtx-service**: Python 3.11, FastAPI, uvicorn, python-evtx 0.8.1
- **spring-boot-app**: Java 17, Spring Boot 3.2, WebFlux(WebClient), Resilience4j

---

## 라이선스

MIT.
