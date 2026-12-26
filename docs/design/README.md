# 디자인 데스크 (AI 톡 ↔ 안티그라비티)

AI 톡의 스튜디오 방이 디자이너 직무의 일을 여기로 넘깁니다.

- `inbox/` — 앱이 쓴 작업 요청서. 안티그라비티에서 이 프로젝트 폴더를 열고 요청서를 읽고 작업하세요.
- `outbox/` — 같은 이름의 파일로 답변을 저장하면 채팅방에 자동으로 나타납니다.

안티그라비티 에이전트에게 이렇게 말하면 됩니다:

> docs/design/inbox 에서 아직 outbox에 답변이 없는 요청서를 모두 읽고, 지시대로 작업한 뒤 같은 이름으로 outbox에 답변을 저장해 줘.

## 시안은 허브 한 곳에

새 시안은 HTML을 따로 만들지 않고 `art_hub.html`에 탭으로 넣습니다. 받은 이펙트는 `python3 docs/design/cut_effects.py <파일 이름>`으로 자른 뒤 넣습니다(Pillow, numpy 필요). 메뉴, 첫 화면, 프롬프트 탭, 타이틀과 이펙트 탭은 `python3 docs/design/hub_sections.py`(Pillow 필요)가 다시 만듭니다.

| 허브 탭 | 프롬프트 원본 | 받은 그림을 두는 곳 |
|---|---|---|
| 스킬·시너지 | `effect_prompts.py` | `assets/incoming/fx-ult`, `fx-five` |
| 카드·소품 | `item_prompts.py` | `assets/incoming/relic-dot`, `card-dot` |
| 겨울 스킨 | `skin_prompts.py` | `assets/incoming/skin-winter` |
| 빙결 4인 | `ice_prompts.py` | `assets/incoming/ice` |

검수에 통과한 그림만 넣습니다. 허브에 적힌 저장 이름으로 넣고 `hub_sections.py`를 다시 돌리면 상태가 "완료"로 바뀝니다.

파일이 커서 `python3 -m http.server 8791 --bind 127.0.0.1 --directory docs/design`을 켠 뒤 `http://localhost:8791/art_hub.html`로 봅니다.
