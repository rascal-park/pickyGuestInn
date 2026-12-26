# Inn the Night — 승인 에셋 대장 & 제작 공식 (Studio Reusable Asset Bible)

이 문서는 대표님이 최종 승인한 에셋 경로, 화풍·규격, 검증된 생성 공식을 기록해 **이번 게임 출시와 다음 게임 제작에도 그대로 재사용**하기 위한 기준 문서입니다.

- **최종 갱신**: 2026-12-25
- **통합 시안 허브**: `docs/design/art_hub.html`
- **가독성 UI 시안**: `docs/design/art_hub.html`의 "가독성 UI 시안" 탭
- **도트 화풍 기준**: `docs/art/02_STYLE.md`

---

## 1. 공통 비주얼·팔레트 기준

- **시간대·분위기**: 밤/새벽 아늑한 판타지 여관 (아침·한낮 금지)
- **핵심 팔레트**:
  - 깊은 밤 남색: `#1A1426` (배경·외곽 그림자), `#2B2136` (패널 바탕)
  - 참나무 틀: `#5A4030` (기본), `#8E6444` (하이라이트)
  - 크림 금빛 글자/장식: `#F2CC99`, 본문 `#F5EDE0`, 보조 `#B4A6C9`
  - 등불 주황빛: `#E86A24`, 발광 `#FFAE4A`
- **카드/등급 색 (고정)**: 일반 `#EBC6A2` · 고급 `#9CDC9C` · 희귀 `#9CC4F4` · 에픽 `#FFA060`
- **폰트**: `Galmuri` (제목 18pt · 소제목 15pt · 본문 13pt · 최소 보조 **12pt 미만 금지**)
- **크기 변경**: 도트 에셋은 **Nearest Neighbor 전용**, 무손실 PNG 저장
- **배경 크로마키**: 단색 `#FF00FF` (분홍·자주 계열 캐릭터/UI는 `#00FF00`)
- **금지**: 그림자, 글자, 격자선, 별 워터마크, 반투명, 흐림(안티에일리어싱), 3D 렌더 느낌

---

## 2. 대표님 승인 완료 — 손님 17명 18프레임 통합 전투 모션 시트 (`2560×1440`)

- **보관 폴더**: `assets/incoming/pixel-motion-test/`
- **시트 구조**: 4행 균등 배치 (`Row 1: 대기 4f`, `Row 2: 걷기 4f`, `Row 3: 공격 4f`, `Row 4: 피격 2f + 쓰러짐 4f`)
- **개발 반영 메모**: 우하단 별 워터마크 1개를 단색 배경으로 지운 뒤 `4+4+4+6`으로 슬라이싱 (Nearest Neighbor 유지).

