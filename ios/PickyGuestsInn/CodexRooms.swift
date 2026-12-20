// Generated from docs/11 section 4 (tools/gen_rooms.py). Room order = the book pages.
import Foundation

extension CodexBook {
    static let rooms: [CodexRoom] = [
        CodexRoom(id: "first", name: "첫 번째 방", intro: "밤의 첫 문 너머. 바닥의 작은 물웅덩이마다 등불이 흔들린다.", foes: [
            CodexBook.legacyFoe("slime"),
            CodexBook.legacyFoe("slime_warrior"),
            CodexBook.legacyFoe("slime_mage"),
            CodexBook.legacyFoe("slime_king"),
        ]),
        CodexRoom(id: "graveyard", name: "묘지", intro: "회청색 안개가 묘비 사이를 흐른다. 발걸음을 멈추면 뼈 부딪치는 소리가 더 또렷하다.", foes: [
            CodexEntry(id: "skeleton", name: "해골 병사", role: "", note: "안개 사이에서 마른 뼈가 맞부딪친다. 걸음이 멈춰도 턱뼈는 한 번 더 딸각거린다.", wish: "", farewell: "", tip: "", partner: ""),
            CodexEntry(id: "zombie", name: "좀비", role: "", note: "한 발을 질질 끌며 다가온다. 발밑에 눌린 젖은 흙이 한참 뒤에야 떨어진다.", wish: "", farewell: "", tip: "", partner: ""),
            CodexEntry(id: "ghost", name: "유령", role: "", note: "발걸음 없이 묘비 사이를 미끄러진다. 멀리서 빛을 모았다가 한 줄기로 쏘아 보낸다.", wish: "", farewell: "", tip: "", partner: ""),
            CodexEntry(id: "skeleton_captain", name: "해골 기사단장", role: "보스", note: "묘비 앞을 지키며 방패 끝으로 앞줄을 벤다. 전투 후반에는 해골 병사들도 일어선다.", wish: "", farewell: "", tip: "", partner: ""),
        ]),
        CodexRoom(id: "anthill", name: "개미굴", intro: "벽에 난 좁은 굴들이 하나의 통로로 모인다. 흙 위에 고른 간격으로 발자국이 나 있다.", foes: [
            CodexEntry(id: "ant", name: "일개미", role: "", note: "더듬이로 앞 개미의 자취를 더듬는다. 앞선 개미가 멈춰도 뒤의 줄은 계속 밀려온다.", wish: "", farewell: "", tip: "", partner: ""),
            CodexEntry(id: "ant_soldier", name: "병정개미", role: "", note: "좁은 굴을 몸으로 막기에 충분히 크다. 턱을 벌리기 직전 앞다리로 땅을 짚는다.", wish: "", farewell: "", tip: "", partner: ""),
            CodexEntry(id: "ant_winged", name: "날개개미", role: "", note: "동료들 머리 위에서 날개를 떤다. 무리의 뒤편에서도 먼 곳을 공격한다.", wish: "", farewell: "", tip: "", partner: ""),
            CodexEntry(id: "ant_queen", name: "여왕개미", role: "보스", note: "여왕이 몸을 들면 흙 사이에서 일개미가 나온다. 거칠어진 숨과 함께 산성 침을 뱉는다.", wish: "", farewell: "", tip: "", partner: ""),
        ]),
        CodexRoom(id: "wolf", name: "늑대의 방", intro: "청록빛 바위 틈에서 숨소리가 되울린다. 바닥의 발톱 자국은 굴 안쪽으로 이어진다.", foes: [
            CodexEntry(id: "wolf", name: "늑대", role: "", note: "머리를 낮춘 채 가장 가까운 발소리를 좇는다. 달려들기 직전 귀를 뒤로 눕힌다.", wish: "", farewell: "", tip: "", partner: ""),
            CodexEntry(id: "wolf_pup", name: "새끼 늑대", role: "", note: "큰 늑대의 뒤를 밟다가 발톱이 자갈에 미끄러진다. 넘어질 듯 휘청거리면서도 앞장서 달린다.", wish: "", farewell: "", tip: "", partner: ""),
            CodexEntry(id: "bat", name: "박쥐", role: "", note: "굴 천장의 어둠에서 날개를 접었다 편다. 소리를 좇다 보면 이미 멀리 날아 있다.", wish: "", farewell: "", tip: "", partner: ""),
            CodexEntry(id: "wolf_alpha", name: "우두머리 늑대", role: "보스", note: "울음이 굴 끝에 닿기도 전에 새끼들이 달려온다. 거친 울음 뒤에는 무리의 공격이 빨라진다.", wish: "", farewell: "", tip: "", partner: ""),
        ]),
        CodexRoom(id: "mushroom", name: "버섯 숲", intro: "들이마신 공기에 달큰한 흙냄새가 밴다. 발밑마다 흩어진 포자가 보랏빛으로 반짝인다.", foes: [
            CodexEntry(id: "mushroom", name: "포자 버섯", role: "", note: "통통한 갓이 걸음마다 흔들린다. 발이 닿았던 곳에 가벼운 포자가 떠오른다.", wish: "", farewell: "", tip: "", partner: ""),
            CodexEntry(id: "mushroom_toxic", name: "독버섯", role: "", note: "갓의 빛깔이 숲의 그늘에서도 선명하다. 가까이 오면 눅눅하고 매캐한 냄새가 난다.", wish: "", farewell: "", tip: "", partner: ""),
            CodexEntry(id: "mushroom_vine", name: "덩굴 버섯", role: "", note: "엉킨 덩굴을 갓 아래에 감아 둔다. 몸을 움직이기 전에 덩굴 끝부터 풀린다.", wish: "", farewell: "", tip: "", partner: ""),
            CodexEntry(id: "mushroom_lord", name: "버섯 군주", role: "보스", note: "큰 갓 아래서 포자가 터진다. 전투 후반에는 포자가 한층 넓게 퍼진다.", wish: "", farewell: "", tip: "", partner: ""),
        ]),
        CodexRoom(id: "plains", name: "거친 평야", intro: "노을빛 흙먼지가 발목을 덮는다. 오크 무리의 발소리는 흙먼지보다 먼저 온다.", foes: [
            CodexEntry(id: "orc", name: "오크", role: "", note: "흙먼지를 일으키며 곧장 다가온다. 땅을 디딜 때마다 굵은 발소리가 난다.", wish: "", farewell: "", tip: "", partner: ""),
            CodexEntry(id: "orc_warrior", name: "오크 전사", role: "", note: "평야의 무리 가운데서 먼저 거리를 좁힌다. 동료와 보폭을 맞추다가 공격할 때만 크게 내딛는다.", wish: "", farewell: "", tip: "", partner: ""),
            CodexEntry(id: "orc_shaman", name: "오크 샤먼", role: "", note: "무리 뒤에 서서 낮은 소리로 주문을 읊는다. 손을 들면 흙먼지 너머로도 공격이 날아온다.", wish: "", farewell: "", tip: "", partner: ""),
            CodexEntry(id: "orc_chief", name: "오크 대장", role: "보스", note: "맨 앞의 동료를 향해 먼지를 가르며 돌격한다. 숨이 거칠어질수록 공격이 잦아진다.", wish: "", farewell: "", tip: "", partner: ""),
        ]),
        CodexRoom(id: "harbor", name: "선착장", intro: "물이 빠진 자리까지 젖은 밧줄이 늘어져 있다. 발소리가 나무판 아래에서 메아리친다.", foes: [
            CodexEntry(id: "nol", name: "놀", role: "", note: "널빤지를 밟을 때마다 물기를 털어 낸다. 어두운 잔교 아래에서부터 거칠게 달려든다.", wish: "", farewell: "", tip: "", partner: ""),
            CodexEntry(id: "nol_soldier", name: "놀 병사", role: "", note: "뒤따르는 무리보다 반 걸음 먼저 선다. 널빤지가 꺼질 듯 울려도 걸음을 늦추지 않는다.", wish: "", farewell: "", tip: "", partner: ""),
            CodexEntry(id: "nol_archer", name: "놀 궁수", role: "", note: "잔교 끝에서 거리를 벌리고 활을 당긴다. 발소리 사이로 활시위 튕기는 소리가 섞인다.", wish: "", farewell: "", tip: "", partner: ""),
            CodexEntry(id: "nol_captain", name: "놀 대장", role: "보스", note: "전열 뒤에 궁수를 불러 세운다. 전투 후반에 명령이 떨어지면 부하들의 투박한 공격이 빨라진다.", wish: "", farewell: "", tip: "", partner: ""),
        ]),
        CodexRoom(id: "clocktower", name: "시계탑", intro: "황동 톱니들이 층마다 맞물려 있다. 가장 큰 시계의 초침만 움직이지 않는다.", foes: [
            CodexEntry(id: "gear", name: "톱니 인형", role: "", note: "한 걸음 걸을 때마다 속에서 톱니가 맞물린다. 걸음이 잠깐 끊겨도 태엽 소리는 이어진다.", wish: "", farewell: "", tip: "", partner: ""),
            CodexEntry(id: "gear_soldier", name: "톱니 병정", role: "", note: "같은 간격으로 다가와 같은 간격으로 공격한다. 뒤에서 시계가 걸려도 병정의 걸음은 이어진다.", wish: "", farewell: "", tip: "", partner: ""),
            CodexEntry(id: "gear_knight", name: "태엽 기사", role: "", note: "갑옷 안에서 태엽이 감기는 소리가 난다. 공격은 기사와 거리를 벌려도 닿는다.", wish: "", farewell: "", tip: "", partner: ""),
            CodexEntry(id: "clock_keeper", name: "시계탑 관리자", role: "보스", note: "황동 시계를 두른 기사가 철퇴를 든다. 시곗바늘이 걸리는 순간 동료 한 명의 시간이 잠깐 멈춘다.", wish: "", farewell: "", tip: "", partner: ""),
        ]),
        CodexRoom(id: "mountain", name: "거친 산", intro: "붉은 암벽에 남은 열기가 바람에 실려 온다. 날개 그림자가 바위벽을 따라 내려온다.", foes: [
            CodexEntry(id: "dragon_blue", name: "푸른 용", role: "", note: "붉은 암벽 위로 푸른 날개가 스친다. 고개를 돌리면 떨어진 곳까지 공격이 닿는다.", wish: "", farewell: "", tip: "", partner: ""),
            CodexEntry(id: "dragon_red", name: "붉은 용", role: "", note: "바위색 날개를 접고 거리를 좁힌다. 지나간 자리마다 마른 먼지가 피어오른다.", wish: "", farewell: "", tip: "", partner: ""),
            CodexEntry(id: "dragon_black", name: "검은 용", role: "", note: "날개를 펼치면 암벽 위로 그늘이 넓게 깔린다. 가까이에서 묵직하게 공격한다.", wish: "", farewell: "", tip: "", partner: ""),
            CodexEntry(id: "dragon_king", name: "용왕", role: "보스", note: "바위에 드리운 그림자만으로도 고개를 들어야 한다. 윗열을 훑던 숨결이 전투 후반에는 양쪽 열에 닿는다.", wish: "", farewell: "", tip: "", partner: ""),
        ]),
        CodexRoom(id: "abyss", name: "심연 입구", intro: "등불을 낮춰도 바닥이 보이지 않는다. 아래에서 올라오는 찬바람이 불꽃을 누인다.", foes: [
            CodexEntry(id: "shade", name: "그림자", role: "", note: "바닥과 벽이 만나는 어둠을 타고 움직인다. 등불이 닿기 전에 거리를 바짝 좁힌다.", wish: "", farewell: "", tip: "", partner: ""),
            CodexEntry(id: "tentacle", name: "촉수", role: "", note: "틈새에서 끝이 먼저 모습을 드러낸다. 바닥을 한 번 짚고는 보이는 몸보다 멀리 뻗는다.", wish: "", farewell: "", tip: "", partner: ""),
            CodexEntry(id: "eyeball", name: "눈알", role: "", note: "눈꺼풀 없는 시선이 어둠 속에서 맴돈다. 시선을 돌리는 방향으로 먼 곳까지 공격이 닿는다.", wish: "", farewell: "", tip: "", partner: ""),
            CodexEntry(id: "abyss_being", name: "심연의 존재", role: "보스", note: "어둠에서 촉수와 눈알이 함께 올라온다. 빛이 줄어들면 동료들의 공격도 빗나가기 시작한다.", wish: "", farewell: "", tip: "", partner: ""),
        ]),
        CodexRoom(id: "dawn", name: "새벽 문", intro: "앞선 방들의 발소리가 석문 앞으로 모인다. 문틈에는 밤새 보지 못한 빛이 걸려 있다.", foes: [
            CodexEntry(id: "dawn_guardian", name: "새벽 문 수호자", role: "보스", note: "갈라진 석문에서 빛이 샌다. 졸개를 부르고 동료를 봉인하다가, 마지막에는 수호자와 졸개 모두 공격을 재촉한다.", wish: "", farewell: "", tip: "", partner: ""),
        ]),
    ]
}
