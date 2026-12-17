# 여관 확장 아트 초안

## 제작 기준

참조: 제공된 assets/raw/inn-interior.png, guest-dragon.png, guest-bard.png, furniture-crossbow.png. 생성 디자인 보드는 검토용이며 분리된 게임용 스프라이트나 실행 화면이 아니다.

색은 꿀빛 목재 #A77243, 윤곽 #53382B, 크림 #E8D9AF, 이끼 #7F9667, 민트 #A7D6C4, 버섯 #B86C50을 출발점으로 사용한다. 실제 원본의 색상 추출값이 아닌 제작용 제안값이다. 광원은 좌상단, 시점은 내려다보는 3/4로 통일한다. 작은 화면에서 검은 테두리가 뭉치지 않게 따뜻한 갈색 윤곽을 쓴다.

## 캐릭터·몬스터·가구

| 대상 | 실루엣과 색 | 표시 캔버스 초안 | 읽혀야 하는 동작 |
|---|---|---|---|
| 작은 용 | 둥근 황토색 몸, 접힌 날개 | 64×56 | 숨 들이쉬기 → 입에서 불꽃 |
| 거인 | 크림색 털과 두꺼운 외투, 넓은 어깨 | 64×80 | 낮은 무게중심, 천천히 호흡 |
| 유령 악사 | 민트빛 꼬리, 갈색 류트 | 56×72 | 악기를 몸과 구분, 투명 가장자리 보존 |
| 토끼 약초사 | 긴 귀, 세이지 망토, 약초 가방 | 56×72 | 밤 종료 시 약초 아이콘으로 수리 표시 |
| 쇠뇌 | 목재 받침과 금속 활, 분명한 화살 끝 | 64×56 | 장전 → 발사 → 빈 활 |
| 화로 | 낮은 타일 몸체, 따뜻한 주황 불씨 | 48×64 | 작은 불씨와 열기 |
| 서리 화분 | 낮은 토분, 넓은 민트 잎, 파란 결정 | 48×56 | 통로 범위 안의 적 발밑에 서리 |
| 이끼 슬라임 | 낮고 둥근 몸, 작은 고사리 | 32×32 | 몸을 누르고 펴며 느린 이동 |
| 버섯 도깨비 | 붉은 갓, 작은 크림색 얼굴, 짧은 발 | 32×40 | 갓이 상하로 움직이는 빠른 걸음 |

크기는 논리 표시 크기 초안이며 원본 PNG 크기를 강제하지 않는다. 배경 기준 1344×756에 합성해 인접 칸 가림을 확인한 뒤 확정한다. 모든 독립 스프라이트의 발 앵커는 캔버스 하단에서 2px 위의 중앙에 둔다. 그림자는 별도 레이어로 둔다. 첫 적용은 각 1장 정지화로 하고 이동·피격은 런타임 연출로 검증한다. 후속 애니메이션은 대기 4, 이동 6, 피격 2, 처치 4프레임을 목표로 한다.

## 여관·UI와 동선 접점

원본 배경은 보존한다. 빈 바닥 배경은 별도 버전으로 제작하고, 러그는 선택 가능한 독립 레이어로 둔다. 4×3의 12칸 모두 배치 가능해야 하며, 몬스터 통로는 칸 바깥에 둔다. 배경 편집 전후 카메라·카운터·벽난로 위치를 고정해야 기존 좌표를 재사용할 수 있다. 컨셉 보드의 여관 썸네일은 좌표가 보존된 대체 배경이 아니다.

현재 layout.js의 경로는 (650,740) → (960,665) → (1210,520) → (1120,360) → (900,345), 폭 56이다. 첫 점은 원본 바닥의 앞쪽 가장자리에 가까워 실제 출입구 그림이 필요하다. 마지막 점도 방어선 표식이 있어야 목적지를 알 수 있다. 경로와 배치칸의 중심 거리만 보지 말고 러그·가구·몬스터의 바닥 점유 면적으로 겹침을 검사한다. 미리보기 화살표와 이동은 같은 PATH를 사용한다.

UI는 상단 내구도·밤 상태, 하단 손님/가구 카드, 선택 대상 설명과 밤 시작 버튼으로 구성한다. 탭 선택 후 칸을 탭해 배치한다. 준비 중 선택 칸의 이웃과 공격 범위를 표시하고, 밤에는 경로와 선택 강조를 약하게 만든다. 감속은 색 변화와 발밑 서리, 피격은 짧은 테두리 강조, 처치는 작은 먼지로 표현해 무음에서도 상태를 구분한다.

## 생성용 일반 묘사

공통: Warm cozy fantasy pixel art, elevated three-quarter view, warm brown outlines, honey amber light from upper left, muted cream and mint highlights, rounded readable silhouette, isolated full body, no text or watermark. For individual sprites request a genuinely transparent background; retain alpha instead of chroma-keying translucent edges.

- Slime: A small moss-green jelly creature with fern sprouts, amber eyes, a low soft rounded body, friendly mischievous expression.
- Mushroom imp: A tiny running forest imp with a rust-red mushroom cap, cream face, short visible feet and a cheeky smile.
- Herbalist: A cream rabbit herbalist with long ears, sage cloak, herb satchel and simple wooden staff.
- Planter: A low terracotta planter with broad mint leaves and pale blue icy crystal flowers, readable pot and leaf silhouette.
- Rug: One oval woven rug in muted ochre and teal, elevated three-quarter floor perspective, low contrast, isolated and transparent.
- Empty inn floor: Edit the original inn, removing only the six rugs and restoring continuous wooden planks; preserve canvas size, camera, floor boundary, fireplace, counter, walls, lighting and all other geometry.

## 검수와 출처

원본은 사용자 제공 제미나이 샘플이다. 신규 보드는 OpenAI 내장 image_gen으로 제작한다. 상업 이용 약관 검토 상태는 미확인이다. 생성 결과를 최종 스프라이트로 간주하지 않는다. 실제 화면에서 작은 크기 실루엣, 시점, 발 앵커, 밝고 어두운 바닥 위 투명 가장자리, 칸 사이 가림을 확인해야 한다.
