# Inn the Night · 아이콘·타이틀·도감 시안

> **옛 시안 기록입니다.** 지금 앱에 적용된 타이틀·아이콘·도감이 현행이고, 아래 그림은 삭제해 링크가 열리지 않습니다(2026-12-22 대표 결정). 필요하면 git 커밋 `ed4c6de`에서 꺼냅니다. 현행 타이틀·아이콘 파일은 [docs/33](33_GPT_REQUEST_COMBAT_REWORK.md) 1절에 있습니다.

## 앱 아이콘

세 시안은 1024×1024 불투명 PNG다. 모서리 마스크와 글자 없이 제작했다.

- [A · 등불](../assets/test/icon/app_icon_a.png) — 보랏빛 밤 위에 놋쇠 등불을 크게 두고, 유리 속에 여관의 네 칸 창문을 넣었다.
- [B · 아기용](../assets/test/icon/app_icon_b.png) — 문틈의 호박빛을 따라 아기용이 고개를 내민다.
- [C · 달빛 여관](../assets/test/icon/app_icon_c.png) — 초승달 아래 작은 여관, 굴뚝 연기 사이의 등불 모양.

## 로고와 타이틀

| 이미지 | 규격 |
|---|---:|
| [영문 금색](../assets/test/title/logo_en.png) · [영문 단색](../assets/test/title/logo_en_mono.png) | 1600×600 투명 PNG |
| [한글 금색](../assets/test/title/logo_ko.png) · [한글 단색](../assets/test/title/logo_ko_mono.png) | 1600×400 투명 PNG |
| [상징 마크](../assets/test/title/logo_mark.png) · [상징 마크 단색](../assets/test/title/logo_mark_mono.png) | 512×512 투명 PNG |
| [타이틀 키아트](../assets/test/title/title_key_night.png) · [메뉴 포함 시안](../assets/test/title/title_menu_mockup.png) | 2688×1512 불투명 PNG |

영문은 첫 줄의 **Inn**을 크게 올리고 작은 등불 표식을 붙였다. 키아트는 생성한 이야기 장면과 넓은 숲 가장자리를 원래 픽셀 크기로 합성했다. 0~1075px 열은 로고·메뉴 영역이다. [불빛 좌표 JSON](../assets/test/title/title_light_points.json)의 x·y는 왼쪽 위 원점 기준이며 반지름은 빛이 번지는 범위다.

| 불빛 | 중심 (x, y) | 반지름 |
|---|---:|---:|
| 처마 아래 큰 등불 | (1937, 502) | 74px |
| 여관 문 위쪽 유리창 | (1790, 562) | 41px |
| 문 오른쪽 작은 등불 | (1875, 557) | 22px |
| 다락 창문 | (2212, 336) | 45px |
| 중앙의 좁은 창문 | (2153, 657) | 49px |
| 오른쪽 큰 창문 | (2318, 659) | 74px |

## 도감

- [방명록 시안](../assets/test/codex/codex_guest_mockup.png) — 2688×1512. 기존 사냥꾼의 초상과 도트로 상세 면을 구성했다. 손님 16칸, 미발견 실루엣, 한마디와 다녀갑니다 도장을 담았다.
- [관찰 일지 시안](../assets/test/codex/codex_monster_mockup.png) — 2688×1512. 같은 장부에서 종이, 발자국, 압화, 받침대로 성격을 바꿨다. 몬스터 칸과 받침대에는 실제 몬스터 도트를 썼다. 발견 수와 방명록 인용문은 화면 배치용 예시다.

승인 뒤 채택된 아이콘의 일반·다크·틴트 세트, 타이틀의 하늘·원경 숲·여관·인물·전경 풀, 도감에서 재사용할 소품을 분리한다. 현재 앱 아이콘과 타이틀은 시안 검수 중에도 기존 파일을 불러온다.
