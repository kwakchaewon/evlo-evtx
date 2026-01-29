COMPOSE := docker-compose -f docs/docker-compose.yml
.PHONY: help build up down logs clean test

help: ## 도움말 표시
	@echo "사용 가능한 명령어:"
	@grep -E '^[a-zA-Z_-]+:.*?## .*$$' $(MAKEFILE_LIST) | awk 'BEGIN {FS = ":.*?## "}; {printf "  %-15s %s\n", $$1, $$2}'

build: ## 모든 서비스 빌드
	$(COMPOSE) build

up: ## 서비스 시작
	$(COMPOSE) up -d

down: ## 서비스 중지
	$(COMPOSE) down

logs: ## 로그 확인
	$(COMPOSE) logs -f

logs-python: ## Python 서비스 로그 확인
	$(COMPOSE) logs -f evtx-service

logs-spring: ## Spring Boot 서비스 로그 확인
	$(COMPOSE) logs -f spring-boot-app

clean: ## 컨테이너 및 볼륨 정리
	$(COMPOSE) down -v
	docker system prune -f

test: ## 테스트 실행
	@echo "Python 서비스 테스트..."
	cd evtx-service && pytest tests/ -v
	@echo "Spring Boot 테스트..."
	cd spring-boot-app && mvn test

restart: ## 서비스 재시작
	$(COMPOSE) restart

ps: ## 실행 중인 서비스 확인
	$(COMPOSE) ps