| # | ID | 한글 | 파일 경로 | 배경 | 비고 |
|---|---|---|---|---|---|
| 1 | `innkeeper` | 여관주인 | `assets/incoming/pixel-motion-test/innkeeper_motion18_test.jpg` | `#FF00FF` | 1장 단독 재생성 확정본 (+ 앞열 열쇠 공격 4f: `assets/incoming/pixel-motion-test/innkeeper_attack_key_128.png`) |
| 2 | `bard` | 바드 | `assets/incoming/pixel-motion-test/bard_motion18_test.jpg` | `#FF00FF` | 1장 단독 재생성 확정본 (류트+허리 두루마리 18/18) |
| 3 | `bathkeeper` | 목욕탕지기 | `assets/incoming/pixel-motion-test/bathkeeper_motion18_test.png` | `#FF00FF` | PNG 원본 |
| 4 | `clockmaker` | 시계장인 | `assets/incoming/pixel-motion-test/clockmaker_motion18_test.png` | `#FF00FF` | PNG 원본 (이전 정배치본 확정) |
| 5 | `cook` | 요리사 | `assets/incoming/pixel-motion-test/cook_motion18_test.png` | `#FF00FF` | 1장 단독 최종본 (흰 셔츠+멜빵+하프 앞치마 18/18 통일) |
| 6 | `courier` | 배달부 | `assets/incoming/pixel-motion-test/courier_motion18_test.png` | `#FF00FF` | PNG 원본 |
| 7 | `dragon` | 용 | `assets/incoming/pixel-motion-test/dragon_motion18_test.png` | `#FF00FF` | PNG 원본 |
| 8 | `ferryman` | 뱃사공 | `assets/incoming/pixel-motion-test/ferryman_motion18_test.png` | `#FF00FF` | PNG 원본 |
| 9 | `giant` | 거인 | `assets/incoming/pixel-motion-test/giant_motion18_test.jpg` | `#FF00FF` | 망치 의자 참 유지 |
| 10 | `guide` | 길잡이 | `assets/incoming/pixel-motion-test/guide_motion18_test.jpg` | `#FF00FF` | 별 후드·지팡이·등불 유지 |
| 11 | `hunter` | 사냥꾼 | `assets/incoming/pixel-motion-test/hunter_motion18_test.jpg` | `#FF00FF` | 석궁·화살통 유지 |
| 12 | `librarian` | 사서 | `assets/incoming/pixel-motion-test/librarian_motion18_test.png` | `#FF00FF` | PNG 원본 (안경·긴 치마·고서 18/18) |
| 13 | `potter` | 도공 | `assets/incoming/pixel-motion-test/potter_motion18_test.png` | `#FF00FF` | 1장 단독 재생성 확정본 (비녀 2개·청자 그릇) |
| 14 | `rabbit` | 토끼 | `assets/incoming/pixel-motion-test/rabbit_motion18_test.png` | `#00FF00` | 1장 단독 떡메 파지 수정 확정본 |
| 15 | `swordsman` | 검사 | `assets/incoming/pixel-motion-test/swordsman_motion18_test.png` | `#FF00FF` | PNG 원본 |
| 16 | `tailor` | 재단사 | `assets/incoming/pixel-motion-test/tailor_motion18_test.png` | `#FF00FF` | 1장 단독 재생성 확정본 |
| 17 | `witch` | 마녀 | `assets/incoming/pixel-motion-test/witch_motion18_test.png` | `#00FF00` | 1장 단독 재생성 확정본 (천문시계 모자·마법서 18/18) |

### 검증된 모션 생성 공식 (다음 게임 재사용 필수)
1. **구글 플로우 설정**: `Nano Banana 3`, `16:9`, **`출력 수 x1`** (토큰 절약)
2. **첨부는 무조건 1장만!** — 해당 캐릭터의 확정 대기 시트(`*_idle_128_trial.png`) **딱 1장**만 첨부.
   - 여러 캐릭터 동시 첨부 → 서로 디자인이 오염됨(은발 섞임, 중복 생성).
   - 옛 `walk`/`attack` 시트 첨부 → 옛 도트의 두꺼운 선·어두운 색이 2·3행에 섞임.
3. **소품 파지·누락 금지 명시**: 무기/허리 소품/안경/모자는 "ALL 18 frames, hand firmly gripping handle, NEVER float or disappear"로 명시.
4. **걷기 눈 뜨기 명시**: Row 2는 "eyes WIDE OPEN in all 4 frames" 필수 (대기 3프레임 깜빡임 복사 방지).

---

## 3. 플래그십 2D 일러스트 현황 (`assets/incoming/illust-v2/`) — 17/17 완료 & 워터마크 제거 완료

- **고정 4원칙 (모든 일러스트 필수 적용, 목표 퀄리티: `dragon_flagship.jpg` 기준)**:
  1. **장소**: 타이틀 화면 여관(`assets/title/stage/title_hall.jpg`)에 나올 법한 실제 공간(캐릭터마다 다른 공간·앵글)
  2. **매력/노출**: 현재 옷 기준 노출 포인트(가슴선·허벅지)를 살리되 **15세 이용가 기준** 엄수
  3. **디자인 유지+매력 보정**: 인게임 도트에 비해 매력이 떨어지면 현재 옷·소품은 유지한 채 원신급 매력·7.5~8등신 비율로 다듬기
  4. **포즈 다양화**: 정면 차렷 자세 반복 금지 — 앉기, 기대기, 걸터앉기 등 다양한 포즈 (부츠 2개 고정)
