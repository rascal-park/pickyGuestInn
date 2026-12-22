# 문서 안내

번호 붙은 문서가 **현재 기준**이다. 문서와 코드가 다르면 문서를 먼저 고치고 코드를 맞춘다.

| 문서 | 내용 | 누가 주로 보나 |
|---|---|---|
| [01_GAME_DESIGN.md](01_GAME_DESIGN.md) | 게임 소개, 핵심 재미, 여정 구조와 수치, 로드맵, 스토리, 과금, 테스트 질문, 결정 대기 목록 | 대표, 기획 |
| [02_BATTLE_RULES.md](02_BATTLE_RULES.md) | 현재 전투 규칙 초안(자동 전투, 시너지, 슬라임 4종) | 기획, 개발 |
| [03_UI.md](03_UI.md) | 화면별 구성, 모달, 글꼴, 소리 | 기획, 개발, 아트 |
| [04_ART_GUIDE.md](04_ART_GUIDE.md) | 아트 방향, 도트 파이프라인, 캐릭터 규격, 에셋 위치 | 아트(GPT), 개발 |
| [05_IOS_BUILD.md](05_IOS_BUILD.md) | iPhone 실행, TestFlight, 빌드 확인 순서 | 개발 |
| [06_PROTOTYPE_PLAN.md](06_PROTOTYPE_PLAN.md) | 프로토타입 범위, 순서, 원칙 | 개발 |
| [07_GPT_REQUESTS.md](07_GPT_REQUESTS.md) | GPT 디자인 요청서(배경·이펙트·UI 규격, 수락 기준) | GPT, 대표 |
| [30_RELEASE_PLAN.md](30_RELEASE_PLAN.md) | **출시 총괄 계획**: 역할, 출시 품질 기준, 단계별 작업과 통과 기준 | 전원 |
| [31_SKILL_SYNERGY_REWORK.md](31_SKILL_SYNERGY_REWORK.md) | **마나·스킬·시너지·인연과 카드·소품 규칙** (승인, 코드 반영), 수치 원본은 `tools/balance/design.json` | 전원 |
| [32_NIGHT_LEVEL_BALANCE.md](32_NIGHT_LEVEL_BALANCE.md) | **난이도와 몬스터 수**: 계산 결과와 앱 적용 후보 | 개발, 대표 |
| [38_BOSS_TELEGRAPH.md](38_BOSS_TELEGRAPH.md) | **보스 공격 예고**: 표시 4종, 보스별 표, 끊기·도발, 최종 보스 3단계 연출 (앱 적용, 그림은 임시) | 전원 |
| [36_UPDATE_ROADMAP.md](36_UPDATE_ROADMAP.md) | **출시 이후 업데이트**: 손님 30명, 시너지 6종 (출시 범위 아님) | 전원 |
| [33_GPT_REQUEST_COMBAT_REWORK.md](33_GPT_REQUEST_COMBAT_REWORK.md) | **GPT 작업 요청서**: 스킬 이펙트, 체력·마나 바, 추가 작업 | GPT, 대표 |
| [39_PLAYTEST_REWORK.md](39_PLAYTEST_REWORK.md) | **플레이 의견 개편안**: 등불, 방명록·관찰일지, 카드 4등급, 소품, 배웅, 루미에 시너지 2개 (승인, 코드 반영) | 전원 |
| [40_SKIN_SHOP_PLAN.md](40_SKIN_SHOP_PLAN.md) | **스킨샵 구성안**: 파는 곳 비교, 화면, 가격, 정할 것 (출시 직전 단계로 미룸) | 대표, 전원 |
| [41_SOUND_PLAN.md](41_SOUND_PLAN.md) | **소리 개편 목록**: 배경음악 28곡, 손님별 효과음 72개, 몬스터·전투·화면 효과음, 4인 전투의 겹침 정리, 관찰 일지에서 곡 듣기 (진행 중) | 대표, 개발 |
| [42_GUEST_ART_UNIFIED.md](42_GUEST_ART_UNIFIED.md) | **손님 도트 통일안**: 앱에 들어간 그림의 기준, 키 표, 예전 그림 위치, 새 그림 넣는 순서 | GPT, 개발 |
| [37_GPT_REQUEST_GUEST_REDRAW.md](37_GPT_REQUEST_GUEST_REDRAW.md) | **GPT 작업 요청서**: 음유시인·배달부·도공·뱃사공 도트 다시 그리기 | GPT, 대표 |
| [34_DESIGN_ASSET_AUDIT.md](34_DESIGN_ASSET_AUDIT.md) | GPT의 에셋 정리 인계와 Claude 처리 결과 | GPT, 개발 |
| [35_RELEASE_CONTENT_LIST.md](35_RELEASE_CONTENT_LIST.md) | **출시 콘텐츠 목록**: 카드·소품·선택지 ID, 쓸 그림과 새로 그릴 그림, 문 규격 | 전원 |
| [08_ASSET_LAYOUT.md](08_ASSET_LAYOUT.md) | **폴더 구조와 Claude·GPT 공유 규칙** (시안 `test` → 승인 → 확정 `production`, 담당 구분) | 전원 |

- 지난 기획·아트 기록은 git 이력에 있다.

## 문서 규칙

- 새 기획은 기존 번호 문서에 넣는다. 버전마다 새 파일을 만들지 않는다. 바뀐 이력은 git에 남는다.
- 큰 방향 전환으로 문서를 통째로 갈아엎을 때만 옛 문서는 삭제한다(git에 남는다).
- 대표 승인이 필요한 항목은 01의 "결정 대기 목록"에 모은다.
