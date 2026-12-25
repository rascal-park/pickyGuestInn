# 방문 18종 정규화 & 이름 규칙 통일 (`doors-v2`)

- **규격**: 전 18종 `224×240` 투명 PNG, **Nearest Neighbor**(리사이즈 없음), 하단 중앙 정렬(하단 여백 4px)
- **이름 규칙 통일 (`snake_case`)**:
  - `door_antNest.png` → `door_ant_nest.png`
  - `door_wolfDen.png` → `door_wolf_den.png`
- **누락 1종 복구**: `art-src/door-corridor/src/doors.png` 아틀라스(`[176, 197, 712, 541]`)에서 `door_shop.png`(18번째 상점 문) 추출·크로마키 제거 완료
- **확인 메모**: `door_mystery.png` 우하단 나무판 위 작은 별 워터마크 1개는 개발 적용 시 보정(또는 필요 시 재생성) 권장
- **개발 반영 메모**: `ios/` 내 문 리소스 참조명(`antNest`→`ant_nest`, `wolfDen`→`wolf_den`)과 함께 교체 적용
