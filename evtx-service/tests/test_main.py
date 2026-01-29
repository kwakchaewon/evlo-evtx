"""
EVTX 파싱 서비스 테스트
"""
import pytest
from fastapi.testclient import TestClient
from app.main import app
import os
import tempfile

client = TestClient(app)


def test_health_check():
    """헬스체크 엔드포인트 테스트"""
    response = client.get("/healthz")
    assert response.status_code == 200
    assert response.json()["status"] == "healthy"


def test_parse_no_file():
    """파일 없이 파싱 요청 시 400 에러"""
    response = client.post("/parse")
    assert response.status_code == 400


def test_parse_invalid_evtx():
    """잘못된 EVTX 파일 파싱 시 에러 처리"""
    # 빈 파일 생성
    with tempfile.NamedTemporaryFile(suffix=".evtx", delete=False) as tmp_file:
        tmp_file.write(b"invalid content")
        tmp_file_path = tmp_file.name

    try:
        with open(tmp_file_path, "rb") as f:
            response = client.post("/parse", files={"file": f})
        
        # 파싱 실패 시 500 에러 또는 적절한 에러 응답
        assert response.status_code in [400, 500]
    finally:
        os.unlink(tmp_file_path)


def test_parse_with_max_events():
    """maxEvents 파라미터 테스트"""
    # 실제 EVTX 파일이 없으면 스킵
    # 이 테스트는 실제 EVTX 파일이 있을 때만 실행
    pytest.skip("실제 EVTX 파일이 필요합니다")


if __name__ == "__main__":
    pytest.main([__file__, "-v"])
