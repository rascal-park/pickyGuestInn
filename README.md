# Inn the Night (인 더 나이트)

판타지 여관 경영 + 로그라이크 디펜스 게임 기획과 2D 아트 작업물입니다.

## iPhone 네이티브 앱

[SwiftUI·SpriteKit Xcode 프로젝트](ios/PickyGuestsInn.xcodeproj) · [iPhone 실행과 TestFlight 안내](docs/05_IOS_BUILD.md)

타이틀의 **여정 시작**으로 세 밤짜리 로그라이트 여정을 플레이합니다. 카드 4장 중 손님 2명을 골라 출발합니다. 왼쪽에 손님 파티가 줄을 서고 오른쪽에서 몬스터 무리가 몰려오는 자동 전투입니다(여관 앞마당 배경, 손님 16명). 낮에는 손님을 끌어 줄 순서를 정하고 손님을 맞이하며, 아침에는 소원을 이룬 손님을 배웅해 유물을 얻습니다. 화면 구성은 [화면·소리 구성](docs/03_UI.md)에 있습니다. **방명록**에는 만난 손님과 배웅한 손님의 한마디가, **관찰 일지**에는 마주친 몬스터가 기록됩니다. [게임 기획서](docs/01_GAME_DESIGN.md) · [전투 규칙](docs/02_BATTLE_RULES.md) · [아트 가이드](docs/04_ART_GUIDE.md). 첫날 밤 연습(이전 디펜스 방식)과 등불 조합 연습은 설정 화면에 남아 있습니다.

## 첫날 밤 플레이

[프로토타입 열기](game/first-night.html). 타이틀에서 게임을 처음 시작하면 배치와 이웃 조합을 튜토리얼로 익힐 수 있습니다. 가로 화면에서 용과 서리 거인을 하나씩 놓고 **밤 시작**을 누르면 이끼 슬라임 7마리가 등장합니다. 배치할 때 카드로 선택한 유닛의 사거리가 여관 위에 표시됩니다. 결과에는 여관 내구도, 처치, 방어선 타격이 표시되고, **다시 배치**로 같은 웨이브를 비교할 수 있습니다.

[손님 도감](game/guest-roster.html#codex)에서 일러스트와 도트 모션을, [조합 연습](game/guest-roster.html#practice)에서 안내원과 사냥꾼의 조합을 확인할 수 있습니다.

[여섯 손님 비교](game/guest-lineup.html)에서 같은 배율과 바닥선의 도트 및 도감 초상을 확인합니다.

## 폴더
- `docs/` 기획 문서. [문서 안내](docs/README.md)에서 시작합니다. 지난 문서는 `docs/archive/`, 투자자용 발표 자료는 `docs/presentation.html`
- `assets/production/guests/` 기존 및 신규 손님의 현재 도트와 도감 초상
- `assets/production/battle/` 파티 전투 배경, 몬스터 프레임, UI, 효과와 유물
- `assets/production/environment/` 타이틀, 실내 배경과 가구
- `assets/production/audio/` 음악과 효과음. `node tools/audio/make_audio.js`로 다시 만듭니다
- `assets/fonts/galmuri/` 한글 도트 글꼴(SIL OFL)
- `assets/production/native/` 앱에 들어가는 작은 도트 원본(타이틀 배경, 로고, 장부, UI 조각, 아이콘). `tools/art/make_native.ps1`로 다시 만듭니다
- `assets/concepts/`, `assets/raw/` 현재 기획·화풍 문서 또는 개발 화면에서 참조하는 콘셉트와 원본.
- `game/` 좌표 검수와 아트 검수용 프로토타입 페이지
- `output/` 발표 자료 PDF

## 보기
별도 설치가 필요 없습니다. 브라우저로 `docs/presentation.html`, `game/preview.html`, `game/art-review.html`을 엽니다.
