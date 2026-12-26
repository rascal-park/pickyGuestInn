# 00. 지금 상황 (2026-12-24)

작업을 이어받는 사람은 이 문서부터 읽는다. 큰 일이 끝날 때마다 Claude 가 고친다.

## 역할

- 대표: 방향 결정, 시안 승인
- **안티그래비티: 메인 디자이너, 픽셀아트** (2026-12-24부터. 이전 담당 GPT·Codex 의 요청서는 정리함)
- Claude: 총괄 PD, 기획, 레벨, 문구, 소리, 코드, 받은 그림 가공과 앱 적용

## 앱에 들어 있는 것

- **15밤 여정**(3구역 × 5밤, 문지기 5·10·14밤), 시너지 5단계, 루미에의 무작위 시너지, 새 등불 보상: [game/02](game/02_FIFTEEN_NIGHTS.md)
- 손님 17명, 몬스터 75종(방마다 4종과 보스), 방 15곳, 카드 90장, 소품 42개, 난이도 6단계, 방명록과 관찰 일지
- 손님 도트 17명, 타이틀 "네 사람의 밤", 배경음악과 효과음 전체, 전투 이펙트(테스트 메뉴에서 새 도트 이펙트로 바꿔 볼 수 있음)
- 새벽 문 수호자 새 그림(3단계).
- 몬스터·보스·맵·여관 안 배경은 `art-src/monster-75` 시안 그림, 문 고르는 화면은 `art-src/door-corridor` 의 복도와 문 17개 (2026-12-24, 대표 승인)
- **이펙트는 이전 것 그대로다.** 시안의 새 몬스터 이펙트와 문 이펙트는 대표 지시로 넣지 않았다. 새 보스 4종은 비슷한 보스의 이펙트를, 새 몬스터는 비슷한 것의 소리를 빌려 쓴다. 음악은 방마다 한 곡씩 있다(docs/art/04).
- 새 네 번째 몬스터의 도움 능력(동료 방어·회복·강화·가속, 붙잡기)은 아직 없다. 지금은 평범하게 싸운다.
- 수상한 문은 넷에 한 번 그 구역의 몬스터 방으로 이어진다.

## 시안

| 시안 | 보는 곳 | 상태 |
|---|---|---|
| 몬스터 60종과 보스 14종의 동작, 이펙트 | `art-src/monster-75/motions.html` | 동작은 앱에 넣음, 이펙트는 시안만 |
| 방 15곳과 여관 안 4곳 맵 | `art-src/monster-75/maps.html` | 앱에 넣음 |
| 문 18개와 복도 | `art-src/door-corridor/index.html` | 앱에 넣음(움직이는 문 효과 빼고). 맡김방 문은 상점 개선 때 쓸 상점 문이라 아직 안 씀 |
| 손님 17명 128 규격 | `art-src/characters-128/index.html` | 여관주인이 합격선 |
| 새벽 문 수호자 | `art-src/dawn-boss-trial/index.html` | 앱에 넣음 |

## 다음 할 일

1. 대표: 15밤을 직접 플레이하고 난이도 느낌 확인
2. 다섯 시너지 전용 이펙트 그림을 안티그래비티에게 맡길지 결정(지금은 있는 이펙트를 겹쳐 씀)
3. 상점 개선(맡김방 문 사용), 새 이펙트 적용 여부
4. 출시까지 남은 일은 [ops/01_RELEASE_PLAN.md](ops/01_RELEASE_PLAN.md)

## 시안 페이지 여는 법

저장소 루트에서 아래를 켠 뒤 브라우저로 `http://127.0.0.1:8791/art-src/monster-75/motions.html` 을 연다. 파일을 바로 열면 그림이 나오지 않는다.

```bash
python3 -m http.server 8791 --bind 127.0.0.1
```

## 정리한 파일 (2026-12-27, 출시 전 정리)

- 앱, 도구, 디자인 허브가 읽지 않는 옛 그림 204개와 `pad_items.js`를 저장소 밖 `../pickyGuestInn_보관_2026-12-27/` 로 옮겼다. 목록은 그 폴더의 `README.md` 에 있다.
- 남긴 것: 확정 원본, 겨울 스킨과 빙결 자료, 아직 정하지 않은 문 안내판 시안(`door-frame-v2`), 앱에서 뺀 노래 원본.

## 정리한 파일 (2026-12-24)

- 앱도 도구도 읽지 않는 옛 그림, 시안 페이지, GPT 요청서를 저장소 밖 `../pickyGuestInn_보관_2026-12-24/` 로 옮겼다. 폴더 구조는 그대로다.
- 대부분은 Git `cc11251` 에도 있다: `git show cc11251:<경로>`. **보관 폴더에만 있는 것**: `assets/test/characters/courier/`, `assets/test/characters/index.json`, `docs/20_REQUEST_GPT_DESIGN.md`, `docs/battle-preview/REMAINING_ATTACKS_HANDOFF.md`, `docs/courier-redraw/`, `docs/journey-summary-preview/`, `docs/room-card-preview/`, 그리고 커밋 뒤에 고쳐진 GPT 문서 4개(04, 30 작업표, 37, 원거리 평타 인계).
- 코드 주석에 나오는 `docs/13`, `docs/30 C-25`, `docs/…-preview/HANDOFF.md` 같은 옛 이름은 `cc11251` 에서 찾는다. 이 경로들은 주석에 "(git cc11251)" 로 표시해 두었다.

## 폴더 개편 (2026-12-24)

- 문서를 `docs/game`, `docs/art`, `docs/ops` 로 나누고 번호를 새로 매겼다. 옛 번호와 새 번호는 [README.md](README.md) 끝의 표에 있다.
- 시안 폴더 8개는 `docs/` 에서 `art-src/` 로 옮겼다. 도트 화풍 기준은 [art/02_STYLE.md](art/02_STYLE.md) 이다.
- `assets/ui` 는 화면 기준(common, hud, shop, skin)으로 바꿨고, 카드 원본은 `art-src/cards/` 로 옮겼다. 규칙은 [ops/06_ASSET_LAYOUT.md](ops/06_ASSET_LAYOUT.md).
- 옛 09(방)는 game/10 에 합쳤다. game/01 은 아직 옛 3밤 기준이라 game/02(15밤)를 바탕으로 다시 써야 한다.
