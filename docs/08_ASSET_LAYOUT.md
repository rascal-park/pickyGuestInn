# 08. 폴더·에셋 공유 규칙 (Claude·GPT 공통)

현재 기준 구조다. 이력은 git에 남는다.

## 시안과 확정안 (2026-12-22 대표 지시)

| 단계 | 폴더 | 담당 | 할 일 |
|---|---|---|---|
| 1. 시안 | `assets/test/<분류>/` | GPT | 새 그림과 수정안은 모두 여기에 올린다. 비교안은 `_a`, `_b`, `_c`로 나눈다 |
| 2. 승인 | | 대표 | 시안을 보고 고르거나 수정을 요청한다 |
| 3. 확정 | `assets/production/<분류>/` | GPT | **승인된 것만** 최종 규격과 최종 파일명으로 옮긴다. `_a` 같은 꼬리표는 뗀다 |
| 4. 앱 연결 | `assets/characters`, `ui`, `fx` 등 아래 구조 | Claude | 확정안의 규격을 확인하고 복사해 앱에 연결한다 |

- `test`와 `production`에 나눠 넣는 일은 GPT가 한다. Claude는 분류하지 않는다.
- 분류 이름은 앱 폴더와 같게 쓴다: `characters`, `monsters`, `backgrounds`, `ui`, `fx`, `title`, `icon`, `codex`. 예: `assets/test/fx/fx_skill_tailor@3x.png`
- 분류 폴더마다 `index.json`을 두고 파일명, 크기, `status`를 적는다. 시안은 `awaiting-approval`, 확정안은 `approved`와 승인 날짜(`approvedAt`)를 쓴다. 쓰지 않기로 한 옛 시안은 `superseded`로 바꾼다.
- 대표 승인 없이 `production`에 올리지 않는다. 승인 기록이 없으면 Claude도 앱에 연결하지 않는다.
- 확정안을 고칠 때도 `test`에서 다시 시작한다. 승인되면 `production`의 같은 파일명에 덮어쓴다.
- 떨어진 시안은 지워도 된다. 확정된 시안은 `production`으로 옮기고 `test`에 남기지 않는다.
- 규격이 맞지 않으면 Claude가 그림을 고치지 않고 `07_GPT_REQUESTS.md`에 적어 돌려보낸다.
- 이 규칙 이전에 앱에 들어간 그림은 그대로 두고, 바꿀 때부터 이 순서를 따른다.

## 폴더 구조

```
assets/
  test/                    시안. 앱이 읽지 않음      [GPT]
  production/              대표 승인을 받은 확정안    [GPT]
  screenshot_test/         앱 화면 캡처와 디자인 통일 점검표. 앱이 읽지 않음 [Claude, tools/capture로 자동 생성]
  STYLE.md                 24색·4등신 도트 규칙 (원화·도트 공통 기준)
  characters/<hunter|tailor|witch|innkeeper>/
      portrait.png         최종 원화(여관 배경)       [GPT]
      sheets/              모션 시트 idle·walk·attack·hit·down(.png) [GPT]
      cuts/                슬라이서가 자른 컷         [Claude, 자동 생성]
      frames.json          컷 수·칸 크기·바닥선       [Claude, 자동 생성]
  monsters/<slime|slime_warrior|slime_mage|slime_king>/
      sheets/  cuts/  frames.json                     (동일 규칙, 일러 없음)
  backgrounds/             전투·여관 배경 (납품 대기, docs/07 참고) [GPT]
  ui/  ui/native/          UI 부품, 앱에 들어가는 작은 도트
  ui/skin/                 카드 틀·창·버튼·배경·카드 아이콘. `node tools/art/gen_ui.js`가 자동 생성(직접 고치지 않음). 창은 모두 `InnSkin.swift`의 `InnModal`·`InnAsk`로 띄운다 [Claude]
  fx/                      이펙트 시트 (아직 없음)
  title/                   타이틀 원화·로고·열쇠구멍 전환용
  audio/                   BGM·효과음 (tools/audio/make_audio.js로 생성) [Claude]
  fonts/  icon/
  slice_report.txt         슬라이서 검수 결과
```

