.PHONY: help build up down logs clean test

help: ## 도움말 표시
	@echo "사용 가능한 명령어:"
	@grep -E '^[a-zA-Z_-]+:.*?## .*$$' $(MAKEFILE_LIST) | awk 'BEGIN {FS = ":.*?## "}; {printf "  %-15s %s\n", $$1, $$2}'

build: ## 모든 서비스 빌드
	docker-compose build

up: ## 서비스 시작
	docker-compose up -d

down: ## 서비스 중지
	docker-compose down

logs: ## 로그 확인
	docker-compose logs -f

logs-python: ## Python 서비스 로그 확인
	docker-compose logs -f evtx-service

logs-spring: ## Spring Boot 서비스 로그 확인
	docker-compose logs -f spring-boot-app

clean: ## 컨테이너 및 볼륨 정리
	docker-compose down -v
	docker system prune -f

test: ## 테스트 실행
	@echo "Python 서비스 테스트..."
	cd evtx-service && pytest tests/ -v
	@echo "Spring Boot 테스트..."
	cd spring-boot-app && mvn test

restart: ## 서비스 재시작
	docker-compose restart

ps: ## 실행 중인 서비스 확인
	docker-compose ps
