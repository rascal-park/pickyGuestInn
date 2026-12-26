# 06. 폴더 규칙 (2026-12-24 개편)

## 그림이 앱에 들어가는 길

1. 안티그래비티가 `assets/incoming/<작업>/` 에 원본을 둔다.
2. Claude 가 자르고, 배경을 지우고, 발밑을 맞춰 `art-src/<작업>/` 에 시안 페이지를 만든다. 캐릭터를 다시 그리지 않는다.
3. 대표가 시안을 승인한다.
4. Claude 가 아래 앱 폴더와 `ios/native-assets.txt` 에 넣는다. 앱에 들어간 원본은 `incoming` 에서 치운다.

`_v2` 같은 새 폴더를 만들지 않는다. 앱 폴더에서는 같은 이름에 덮어쓴다. 이전 것은 Git 에서 꺼낸다.

## 폴더

```text
AGENTS.md              안티그래비티 작업 안내
assets/                앱에 들어가는 그림·소리만 둔다
  incoming/            새 그림 받는 곳. 앱이 읽지 않음          [안티그래비티]
  characters/<id>/     cuts/ 전투 컷, 전신 그림
  monsters/<id>/       pixel/ 전투 컷                           [pack_monsters.py 가 만듦]
  doors/               방문 door_<방 id>.png (아래 "문 그림" 참고)
  backgrounds/         전투 배경
  title/stage/         타이틀
  ui/common/           여러 화면이 같이 쓰는 버튼, 슬롯, 틀, 도장
  ui/hud/              전투 화면 부품(hud_*), 시너지 그림(synergy_*)
  ui/shop/             로벨 상점
  ui/skin/             창, 버튼, 카드 완성본. 손으로 고치지 않음  [gen_ui.js 가 만듦]
  fx/baked/ fx/dot/    전투 이펙트, 새 도트 이펙트              [bake_fx.js, bake_dot.js 가 만듦]
  audio/ fonts/ icon/
art-src/               앱이 읽지 않는 원본과 시안. 도구가 읽으므로 지우지 않는다
  <작업>/              시안 페이지와 원본(monster-75, door-corridor, title-preview 등)
  cards/pixellab/      회복·강화 표시 5개의 원본               [gen_ui.js 가 읽음]
docs/                  문서. 00_STATUS, README 아래에
  game/                기획: 규칙, 밸런스, 방, 이야기
  art/                 아트: 분위기, 도트 화풍(02_STYLE), 그림 요청, 소리
  ops/                 운영: 출시, 업데이트, 스킨샵, 빌드, 폴더 규칙
  design/inbox/ outbox/  대표를 거쳐 오가는 디자인 요청서와 답변
ios/                   앱. 담을 그림 목록은 native-assets.txt
tools/                 그림, 소리, 밸런스 도구
```

- `assets/` 에는 앱에 들어가는 것만 둔다. 원본·시안은 `art-src/`, 글은 `docs/`.
- 폴더 이름은 화면이나 용도로 짓는다. 만든 도구 이름(pixellab 등)은 `art-src/` 안에서만 쓴다.

## 문 그림

원본은 `art-src/door-corridor/doors/NN.png` 이다. 번호는 복도 그림 안의 자리이고 `doors.json` 의 순서와 같아 시안 페이지가 번호로 읽는다. 앱에는 같은 그림을 `assets/doors/door_<방 id>.png` 로 복사한다.

| 원본 | 앱 | 원본 | 앱 | 원본 | 앱 |
|---|---|---|---|---|---|
| 00 | door_slime | 06 | door_mountain | 12 | door_library |
| 01 | door_graveyard | 07 | door_dock | 13 | door_rooms |
| 02 | door_antNest | 08 | door_clocktower | 14 | door_dawn |
| 03 | door_wolfDen | 09 | door_abyss | 15 | 맡김방 문(아직 안 씀) |
| 04 | door_mushroom | 10 | door_frost | 16 | door_rest |
| 05 | door_plains | 11 | door_theater | 17 | door_mystery |

## 다시 만드는 명령

| 만드는 것 | 명령 | 읽는 원본 |
|---|---|---|
| 카드, 창, 버튼 | `node tools/art/gen_ui.js` | `art-src/cards/pixellab`, `art-src/battle-preview/style-*.js`, `art-src/title-preview/title-draw.js` |
| 카드·소품 그림 124개 | `tools/art/items/` 의 `make.py` → `fix.py` → `install.py` | `assets/incoming/relic-dot`, `assets/incoming/card-dot` |
| 몬스터 | `python3 tools/art/pack_monsters.py` 뒤에 `swift tools/art/gen_body_width.swift` | `art-src/monster-75/sprites` |
| 전투 이펙트 | `node tools/art/bake_fx.js`, 확인은 `node tools/art/check_fx.js all` | `art-src/battle-preview/fx-*.js` |
| 새 도트 이펙트 | `node tools/art/bake_dot.js` | `art-src/art-compare-preview/fx` |
| 타이틀 | `node tools/art/title_bake.js assets/title/stage` | `art-src/title-preview/v7.html` |
| 128 수호자 | `art-src/dawn-boss-trial/make/export_app.py` | `art-src/dawn-boss-trial` |
| 몬스터 75종 시안 | `art-src/monster-75/make/run.sh` | 받은 원본 시트 |

`art-src/` 의 시안 폴더도 위 도구가 읽으므로 지우지 않는다.

- 소리: `tools/audio/`. 듣는 곳은 `art-src/sound-preview/index.html`.
- 몬스터 75종의 원본 시트 15장은 저장소에 없다. 자른 그림은 `art-src/monster-75/cells`, `art-src/monster-75/maps` 에 있다.