## 규칙
1. **GPT는 `assets/test/`에 올리고, 승인된 것만 `assets/production/`으로 옮긴다.** 앱이 읽는 나머지 폴더와 `cuts/`, `frames.json`, `audio/`, `*.swift`, `tools/`는 건드리지 않는다.
2. **Claude는 시트를 수정하지 않는다.** 불합격은 `07_GPT_REQUESTS.md`에 올린다.
3. 시트 파일명은 `idle|walk|attack|hit|down.png` 고정(접두어 없음). 몬스터도 폴더로 구분한다.
4. `production`과 앱 폴더에는 **새 버전 폴더·`_v2` 파일 금지**, 같은 파일명에 덮어쓰기. 이전 안이 필요하면 git에서 꺼낸다.
5. 새 에셋 종류가 필요하면 위 구조에 먼저 한 줄 추가하고 만든다.
6. 시트를 바꾸면 Claude가 `swift tools/art/slice_sheets.swift`를 다시 돌린다.
7. 옛 손님 그림과 옛 전투 이펙트는 대표 확인 뒤 지웠다(2026-12-22). 필요하면 Git `6d48f1f`에서 꺼낸다.

## 백업과 픽셀랩 그림 (2026-12-23, 대표 지시)

- `assets/ui/pixellab/`: 픽셀랩으로 만든 카드·소품 46개의 원본. `gen_ui.js`가 `assets/ui/skin/`으로 복사한다.
- `assets/backup/effects/`: 지금 앱의 이펙트 전체(`baked/` 그림과 표, `code/` 그리는 코드). 앱에는 들어가지 않는다.
- `assets/backup/items/`: 픽셀랩으로 바꾸기 전의 카드 그림 17장과 그때의 `gen_ui.js`.

## 전투 이펙트 (Claude 담당, 2026-12-22부터)

- 그림은 코드로 그린다: `docs/battle-preview/fx-engine.js`(붓), `fx-new.js`·`fx-guests.js`(손님·시너지), `fx-foes.js`(몬스터·보스·상태), `fx-scene.js`(누가 언제 어디서).
- 눈으로 보는 곳: `docs/battle-preview/fx-compare.html` (앱에 들어간 이펙트를 모두 재생).
- 고친 뒤 `node tools/art/bake_fx.js` → `assets/fx/baked/`의 그림과 표, `ios/native-assets.txt`의 `fxb_` 줄이 새로 써진다. `node tools/art/check_fx.js all`로 확인한다.
- 새 도트 이펙트(시안, 스킬과 시너지만): `node tools/art/bake_dot.js` → `assets/fx/dot/`(같은 조각 이름, `fxd_`). 앱 테스트 메뉴의 "새 도트 이펙트로 바꾸기"를 켜면 이쪽을 쓴다. 여기 없는 조각은 기존 그림을 쓴다.
- 앱에서 트는 코드는 `BattleFx.swift`(시트와 재생)와 `BattleScene.swift`의 `fx(...)`. `baked/` 안의 그림을 손으로 고치지 않는다.

## 몬스터·문 화풍 시안 (Claude, 2026-12-22. 앱에 적용함)

- 보는 곳: `docs/battle-preview/style-compare.html` (지금과 시안을 나란히 재생). 몬스터 30종, 보스 11종, 방문 12종.
- 슬라임 3종·슬라임킹과 문은 코드로 새로 그렸다: `style-draw.js`, `style-doors.js`.
- 새벽 문 수호자는 입체로 깎아 도트로 굽는다: `node tools/art/guardian_render.js` (페이즈 3개, 전환 동작 2개, 약 1분).
- 나머지 36종은 앱 원화를 손님과 같은 점 크기로 다시 찍는다: `node tools/art/restyle_monsters.js [이름…]`. 원화나 화면 높이(`MonsterArt.swift`)가 바뀌면 표의 `h`를 맞추고 다시 돌린다.
- 구운 시트는 `docs/battle-preview/style-monsters/`. 손으로 고치지 않는다.
- 앱에 넣기: `node tools/art/pack_monsters.js` → `assets/monsters/<이름>/pixel/`, `assets/doors/`, `MonsterArt.swift`, `ios/native-assets.txt`의 몬스터·문 줄이 새로 써진다. 이어서 `swift tools/art/gen_body_width.swift`.
- 예전 문 그림은 `docs/battle-preview/old-doors/` (비교 페이지용).

## 타이틀 (Claude, 2026-12-23 확정, 앱에 적용)

