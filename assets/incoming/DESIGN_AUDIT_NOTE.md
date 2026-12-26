# 디자인 화풍 통일 검수 및 Claude 인계 정리

작성: 안티그래비티 (메인 디자이너 / 픽셀아트 디자이너)
기준: `docs/art/02_STYLE.md`, `docs/design/art_hub.html` (시안 단일 허브)

## 0. 현재 상태 요약 — 출시 전 디자인 작업은 거의 마무리됨
- **출시 전 필수 그림 자산 완료**:
  - 캐릭터·일러스트: `pixel-guests/`, `pixel-motion-test/`, `illust-v2/`
  - 맵·문·문틀: `pixel-maps/`, `doors-v2/`, `door-frame-v2/`
  - UI·앱 아이콘·타이틀: `pixel-ui/`, `app-icon/`, `title/title_peaceful_7_still.png`
  - 스킬·시너지 이펙트: `fx-ult/` (13종 신규 원본 2K PNG 반영 완료), `fx-five/` (4종 최종 완료)
  - 소품·카드 도트: `relic-dot/` (`R1`~`R7`, 7장/42개), `card-dot/` (`C1`~`C14`, 14장/82개) — 총 21장(124개) 원본 2K PNG 완료
- **출시 직전 / 출시 후 작업 (보류·예정)**:
  - **겨울 스킨** (`docs/design/skin_prompts.py` → `assets/incoming/skin-winter/`) — 출시 직전
  - **빙결 4인** (`docs/design/ice_prompts.py` → `assets/incoming/ice/`) — 출시 뒤 첫 업데이트. **1단계 일러스트 4장만 선제작 완료** (`bear`, `snowmaiden`, `skater`, `icemaker`)

## 1. 화풍 통일성 검수 결과

### 전체 판정: **통과 (소소한 마감 4건만 확인)**
| 영역 | 화풍 통일성 | 확인 내용 |
|---|---|---|
| 소품·카드 도트 (`relic-dot/`, `card-dot/`) | **양호** | 16비트 정통 도트 굵기·1px 어두운 외곽선·단색 크로마 배경(`#00FF00`/`#FF00FF`/`#0000FF`)·우측 여백 규칙 잘 맞음. `C13`(저주)도 `R1`·`R2`와 질감이 잘 어울림 |
| 5인 시너지 (`fx-five/`) | **양호** | `불씨`, `멈춘 밤`, `꺼지지 않는 난로`, `무너지지 않는 여관` 모두 16비트 도트 질감·상징성·가운데 개방감 우수 |
| 빙결 4인 일러스트 (`ice/`) | **매우 우수** | `dragon_flagship.jpg`와 같은 선 굵기·채색·여관 밤 조명(따뜻한 벽난로+등불 vs 차가운 창밖 눈). 체형·포즈·배경 모두 규칙대로 구분됨 |

### 발견된 소소한 불일치 / 마감 포인트
1. **Google Flow 우측 하단 별 표시(워터마크) 제거 필요**
   - `ice/*.png` (4장): 배경 위 오른쪽 아래에 별 표시가 있음 → 앱/허브 반영 전 정리 필요.
   - `fx-five/five_{ember,step,warm}_cover_2.png`: 단색 배경 우측 하단에 있음 → 배경 키잉 때 자동 제거하거나 미리 지우기.
   - `relic-dot/R1~R7.png`, `card-dot/C1~C14.png`: 오른쪽 빈 여백에 있어 **2×3 컷팅 시 자동 제외됨**(문제 없음).
2. **`card-dot/C1.png` — 3번째 문장(`발걸음 문장`) 테두리 색 차이**
   - 나머지 3개 문장(`불씨`, `방벽`, `온기`)은 어두운 쇠 테두리인데, `발걸음 문장`만 **밝은 청은색 테두리**. Claude가 기존 그림과 비교할 때 거슬리면 이 1개만 색 보정하거나 유지 여부 결정 권장.
3. **`relic-dot/R3.png` — 도트 입자 굵기 미세 차이**
   - `R1`·`R2`·`C13` 대비 `R3`의 도트 입자가 조금 더 곱고 얇음. 작은 썸네일 크기로 줄여 가독성만 확인 권장.
4. **`fx-five/five_wall_cover_2.png` — 우측 하단 점유 차이**
   - `불씨`, `멈춘 밤`, `꺼지지 않는 난로` 3장은 우측 하단이 비어 있으나, `무너지지 않는 여관`(최신 나무 여관 버전)은 오른쪽 여관 양문 하단이 우측 테두리를 따라 내려와 있음(전투 중앙은 넓게 개방). 앱에서 버튼/UI가 우측 하단을 가려도 문제 없는지 확인 권장.

## 2. Claude 인계·정리 필요 항목 (확정·출시 예정 외)

### A. 곧바로 앱/디자인 허브에 반영할 작업
- [ ] `relic-dot/R1~R7.png`, `card-dot/C1~C14.png` (21장, `2720×1530`) 2×3 컷팅 → 기존 `assets/ui/skin/` 아이콘과 비교 후 교체 대상 선정
- [ ] `fx-ult/` 신규 13종·`fx-five/` 4종 최종본 `docs/design/hub_sections.py` 실행해 `docs/design/art_hub.html` 검수/적용 상태 동기화
- [ ] `ice/` 4장 일러스트 워터마크 정리 후 허브의 `빙결 4인` 미리보기에 참고 반영

### B. `assets/incoming/` 폴더 정리 후보 (앱 참조 확인 후)
> 안티그래비티는 규칙상 파일 삭제를 하지 않았으므로, Claude가 앱·허브 참조 여부를 확인해 아카이브/정리해 주세요.
- `fx-v2/` (5장): `fx-ult/` 신규 스킬 이펙트로 대체 완료 시 정리 가능
- `pixel-trial/` (4장): 초기 도트 테스트용(현재 확정본 `pixel-guests/`, `pixel-maps/`로 대체 여부 확인)
- `title-fix/` (16장): 타이틀 정지화(`title/title_peaceful_7_still.png`) 및 메뉴 UI 확정 후 미사용 중간본 정리
- `NOTE.md` 미작성 폴더: `app-icon/`, `fx-v2/`, `illust-v2/`, `pixel-motion-test/`, `title-fix/` (유지할 폴더면 한 줄 메모 권장)

### C. 선택/보류 항목 (대표님 결정 필요)
- 타이틀 분리 파츠 3장(`title_dragon_sit.png`, `title_hunter_bench.png`, `title_crossbow.png`): 정지화 1장으로 충분히 자연스러우면 생략 가능.
- `card-dot/C1.png` 3번 문장 테두리 색 통일 여부.
