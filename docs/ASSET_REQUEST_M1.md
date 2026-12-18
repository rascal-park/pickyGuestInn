# 에셋 요청서 · M1 미니 여정

GPT(아트) 전달용. 기준 화풍: [CHARACTER_STYLE_SPEC_V2.md](CHARACTER_STYLE_SPEC_V2.md), [CHARACTER_ART_DIRECTION_V1.md](CHARACTER_ART_DIRECTION_V1.md). 공통: PNG, 투명 배경, 지정 캔버스 그대로(리사이즈 금지), 같은 동작의 프레임은 같은 캔버스·같은 발 기준점, 2×2 시트는 왼쪽 위부터 행 순서. 납품 메모에 프레임 순서, 권장 재생 속도, 팔레트를 적는다.

현재 앱은 버섯 도깨비와 달빛 나방을 정지 시안(`assets/concepts/prototype-v1/imp.png`, `moth.png`) 한 장으로 움직인다. 아래가 들어오면 교체한다.

| 우선순위 | 대상 | 용도 | 규격 | 동작 | 파일명 |
|---|---|---|---|---|---|
| 1 | 버섯 도깨비 | 밤 전투, 빠른 적 | 2×2 시트, 칸당 512×512 | 걷기 A, 걷기 B, 공격 예고(팔 들기), 피격 | `imp_sheet.png` (각 칸: `imp_walk_01`, `imp_walk_02`, `imp_warn_01`, `imp_hit_01`) |
| 1 | 달빛 나방 | 밤 전투, 숨은 적 | 2×2 시트, 칸당 512×512 | 날갯짓 A, 날갯짓 B, 공격 예고, 피격. 숨은 상태는 코드에서 투명도로 처리하니 따로 그리지 않음 | `moth_sheet.png` |
| 2 | 이끼 슬라임 | 밤 전투 | 2×2 시트, 칸당 512×512 | 이동 압축, 이동 늘림, 공격 예고(몸 압축), 피격 | `slime_sheet.png` |
| 2 | 배웅 유물 아이콘 6종 | 아침 화면, 상단 유물 줄 | 각 128×128, 16비트풍, 2px 외곽선 | 정지 | `relic_scale.png`(작은 비늘), `relic_ice.png`(녹지 않는 얼음), `relic_fletching.png`(깃털 화살), `relic_wick.png`(등불 심지), `relic_score.png`(낡은 악보), `relic_pouch.png`(약초 주머니) |
| 3 | 잠긴 방 표시 | 낮 배치판 | 150×80, 러그 위에 겹칠 자물쇠·먼지 덮개 | 정지 | `room_locked.png` |

필요 시점: 우선순위 1은 M1 플레이 테스트 전, 2~3은 M2 시작 전.
