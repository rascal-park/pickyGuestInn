# 방문 공통 문틀 · 벽 접합 레이어 (`door-frame-v1`)

## 파일 목록
- `door_frame_common.png` (`224×240`, 투명 PNG): **단일 적용용 완성본** (벽 그림자 + 나무 문틀 + 위쪽 인방 + 깊은 어둠 내부 + 문지방 + 바닥 접지 그림자)
- `door_wall_shadow.png` (`224×240`, 투명 PNG): 좌우 `2px` 벽 그림자 및 인방 하단 드리운 그림자 분리본
- `door_floor_shadow.png` (`224×240`, 투명 PNG): 문지방 아래 픽셀 계단형 바닥 접지 그림자 분리본
- `door_frame_preview_4.png` (`1344×696`): `assets/backgrounds/inn_hall4.png` 위 4문(`door_slime`, `door_rooms`, `door_plains`, `door_abyss`) 및 `246px` 문패 배치 시안

## 규격 · 화풍
- 해상도: 기존 `assets/incoming/doors-v2/` 전 18종과 동일한 `224×240` (Nearest Neighbor, 리사이즈 없음, 하단 여백 4px 기준 일치)
- 팔레트: 마스터 팔레트 기반 (`#241B30` 어두운 밤 외곽선·그림자 / `#8E6444` 참나무 문틀 / `#F2CC99` 등불 하이라이트 림)
- 구조: 비정형 실루엣 문(`door_abyss`, `door_plains`, `door_slime`, `door_rest` 등)의 장식이 잘리지 않도록 **문 PNG 뒤쪽 레이어**로 깔리는 오목한(recessed) 구조. 어두운 내부 판이 있어 문 틈으로 밝은 회반죽 벽이 비치지 않음.

## 적용 방법 (`개발` 참고)
- `DoorHall`에서 기존 오프셋 실루엣 그림자 2겹과 흐린 타원 바닥 그림자(`Ellipse`) 대신, 같은 좌표·크기로 **`door_frame_common.png`를 `door_*.png` 바로 아래에 배치**하면 됩니다.
- 정예(붉은) 문 틴트 시 `door_frame_common.png`는 틴트하지 않거나 약하게만 얹어 벽과의 접지감을 유지하는 것을 권장합니다.
- 4문 문패(`width: 246 * dot`)는 `inn_hall4.png` 기둥 사이 회반죽 칸 안에 여유 있게 들어갑니다.
