# 08. 폴더 규칙

## 그림이 앱에 들어가는 길

1. 안티그래비티가 `assets/incoming/<작업>/` 에 원본을 둔다.
2. Claude 가 자르고, 배경을 지우고, 발밑을 맞춰 `docs/<작업>/` 에 시안 페이지를 만든다. 캐릭터를 다시 그리지 않는다.
3. 대표가 시안을 승인한다.
4. Claude 가 아래 앱 폴더와 `ios/native-assets.txt` 에 넣는다. 앱에 들어간 원본은 `incoming` 에서 치운다.

`_v2` 같은 새 폴더를 만들지 않는다. 앱 폴더에서는 같은 이름에 덮어쓴다. 이전 것은 Git 에서 꺼낸다.

## 폴더

```text
AGENTS.md            안티그래비티 작업 안내
assets/
  incoming/          새 그림 받는 곳. 앱이 읽지 않음        [안티그래비티]
  characters/<id>/   cuts/ 전투 컷, 전신 그림
  monsters/<id>/     pixel/ 전투 컷                         [pack_monsters.js 가 만듦]
  doors/             방문                                   [pack_monsters.js 가 만듦]
  backgrounds/       전투 배경
  title/stage/       타이틀
  ui/skin/           창, 버튼, 카드 그림                    [gen_ui.js 가 만듦]
  ui/native/ ui/pixellab/ ui/lobel-shop/   gen_ui.js 가 읽는 원본과 작은 그림
  ui/battle-hud/ ui/synergy/   전투 화면 부품, 시너지 그림
  fx/baked/ fx/dot/  전투 이펙트, 새 도트 이펙트            [bake_fx.js, bake_dot.js 가 만듦]
  audio/ fonts/ icon/
docs/                번호 문서와 시안. 목록은 docs/README.md
ios/                 앱. 담을 그림 목록은 native-assets.txt
tools/               그림, 소리, 밸런스 도구
```

## 다시 만드는 명령

| 만드는 것 | 명령 | 읽는 원본 |
|---|---|---|
| 카드, 창, 버튼 | `node tools/art/gen_ui.js` | `assets/ui/native`, `assets/ui/pixellab`, `docs/battle-preview/style-*.js`, `docs/title-preview/title-draw.js` |
| 몬스터, 문 | `node tools/art/pack_monsters.js` 뒤에 `swift tools/art/gen_body_width.swift` | `docs/battle-preview/style-monsters`, `docs/dawn-boss-trial/app` |
| 전투 이펙트 | `node tools/art/bake_fx.js`, 확인은 `node tools/art/check_fx.js all` | `docs/battle-preview/fx-*.js` |
| 새 도트 이펙트 | `node tools/art/bake_dot.js` | `docs/art-compare-preview/fx` |
| 타이틀 | `node tools/art/title_bake.js assets/title/stage` | `docs/title-preview/v7.html` |
| 128 수호자 | `docs/dawn-boss-trial/make/export_app.py` | `docs/dawn-boss-trial` |
| 몬스터 75종 시안 | `docs/monster-75/make/run.sh` | 받은 원본 시트 |

이름에 preview 가 붙은 docs 폴더도 위 도구가 읽으므로 지우지 않는다.

- 소리: `tools/audio/`. 듣는 곳은 `docs/sound-preview/index.html`.
- 몬스터 75종의 원본 시트 15장은 저장소에 없다. 자른 그림은 `docs/monster-75/cells`, `docs/monster-75/maps` 에 있다.
