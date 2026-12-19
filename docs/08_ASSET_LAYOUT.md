# 08. 폴더·에셋 공유 규칙 (Claude·GPT 공통)

현재 기준 구조다. 새 폴더를 만들지 않고 **같은 경로·같은 파일명에 덮어쓴다**. 이력은 git에 남는다.

```
assets/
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
  fx/                      이펙트 시트 (아직 없음)
  title/                   타이틀 원화·로고·열쇠구멍 전환용
  audio/                   BGM·효과음 (tools/audio/make_audio.js로 생성) [Claude]
  fonts/  icon/
  _archive/guests/         옛 손님 일러 (삭제 금지, 참조만)
  slice_report.txt         슬라이서 검수 결과
```

## 규칙
1. **GPT는 `sheets/`, `portrait.png`, `backgrounds/`, `fx/`, `ui/` 원본만 덮어쓴다.** `cuts/`, `frames.json`, `audio/`, `*.swift`, `tools/`는 건드리지 않는다.
2. **Claude는 시트를 수정하지 않는다.** 불합격은 `07_GPT_REQUESTS.md`에 올린다.
3. 시트 파일명은 `idle|walk|attack|hit|down.png` 고정(접두어 없음). 몬스터도 폴더로 구분한다.
4. 수정 요청은 **새 버전 폴더·`_v2` 파일 금지**, 덮어쓰기. 이전 안이 필요하면 git에서 꺼낸다.
5. 새 에셋 종류가 필요하면 위 구조에 먼저 한 줄 추가하고 만든다.
6. 시트를 바꾸면 Claude가 `swift tools/art/slice_sheets.swift`를 다시 돌린다.
7. `_archive/guests`는 삭제·이동 금지(대표 지시).
