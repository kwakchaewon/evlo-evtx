"""
EVTX 파싱 서비스 - FastAPI 기반
python-evtx를 사용하여 EVTX 파일을 JSON으로 변환하는 REST API
"""
from fastapi import FastAPI, UploadFile, File, HTTPException, Query
from fastapi.responses import JSONResponse
from typing import Optional, List
import Evtx.Evtx as evtx
import xml.etree.ElementTree as ET
from datetime import datetime
import logging
import os
import tempfile
from pathlib import Path

app = FastAPI(title="EVTX Parser Service", version="1.0.0")

# 로깅 설정
logging.basicConfig(
    level=logging.INFO,
    format='%(asctime)s - %(name)s - %(levelname)s - %(message)s'
)
logger = logging.getLogger(__name__)


def parse_evtx_file(file_path: str, max_events: Optional[int] = None, offset: int = 0) -> dict:
    """
    EVTX 파일을 파싱하여 JSON 형식으로 변환
    
    Args:
        file_path: EVTX 파일 경로
        max_events: 최대 이벤트 수 (None이면 전체)
        offset: 시작 오프셋
    
    Returns:
        이벤트 리스트와 카운트를 포함한 딕셔너리
    """
    events = []
    count = 0
    
    try:
        with evtx.Evtx(file_path) as log:
            for i, record in enumerate(log.records()):
                # offset 적용
                if i < offset:
                    continue
                
                # max_events 적용
                if max_events is not None and len(events) >= max_events:
                    break
                
                try:
                    xml_content = record.xml()
                    root = ET.fromstring(xml_content)
                    
                    # 네임스페이스 처리
                    ns = {
                        'default': 'http://schemas.microsoft.com/win/2004/08/events/event'
                    }
                    
                    # EventID 추출
                    event_id_elem = root.find('.//default:EventID', ns)
                    event_id = int(event_id_elem.text) if event_id_elem is not None and event_id_elem.text else None
                    
                    # Level 추출 (System 항목)
                    system = root.find('.//default:System', ns)
                    level_elem = system.find('default:Level', ns) if system is not None else None
                    level_text = level_elem.text if level_elem is not None else None
                    level_map = {
                        '0': 'LogAlways',
                        '1': 'Critical',
                        '2': 'Error',
                        '3': 'Warning',
                        '4': 'Information',
                        '5': 'Verbose'
                    }
                    level = level_map.get(level_text, 'Unknown') if level_text else 'Unknown'
                    
                    # TimeCreated 추출
                    time_created_elem = system.find('default:TimeCreated', ns) if system is not None else None
                    time_created = None
                    if time_created_elem is not None:
                        time_created_attr = time_created_elem.get('SystemTime')
                        if time_created_attr:
                            # ISO 8601 형식으로 변환
                            time_created = datetime.fromisoformat(time_created_attr.replace('Z', '+00:00')).isoformat()
                    
                    # Provider 추출
                    provider_elem = system.find('default:Provider', ns) if system is not None else None
                    provider_name = provider_elem.get('Name') if provider_elem is not None else None
                    
                    # Computer 추출
                    computer_elem = system.find('default:Computer', ns) if system is not None else None
                    computer = computer_elem.text if computer_elem is not None else None
                    
                    # Channel 추출
                    channel_elem = system.find('default:Channel', ns) if system is not None else None
                    channel = channel_elem.text if channel_elem is not None else None
                    
                    # EventData에서 메시지 추출 시도
                    event_data = root.find('.//default:EventData', ns)
                    message = ""
                    if event_data is not None:
                        data_elements = event_data.findall('default:Data', ns)
                        if data_elements:
                            message = " | ".join([f"{elem.get('Name', '')}={elem.text or ''}" for elem in data_elements])
                    
                    event = {
                        "eventId": event_id,
                        "level": level,
                        "timeCreated": time_created,
                        "provider": provider_name,
                        "computer": computer,
                        "channel": channel,
                        "message": message,
                        "rawXml": xml_content
                    }
                    
                    events.append(event)
                    count += 1
                    
                except Exception as e:
                    logger.warning(f"이벤트 파싱 중 오류 발생 (레코드 {i}): {str(e)}")
                    continue
            
            # 전체 카운트 계산 (offset과 max_events 고려)
            total_count = i + 1 if 'i' in locals() else 0
    
    except Exception as e:
        logger.error(f"EVTX 파일 파싱 실패: {str(e)}")
        raise HTTPException(status_code=500, detail=f"EVTX 파일 파싱 실패: {str(e)}")
    
    return {
        "events": events,
        "count": len(events),
        "totalCount": count
    }


@app.get("/healthz")
async def health_check():
    """헬스체크 엔드포인트"""
    return {"status": "healthy", "service": "evtx-parser"}


@app.post("/parse")
async def parse_evtx(
    file: Optional[UploadFile] = File(None),
    file_path: Optional[str] = Query(None, description="공유 볼륨의 파일 경로 (file과 함께 사용 불가)"),
    max_events: Optional[int] = Query(None, description="최대 이벤트 수"),
    offset: int = Query(0, description="시작 오프셋")
):
    """
    EVTX 파일을 파싱하여 JSON으로 변환
    
    file 또는 file_path 중 하나를 제공해야 합니다.
    """
    temp_file_path = None
    
    try:
        # 파일 입력 검증
        if file and file_path:
            raise HTTPException(status_code=400, detail="file과 file_path를 동시에 사용할 수 없습니다.")
        
        if not file and not file_path:
            raise HTTPException(status_code=400, detail="file 또는 file_path 중 하나를 제공해야 합니다.")
        
        # 파일 경로 결정
        if file:
            # 업로드된 파일을 임시 파일로 저장
            suffix = Path(file.filename).suffix if file.filename else ".evtx"
            with tempfile.NamedTemporaryFile(delete=False, suffix=suffix) as tmp_file:
                content = await file.read()
                tmp_file.write(content)
                temp_file_path = tmp_file.name
            file_path_to_parse = temp_file_path
            logger.info(f"업로드된 파일 저장: {temp_file_path}")
        else:
            # 제공된 파일 경로 사용
            if not os.path.exists(file_path):
                raise HTTPException(status_code=404, detail=f"파일을 찾을 수 없습니다: {file_path}")
            file_path_to_parse = file_path
            logger.info(f"제공된 파일 경로 사용: {file_path}")
        
        # EVTX 파싱 실행
        result = parse_evtx_file(file_path_to_parse, max_events=max_events, offset=offset)
        
        return JSONResponse(content=result)
        
    except HTTPException:
        raise
    except Exception as e:
        logger.error(f"파싱 요청 처리 중 오류: {str(e)}")
        raise HTTPException(status_code=500, detail=f"서버 오류: {str(e)}")
    finally:
        # 임시 파일 정리
        if temp_file_path and os.path.exists(temp_file_path):
            try:
                os.unlink(temp_file_path)
                logger.info(f"임시 파일 삭제: {temp_file_path}")
            except Exception as e:
                logger.warning(f"임시 파일 삭제 실패: {str(e)}")


if __name__ == "__main__":
    import uvicorn
    uvicorn.run(app, host="0.0.0.0", port=8081)
