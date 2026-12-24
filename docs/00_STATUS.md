# 00. 지금 상황 (2026-12-24)

작업을 이어받는 사람은 이 문서부터 읽는다. 큰 일이 끝날 때마다 Claude 가 고친다.

## 역할

- 대표: 방향 결정, 시안 승인
- **안티그래비티: 메인 디자이너, 픽셀아트** (2026-12-24부터. 이전 담당 GPT·Codex 의 요청서는 정리함)
- Claude: 총괄 PD, 기획, 레벨, 문구, 소리, 코드, 받은 그림 가공과 앱 적용

## 앱에 들어 있는 것

- 12밤 여정, 손님 17명, 몬스터 41종, 방 11곳, 카드 90장, 소품 42개, 난이도 6단계, 방명록과 관찰 일지
- 손님 도트 17명, 타이틀 "네 사람의 밤", 배경음악과 효과음 전체, 전투 이펙트(테스트 메뉴에서 새 도트 이펙트로 바꿔 볼 수 있음)
- 새벽 문 수호자 새 그림(3단계). **앱 코드에 넣었고 아직 커밋하지 않음**

## 시안만 있는 것 (앱에 없음)

| 시안 | 보는 곳 | 상태 |
|---|---|---|
| 몬스터 60종과 보스 14종의 동작, 이펙트 | `docs/monster-75/motions.html` | 대표 승인 대기. 대표 말이 있을 때까지 멈춤 |
| 방 15곳과 여관 안 4곳 맵 | `docs/monster-75/maps.html` | 위와 함께 |
| 손님 17명 128 규격 | `docs/characters-128/index.html` | 여관주인이 합격선 |
| 새벽 문 수호자 | `docs/dawn-boss-trial/index.html` | 앱에 넣음 |

앱의 방은 11곳이고 시안은 15곳이다. 새 방 4곳(얼어붙은 고개, 붉은 인형극장, 잊힌 서고, 빈 객실 복도)은 앱에 넣을 때 규칙과 난이도도 함께 만들어야 한다.

## 다음 할 일

1. 안티그래비티: [07_ART_REQUESTS.md](07_ART_REQUESTS.md)의 방문 18개
2. 대표: 몬스터와 맵 시안 승인
3. Claude: 승인되면 몬스터와 맵을 앱에 넣고, 문이 오면 이어서 넣기
4. 출시까지 남은 일은 [30_RELEASE_PLAN.md](30_RELEASE_PLAN.md)

## 시안 페이지 여는 법

저장소 루트에서 아래를 켠 뒤 브라우저로 `http://127.0.0.1:8791/docs/monster-75/motions.html` 을 연다. 파일을 바로 열면 그림이 나오지 않는다.

```bash
python3 -m http.server 8791 --bind 127.0.0.1
```

## 정리한 파일 (2026-12-24)

- 앱도 도구도 읽지 않는 옛 그림, 시안 페이지, GPT 요청서를 저장소 밖 `../pickyGuestInn_보관_2026-12-24/` 로 옮겼다. 폴더 구조는 그대로다.
- 대부분은 Git `cc11251` 에도 있다: `git show cc11251:<경로>`. **보관 폴더에만 있는 것**: `assets/test/characters/courier/`, `assets/test/characters/index.json`, `docs/20_REQUEST_GPT_DESIGN.md`, `docs/battle-preview/REMAINING_ATTACKS_HANDOFF.md`, `docs/courier-redraw/`, `docs/journey-summary-preview/`, `docs/room-card-preview/`, 그리고 커밋 뒤에 고쳐진 GPT 문서 4개(04, 30 작업표, 37, 원거리 평타 인계).
- 코드 주석에 나오는 `docs/13`, `docs/30 C-25`, `docs/…-preview/HANDOFF.md` 같은 옛 이름은 `cc11251` 에서 찾는다.
