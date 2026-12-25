# 문서 안내

처음이면 **[00_STATUS.md](00_STATUS.md)** 부터 읽는다. 문서와 코드가 다르면 문서를 먼저 고치고 코드를 맞춘다.

## 폴더

| 폴더 | 내용 |
|---|---|
| `game/` | 기획: 규칙, 밸런스, 방, 이야기 |
| `art/` | 아트: 분위기, 도트 화풍, 그림 요청, 소리 |
| `ops/` | 운영: 출시, 업데이트, 스킨샵, 빌드, 폴더 규칙 |
| `design/inbox/` · `design/outbox/` | 대표를 거쳐 오가는 디자인 요청서와 답변 |

시안 페이지와 그림 원본은 저장소 루트의 `art-src/` 에 있다.

## 지금 일하는 데 쓰는 문서

| 문서 | 내용 |
|---|---|
| [00_STATUS.md](00_STATUS.md) | 지금 상황, 시안 목록, 다음 할 일 |
| [art/03_ART_REQUESTS.md](art/03_ART_REQUESTS.md) | 안티그래비티가 그릴 것 |
| [art/02_STYLE.md](art/02_STYLE.md) | 도트 화풍 기준 |
| [art/01_ART_GUIDE.md](art/01_ART_GUIDE.md) | 분위기, 색, 손님 규격, 권리 |
| [ops/06_ASSET_LAYOUT.md](ops/06_ASSET_LAYOUT.md) | 폴더 규칙, 다시 만드는 명령 |
| [ops/01_RELEASE_PLAN.md](ops/01_RELEASE_PLAN.md) | 출시까지 남은 일과 기준 |
| [ops/05_IOS_BUILD.md](ops/05_IOS_BUILD.md) | 빌드와 TestFlight |

## 게임 규칙 (game/)

| 문서 | 내용 |
|---|---|
| [01](game/01_GAME_DESIGN.md) | 게임 소개. 옛 3밤 기준이라 02를 바탕으로 새로 써야 함 |
| [02](game/02_FIFTEEN_NIGHTS.md) | 15밤, 시너지 4·5단계, 루미에, 등불. 밤 구성은 이 문서가 맞음 |
| [03](game/03_SKILL_SYNERGY.md) | 마나, 스킬, 시너지, 소망과 소원 |
| [04](game/04_PLAYTEST_REWORK.md) | 등불, 배웅, 카드 등급 |
| [05](game/05_NEXT_PLAN.md) | 난이도 단계, 새 카드와 소품, 전투 가독성 |
| [06](game/06_NIGHT_LEVEL_BALANCE.md) · [07](game/07_BALANCE.md) | 밤별 난이도, 밸런스 계산 |
| [08](game/08_BOSS_TELEGRAPH.md) · [09](game/09_BOSS_ELITE_RULES.md) | 보스 예고, 보스와 정예 |
| [10](game/10_AREAS.md) | 방과 몬스터, 관찰 일지 글, 문 이름 규칙 |
| [11](game/11_ECONOMY.md) · [12](game/12_META_PROGRESSION.md) | 골드, 여정 밖의 성장 |
| [13](game/13_BACKSTORY.md) | 이야기 |
| [14](game/14_BATTLE_RULES_DRAFT.md) · [15](game/15_UI_DRAFT.md) | 전투와 화면 초안. 새 규칙은 02~05가 우선 |
| [16](game/16_FUTURE_GUESTS.md) | 출시 뒤 손님 후보 |
| [17](game/17_OLD_CARDS_RELICS.md) · [18](game/18_OLD_D1_CARD_RELIC.md) · [19](game/19_OLD_KEEPER_ROLE.md) · [20](game/20_OLD_INN_BOND.md) · [21](game/21_OLD_D2_REWARD_SHOP.md) | 코드 주석이 가리키는 옛 규칙. 02~05, ops/02와 다르면 그쪽이 맞음 |

## 아트 (art/)와 운영 (ops/)

- 아트: [01 그림 기준](art/01_ART_GUIDE.md) · [02 도트 화풍](art/02_STYLE.md) · [03 그림 요청](art/03_ART_REQUESTS.md) · [04 소리](art/04_SOUND_PLAN.md)
- 운영: [01 출시 계획](ops/01_RELEASE_PLAN.md) · [02 출시 콘텐츠 목록](ops/02_RELEASE_CONTENT_LIST.md) · [03 업데이트](ops/03_UPDATE_ROADMAP.md) · [04 스킨샵](ops/04_SKIN_SHOP_PLAN.md) · [05 빌드](ops/05_IOS_BUILD.md) · [06 폴더 규칙](ops/06_ASSET_LAYOUT.md)

## 문서 규칙

- 새 내용은 기존 번호 문서에 넣는다. 버전마다 새 파일을 만들지 않는다.
- 예전 문서에서 "디자이너"가 맡는다고 적힌 문구 작업은 이제 Claude 가 한다. 그림은 안티그래비티.
- 끝난 요청서는 지운다. 필요하면 Git 에서 꺼낸다.

## 옛 번호 → 새 번호 (2026-12-24)

코드 주석과 옛 대화에 나오는 번호는 아래로 찾는다. 옛 13·20·33·34·44 등은 저장소에 없고 `git show cc11251:docs/...` 로 본다.

| 옛 | 새 | 옛 | 새 | 옛 | 새 |
|---|---|---|---|---|---|
| 01 | game/01 | 14 | game/07 | 32 | game/06 |
| 02 | game/14 | 15 | game/12 | 35 | ops/02 |
| 03 | game/15 | 16 | game/09 | 36 | ops/03 |
| 04 | art/01 | 18 | game/17 | 38 | game/08 |
| 05 | ops/05 | 19 | game/13 | 39 | game/04 |
| 07 | art/03 | 21 | game/18 | 40 | ops/04 |
| 08 | ops/06 | 23 | game/19 | 41 | art/04 |
| 09 · 11 | game/10 | 24 | game/20 | 42 | game/05 |
| 10 | game/16 | 26 | game/21 | 43 | game/02 |
| 12 | game/11 | 30 | ops/01 | 31 | game/03 |
| monster-75/STYLE | art/02 | | | | |