- **확정(2026-12-23): 6번 "네 사람의 밤".** 앱 그림은 `assets/title/stage/`, 움직임은 `ios/PickyGuestsInn/TitleStage.swift`. `title_six*`가 정식 타이틀, `title_hall*`·`title_cast_*`가 1-1 난롯가 연주회다. 테스트 메뉴 맨 위 스위치(`inn.title.concert`)로 바꾸며, 배포 빌드는 언제나 6번이다. 이전 타이틀 `title_v5_inn.png`, `logo_sign.png`는 앱에서 빠졌다.
- 배경 원본 오른쪽 아래의 제미나이 별 표시는 `tools/art/title_clean_star.js`로 벗겨 냈다(`v5/four.png`, `v5/inn.png`).
- 음악도 그림을 따라간다: 6번은 `bgm_title_night`, 1-1은 `bgm_title`.
- 최신 시안: `docs/title-preview/v7.html`(난롯가 연주회 4종과 이전 6번, 로고·버튼은 이전 것). 웃는 얼굴 `v5/cast/*_smile_*.png`는 타이틀 전용이고 앱 그림은 바꾸지 않았다.
- 6차: `docs/title-preview/v6.html`(6번 그림에 로고·버튼 5종, 1번 변형 5종). 로고와 버튼은 `title-ui.js`가 그린다.
- 5차: `docs/title-preview/v5.html`(5차 시안 7종). 배경은 대표님이 제미나이로 뽑은 `v5/inn.png`와 `v5/four.png`(손님 포함)이고, 불·촛불·문밖·손님 빛은 `title-v5.js`가 그린다.
- 4차: `docs/title-preview/v4.html`(4차 시안 10종, 이어하기 있음·없음). 방은 `tools/art/title_render/`가 입체로 만들어 `docs/title-preview/v4/`에 도트로 굽는다.
  - 손님 그림 준비: `BIG=1.25`, `1.42`, `1.7`로 각각 `OUT=<폴더>/<배율> node tools/art/unify_guests.js innkeeper rabbit hunter dragon`을 실행한다.
  - 굽기: `bash tools/art/title_render/run.sh <폴더> 384 [장면 이름]`. 방과 손님 자리는 `scenes.swift`에서 고친다.
- 3차: `docs/title-preview/v3.html`(3차 시안 6종, 통일안 손님). 손님 그림은 `cast/`이고 `BIG=1.42 OUT=<폴더> node tools/art/unify_guests.js`로 만든다.
- 1차 시안: `docs/title-preview/index.html`. 배경은 `title-draw.js`가 그리고 손님은 앱 그림을 쓴다.

## 손님 도트 통일안 (앱에 적용함)

- 규격, 키, 새 그림 넣는 순서는 [42번 문서](42_GUEST_ART_UNIFIED.md)를 본다.
- 바꾸기 전 그림은 `assets/characters/old/<id>/`에 그대로 있다. `unify_guests.js`가 이 그림을 읽으므로 지우지 않는다.
- 앱에 넣기: `node tools/art/apply_guests.js` → `assets/characters/<id>/`와 `GuestArt.swift`가 새로 써진다. 이어서 `swift tools/art/gen_body_width.swift`.

- `assets/test/characters/_cutout/`: 원화에서 인물만 오린 그림. `tools/art/cutout.swift`로 만듭니다.
- `docs/guest-preview/index.html`, `game/`: **인게임 통일안**. `tools/art/unify_guests.js`가 `assets/characters/old/<id>/cuts/`의 인게임 그림을 여관주인 기준으로 외곽선·점 크기·머리 비율·색감을 맞춰 만듭니다. 도공·배달부·뱃사공·음유시인은 16자세 시트(`poses/sheet16/<id>.png`)를 `tools/art/cut_sheet16.js`로 자릅니다. `poses/<id>.png`와 `cut_poses.js`는 예전 6자세용입니다.
- `docs/guest-preview/<id>.png`, `<id>2.png`, `bust/`: `tools/art/gen_guests.js`가 일러에서 만든 그림. 인게임에는 쓰지 않기로 했고, 타이틀·아이콘 시안에만 씁니다.
- `docs/title-preview/v2.html`, `docs/icon-preview/v2.html`: 이 그림을 쓴 타이틀·아이콘 2차 시안.