- **워터마크 정리**: 초기 4장(`832×1248`)은 원래 없음, 구글 플로우 2K 13장(`1664×2496`)은 **역알파 블렌딩**(부츠·러그·나무결 손상 없음, `center=(1386.5,2218), R=61, p=0.64, α=0.27`)으로 일괄 제거 완료.

| ID | 상태 | 파일 경로 | 공간·연출 |
|---|---|---|---|
| `innkeeper` | ✅ 승인 | `assets/incoming/illust-v2/innkeeper_flagship.jpg` | 1층 별빛 정문·가마솥 벽난로, 서기 포즈 |
| `bard` | ✅ 승인 | `assets/incoming/illust-v2/bard_flagship.jpg` | 2층 목재 난간(1층 연결), 긴 다리 스탠딩 |
| `bathkeeper` | ✅ 승인 | `assets/incoming/illust-v2/bathkeeper_flagship.jpg` | 목욕탕 별관 복도·수증기·히노키 통 |
| `tailor` | ✅ 승인 | `assets/incoming/illust-v2/tailor_flagship.jpg` | 여관 작업대·벽난로·별빛 창문 |
| `dragon` | ✅ 승인 | `assets/incoming/illust-v2/dragon_flagship.jpg` | 우측 바 스툴 걸터앉기·다리 꼬기·술통/계단 코너 (부츠 2개 완벽) |
| `clockmaker` | ✅ 승인 | `assets/incoming/illust-v2/clockmaker_flagship.jpg` | 여관 작업대 기대기·별빛 아치 창문 |
| `cook` | ✅ 승인 | `assets/incoming/illust-v2/cook_flagship.jpg` | 주방 화덕·식탁 기대기·스튜 국자 윙크 |
| `courier` | ✅ 저장 | `assets/incoming/illust-v2/courier_flagship.jpg` | 별빛 창가 우편 선반·벤치 걸터앉기·다리 꼬기·밀랍 편지 |
| `ferryman` | ✅ 승인 | `assets/incoming/illust-v2/ferryman_flagship.jpg` | 달빛 강가 창가 벤치 착석·다리 꼬기·노 어깨 거치·오픈 V넥+하이 슬릿 (`dragon`급 최상) |
| `giant` | ✅ 승인 | `assets/incoming/illust-v2/giant_flagship.jpg` | 술통 옆 오크 벤치 착석·거대 돌망치(빨간 리본 의자 참 유지)·키홀 가슴선 |
| `guide` | ✅ 승인 | `assets/incoming/illust-v2/guide_flagship.jpg` | 2층 계단 난간 기대기·별빛 창문·나침반 지팡이 (노출 얌전한 편) |
| `hunter` | ✅ 승인 | `assets/incoming/illust-v2/hunter_flagship.jpg` | 정문 옆 탁자 걸터앉기·석궁 무릎 거치·화살통/단검·코르셋 가슴선 |
| `librarian` | ✅ 승인 | `assets/incoming/illust-v2/librarian_flagship.jpg` | 2층 서재 안락의자 다리 꼬기·키홀 가슴선+하이 슬릿 맨허벅지 (`dragon`급 최상) |
| `potter` | ✅ 승인 | `assets/incoming/illust-v2/potter_flagship.jpg` | 도예 작업대 스툴 착석·킨츠기 청자 그릇·비녀 2개 (포즈·배경 최상) |
| `rabbit` | ✅ 승인 | `assets/incoming/illust-v2/rabbit_flagship.jpg` | 달빛 창가 스툴 착석·떡메 어깨 거치·찻잔/떡 테이블 |
| `swordsman` | ✅ 승인 | `assets/incoming/illust-v2/swordsman_flagship.jpg` | 탁자 모서리 반착석·한 발 벤치 거치·장검 짚기 (포즈·표정 최상) |
| `witch` | ✅ 승인 | `assets/incoming/illust-v2/witch_flagship.jpg` | 달빛 창가 의자 다리 꼬기·천문 나침반+고서·플런지 코르셋+하이 슬릿 가터 (`dragon`급 최상) |

