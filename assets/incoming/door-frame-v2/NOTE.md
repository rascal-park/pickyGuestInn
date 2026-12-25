# 방문 18종 실루엣 밀착 그림자 · 문지방 최종본 (`door-frame-v2`)

대표님 승인(기존 18종 고유 실루엣 유지 + 여관 벽 자연 접지)을 반영한 최종 산출물입니다.

## 파일 목록
- `shadows/door_shadow_*.png` (총 **18종**, `224×240`, 투명 PNG, `snake_case`):
  - 각 문의 알파 실루엣에 맞춘 **`2~4px` 하드 픽셀 벽 그림자** + 하단 폭에 맞춘 **낮은 돌 문지방 + 픽셀형 바닥 접지 그림자** 통합 레이어
  - 이름 매핑: `door_<name>.png` → `door_shadow_<name>.png` (18종 전량 일치)
- `door_shadow_all18_sheet.png` (`1476×804`): `inn_hall4.png` 회반죽 아치 벽 위 **18종 전량 검수 시트**
- `door_contour_preview_4.png` (`1344×696`): 4문 + `246px` 문패 배치 시안
- `door_sill_common.png` (`224×240`): 공통 문지방·바닥 그림자 단독 참고본

## 개발 적용 방법 (`DoorHall`)
- 각 문 `door_<name>.png` **바로 뒤 레이어**에 같은 위치·크기(`224×240` 기준, Nearest Neighbor)로 `door_shadow_<name>.png`를 겹쳐 놓으면 됩니다.
- 기존 `KeyholeTransition.swift`의 오프셋 실루엣 2겹과 흐린 타원 바닥 그림자(`Ellipse`)는 제거하면 됩니다.
- 정예(붉은) 문 틴트 시 `door_shadow_<name>.png`는 틴트하지 않아 벽과의 접지감을 일정하게 유지합니다.
