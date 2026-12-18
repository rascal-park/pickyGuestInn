# Picky Guests Inn (까다로운 손님의 여관)

판타지 여관 경영 + 로그라이크 디펜스 게임 기획과 2D 아트 작업물입니다.

## iPhone 네이티브 앱

[SwiftUI·SpriteKit Xcode 프로젝트](ios/PickyGuestsInn.xcodeproj) · [iPhone 실행과 TestFlight 안내](docs/IOS_TESTFLIGHT.md)

타이틀의 **여정 시작**으로 세 밤짜리 로그라이트 여정(M1)을 플레이합니다. 아침마다 손님을 맞이하고, 소원을 이룬 손님을 배웅해 유물을 얻고, 은화로 방을 엽니다. [여정 구조](docs/ROGUELITE_RUN_V1.md) · 첫날 밤 연습, 도감, 등불 조합 연습도 앱 안에서 실행됩니다.

## 첫날 밤 플레이

[프로토타입 열기](game/first-night.html). 타이틀에서 게임을 처음 시작하면 배치와 이웃 조합을 튜토리얼로 익힐 수 있습니다. 가로 화면에서 용과 서리 거인을 하나씩 놓고 **밤 시작**을 누르면 이끼 슬라임 7마리가 등장합니다. 배치할 때 카드로 선택한 유닛의 사거리가 여관 위에 표시됩니다. 결과에는 여관 내구도, 처치, 방어선 타격이 표시되고, **다시 배치**로 같은 웨이브를 비교할 수 있습니다.

[손님 도감](game/guest-roster.html#codex)에서 일러스트와 도트 모션을, [조합 연습](game/guest-roster.html#practice)에서 안내원과 사냥꾼의 조합을 확인할 수 있습니다.

[여섯 손님 비교](game/guest-lineup.html)에서 같은 배율과 바닥선의 도트 및 도감 초상을 확인합니다.

## 폴더
- `docs/` 기획 문서와 투자자용 발표 자료(`presentation.html`)
- `assets/` 컨셉아트, 원본(`raw`), 게임용 정리본(`production`) 이미지
- `game/` 좌표 검수와 아트 검수용 프로토타입 페이지
- `output/` 발표 자료 PDF

## 보기
별도 설치가 필요 없습니다. 브라우저로 `docs/presentation.html`, `game/preview.html`, `game/art-review.html`을 엽니다.