---

## 4. 전체 UI 개편 4시트 묶음 (`assets/incoming/pixel-ui/`) — 4/4 완료

1. ✅ **UI 시트 1 — 공통 HUD & 컨트롤 키트**: `assets/incoming/pixel-ui/ui_sheet_1_hud_controls.png` (9-slice, 버튼 3상태, 설정·일시정지·`1×`·`2×`, 모달, 게이지 바 3상태, 토글)
2. ✅ **UI 시트 2 — 방 고르기 & 문 안내판 키트**: `assets/incoming/pixel-ui/ui_sheet_2_doors_icons.png` (4칸 문 안내판 2상태, 보상 아이콘 6종, 위험도 3단계, 소원 3단계)
3. ✅ **UI 시트 3 — 배치·상점·카드 선택 키트**: `assets/incoming/pixel-ui/ui_sheet_3_cards_shop.png` (4등급 카드 틀, 2×2 배치 슬롯 3상태, 상점 선반·가격표 2종)
4. ✅ **UI 시트 4 — 보조 화면 & 튜토리얼 키트**: `assets/incoming/pixel-ui/ui_sheet_4_tutorial_misc.png` (말풍선 2종, 강조 표시 테두리, 유틸 버튼 5종, 손가락 포인터, 체크박스, 음량 ON/OFF)
5. ✅ **타이틀 로고**: `assets/incoming/pixel-ui/title_logo_inn.png` (`INN THE NIGHT` 참나무·황금 도트 간판 + 등불·열쇠·보라 야생화)
6. ✅ **방명록·관찰일지 펼침책 틀**: `assets/incoming/pixel-ui/ui_open_book_spread_wide.png` (`2560×1440`, 책 외곽 `1958×1206` / 비율 **`1.62`**, 리본 제외 본체 **`~1.70:1`** — 기존 `1.40` 대비 대폭 와이드 개선, 구버전 `ui_open_book_spread.png` 보관)
- *(참고: 시트 2~4·로고·펼침책 우하단 별 워터마크는 모두 빈 `#FF00FF` 위에 있어 즉시 단색 제거 가능)*

---

## 5. 앱 아이콘 (`assets/incoming/app-icon/`) — ✅ 승인

- **파일**: `assets/incoming/app-icon/app_icon_flagship.jpg` (`2048×2048` 원본 마스터)
- **콘셉트**: 여관주인 클로즈업(미소·초록 눈) + 빛나는 태양 나침반 황동 열쇠 + 별빛 밤하늘·초승달·열린 여관 문·보라 야생화
- **개발 반영 메모**: 우하단 소매 위에 작은 별 워터마크 1개 있음(iOS 적용 전 단색/역알파 제거 후 `1024×1024` 무알파 PNG 리사이즈).

---

## 6. 캐릭터별 개성 스킬/타격 이펙트 17종 (`assets/incoming/fx-v2/`) — 17/17 완료

- **규격**: 캐릭터별 4컷(시동 → 폭발 → 정점 → 소멸), 5색 불투명 아케이드 도트
- `fx_sheet_1_innkeeper_dragon_bard_witch.jpg` (`#00FF00`) — 여관주인 · 용 · 바드 · 마녀
- `fx_sheet_2_bath_clock_cook_courier.jpg` (`#00FF00`) — 목욕탕지기 · 시계장인 · 요리사 · 배달부
- `fx_sheet_3_ferry_giant_guide_hunter.jpg` (`#FF00FF`) — 뱃사공 · 거인 · 길잡이 · 사냥꾼
- `fx_sheet_4_librarian_potter_rabbit_sword.jpg` (`#00FF00`) — 사서 · 도공 · 토끼 · 검사
- `fx_sheet_5_tailor_and_title_bonus.png` (`#00FF00`) — 재단사 (17번째) *(하단 화로 불꽃 4컷·문 틈 실루엣 2종은 **보류 — 대표님 지시 전 미적용**)*
