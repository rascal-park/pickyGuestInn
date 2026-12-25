# 손님 128 규격 대기 4프레임 개편 현황 (여관주인 개선 + 일러스트 전수 대조)

- **작업자**: 픽셀아트 디렉터 (Antigravity)
- **기준 본보기**:
  - 도트 규격: `assets/incoming/pixel-trial/innkeeper_idle_128_upgraded_trial.png`
  - 2D 일러스트 원기준: `assets/characters/<id>/portrait.png` (4명) + `assets/characters/<id>/<id>_bg.png` (13명) — **전원 존재 확인 완료**
- **통합 시안 허브**: `docs/design/art_hub.html`
- **배경 메모**: 전투 맵(`map_00_slime_forest_trial.png`)은 추후 **도트 밀도를 한 단계 더 굵게** 다듬는 작업 예정.

## 2026-12-24 21:55 리셋 후 진행 결과 (총 14장 추가 완료)
- **피부색 팔레트 보정 완료 (쿼터 소모 없음, 4장 반영)**:
  - `bard_idle_128_v2.png`: 얼굴 `#EE9A65` → `#FAC89C` (`H=28.1 S=0.37 V=0.98`), 다리 `#CF805A` → `#DFB28C`
  - `bard_hit_down_128.png`: `#ED9664` → `#FAC59B` (대기 시트와 톤 일치)
  - `giant_idle_128_trial.png`: `#F8B67A` → `#FBC895` (`S 0.51→0.41` 소폭 정돈)
  - `potter_idle_128_trial.png`: `#F4AE7E` → `#F9C699` (`S 0.48→0.39` 소폭 정돈)
  - 요리사(`cook`)·뱃사공(`ferryman`)은 2D 일러스트 구릿빛과 일치해 유지.
  - `docs/design/art_hub.html` 4개 항목(`bard`, `bard_hit_down`, `giant`, `potter`) 갱신 완료.
- **대기 4프레임 12장 전원 완료** (`assets/incoming/pixel-guests/` PNG 변환 완료):
  - `bard_idle_128_v2.png` (재작업: 호박색 눈·청록 금자수 코르셋·공작깃털 치마·붉은 리본 악보 두루마리 4/4 반영)
  - `clockmaker_idle_128_trial.png`, `cook_idle_128_trial.png`, `ferryman_idle_128_trial.png`
  - `giant_idle_128_trial.png`, `guide_idle_128_trial.png`, `hunter_idle_128_trial.png`, `librarian_idle_128_trial.png` (수정 완료: 3프레임 눈 감을 때 안경 사라지던 문제, 1프레임 안경 테·브릿지 픽셀 이식으로 보정)
  - `potter_idle_128_trial.png`, `rabbit_idle_128_trial.png` (`#00FF00` 배경), `swordsman_idle_128_trial.png`, `witch_idle_128_trial.png` (`#00FF00` 배경)
- **전투 모션 2행 시트(`hit` 2프레임 + `down` 4프레임) 2장 시범 완료**:
  - `bard_hit_down_128.png` (검수 완료: 표정·동작·악보 낙하 연출·비율·색감 일치)
  - `innkeeper_hit_down_128.png` (검수 완료: 등불 내려놓으며 쓰러지는 연출·비율·색감 일치)
- **쿼터 소진으로 대기**: `walk+attack` 2장 및 나머지 손님 15명 전투 모션 시트는 `HTTP 429 RESOURCE_EXHAUSTED` (약 **4시간 57분 후 리셋 예정**, 다음날 새벽 02:55경).
- **확정 제작 방식**: 캐릭터당 2행 시트 2장(`walk+attack` 4+4, `hit+down` 2+4)으로 진행해 쿼터 절감 + 128 규격 화질 유지.
- 참고: 기존 `art-src/characters-128/`의 특수 모션(`dragon_breath`, `innkeeper_attack_key/lantern`, `tailor_ward`)은 추후 별도 제작.

## 이전 기록: 완료 6명 일러스트 대조 검수 결과
1. `innkeeper` (여관주인) — **일치 / 기준 확정** (`assets/incoming/pixel-trial/innkeeper_idle_128_upgraded_trial.png`)
2. `tailor` (재단사) — **일치 / 시범 승인** (`assets/incoming/pixel-trial/tailor_idle_128_trial.png`)
3. `bathkeeper` (목욕탕지기) — **일치 / 완료** (`assets/incoming/pixel-guests/bathkeeper_idle_128_trial.png` ↔ `bathkeeper_bg.png`: 청록 꽃무늬·붉은 오비·머리꽃·부츠·국자 일치)
4. `dragon` (용) — **일치 / 완료** (`assets/incoming/pixel-guests/dragon_idle_128_trial.png` ↔ `dragon_bg.png`: 붉은 머리·뿔·금자수 드레스·꼬리·불꽃 일치)
5. `courier` (배달부) — **소소한 수정 권장** (`courier_idle_128_trial.png` ↔ `courier_bg.png`: 일러스트는 **파란 눈 + 짙은 갈색 반바지** / 도트는 갈색 눈 + 남색 반바지)
6. `bard` (바드) — **재작업 필요** (`bard_idle_128_trial.png` ↔ `bard_bg.png`: ① **호박색 눈**, ② **청록 금자수 코르셋**, ③ **언밸런스 프릴 공작깃털 치마**, ④ **붉은 리본 악보 두루마리** 반영 필요)

## 쿼터 리셋 후 제작 대기 (11명 + 바드/배달부 수정)
- **중단 사유**: 이미지 생성 모델 쿼터 소진 (`HTTP 429 RESOURCE_EXHAUSTED`, 약 **4시간 후 리셋 예정**). 재개 시 **서브에이전트당 1회 생성만 호출**해 한도 절약.
- **일러스트(`*_bg.png` / `portrait.png`) 기준 핵심 포인트**:
  - `clockmaker`: 머리 과대·마른 몸 비율 수정 + **청록 크롭 재킷·갈색 바지·황동 회중시계**
  - `cook`: **흰 셔츠·갈색 멜빵·토마토/허브 앞치마·금색 치마·스튜 냄비**
  - `ferryman`: **에메랄드 귀걸이·남색 물결 금자수 앞트임 치마·파란 유리구슬 나침반·굵은 땋은 머리**
  - `giant`: **보라 금자수 코트·붉은 땋은 머리·돌 망치 끝 작은 의자 참**
  - `guide`: **청록 후드 망토 금자수 별·황금 나침반 지팡이·허리 미니 등불** (기존 갈색 뭉침 개선)
  - `hunter`: **녹색/황금 눈·청록 망토 금자수·크로스보우·화살통** (`portrait.png`)
  - `librarian`: **초록 눈·은발 올림머리+금빛 잎 핀·안경·크림 망토·남보라 주름 치마·빨간 리본 고서**
  - `potter`: **올리브 셔츠·물감 튄 적갈색 앞치마(스펀지·천)·청자/금박 그릇** (기존 갈색 단조로움 개선)
  - `rabbit`: **보라 눈·보라/분홍 달구름 기모노+바지·털 부츠·나무 떡메**
  - `swordsman`: **갈색/호박 눈·남색 언더컷 쇼트컷·은빛 견갑·금자수 파란 코트자락·날개 장검**
  - `witch`: **분홍/자주 눈·천문 시계 보라 모자·자주색 금자수 코트·마법서** (`portrait.png`)
