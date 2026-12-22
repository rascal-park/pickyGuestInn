# Inn the Night · 출시 아트 승인본 인계

> **옛 시안 기록입니다.** 지금 앱에 적용된 타이틀·아이콘·도감이 현행이고, 아래 그림은 삭제해 링크가 열리지 않습니다(2026-12-22 대표 결정). 필요하면 git 커밋 `ed4c6de`에서 꺼냅니다. 현행 타이틀·아이콘 파일은 [docs/33](33_GPT_REQUEST_COMBAT_REWORK.md) 1절에 있습니다.

이번 묶음은 최종 화면을 판단하기 위한 승인본이다. 메뉴 글자, 도감 수치, 방명록 한마디는 배치 확인용으로 완성 화면에 넣었다.

1. **앱 아이콘** — [60px·120px 비교](../output/.guest-art-review/release-v2/icons-comparison.png)와 [홈 화면 목업](../output/.guest-art-review/release-v2/iphone-home-comparison.png). [A 등불](../assets/test/icon/app_icon_a.png), [B 아기용](../assets/test/icon/app_icon_b.png), [C 달빛 여관](../assets/test/icon/app_icon_c.png)은 불투명 1024×1024이며 글자와 모서리 마스크가 없다. 홈 화면은 가상 앱을 배치한 비교용 목업이다.
2. **타이틀** — [완성 화면](../assets/test/title/title_mockup.png). 숲길의 안개와 나무, 여관 처마, 쉬는 네 손님과 길 끝의 몬스터가 한 장면으로 이어진다. 놋쇠 레터링과 나뭇결 간판을 합쳤다. 승인본에 표시할 불빛과 버튼 위치는 [타이틀 인덱스](../assets/test/title/index.json)에 있다.
3. **방명록** — [사냥꾼 선택 화면](../assets/test/codex/guestbook_mockup.png). 테이프와 압정, 기울어진 사진, 모서리 끼우개, 붉은 도장으로 직접 꾸민 장부처럼 구성했다. 미발견 칸은 연필 물음표를 썼다. 그림은 프레임의 몸 전체가 보이게 배치했다.
4. **관찰 일지** — [이끼 슬라임 선택 화면](../assets/test/codex/bestiary_mockup.png). 낡은 종이, 압화, 흙 자국과 연필 눈금, 이끼 그루터기를 썼다. 몬스터 스탯과 대처 요령은 연필과 붉은 밑줄로 표현했다. 도트는 게임 크기로 한 번 샘플링한 뒤 최근접 방식으로 2배·3배 배치했다.

인덱스는 [아이콘](../assets/test/icon/index.json), [타이틀](../assets/test/title/index.json), [도감](../assets/test/codex/index.json)에 있다. 화면 승인 뒤 타이틀 여섯 레이어와 합본, 영문·한글·상징 로고와 단색본, 메뉴 상태별 간판, 도감 소품 PNG를 작업한다. 단품의 9-슬라이스 안전 여백과 투명 영역 좌표는 분리본과 함께 확정한다. 앱 아이콘은 A·B·C 중 선택된 방향에 일반·다크·틴트를 만든다.
