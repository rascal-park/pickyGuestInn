// Generated from docs/11 section 4 (tools/gen_rooms.py). Room order = the book pages.
import Foundation

extension CodexBook {
    static let rooms: [CodexRoom] = [
        CodexRoom(id: "first", name: "첫 번째 방", intro: "여관에서 가장 가까운 방. 물웅덩이마다 등불이 하나씩 비친다. 세어 보면 웅덩이가 하나 더 많다. 그건 슬라임이다.", foes: [
            CodexBook.legacyFoe("slime"),
            CodexBook.legacyFoe("slime_warrior"),
            CodexBook.legacyFoe("slime_mage"),
            CodexBook.legacyFoe("slime_king"),
        ]),
        CodexRoom(id: "graveyard", name: "묘지", intro: "회청색 안개가 묘비 사이를 흐른다. 발을 멈추면 뼈 부딪치는 소리도 멈춘다. 한 박자 늦게.", foes: [
            CodexEntry(id: "skeleton", name: "해골 병사", role: "", note: "걸음을 멈춰도 턱뼈는 한 번 더 딸각거린다. 할 말이 남은 것 같은데, 혀가 없다.", wish: "", farewell: "", tip: "", partner: ""),
            CodexEntry(id: "zombie", name: "좀비", role: "", note: "한 발을 질질 끌며 온다. 서두르는 법이 없다. 우리가 지칠 때까지 기다릴 줄 안다는 뜻이다.", wish: "", farewell: "", tip: "", partner: ""),
            CodexEntry(id: "ghost", name: "유령", role: "", note: "발소리가 없는 대신 한숨 소리가 난다. 멀리서 빛을 모았다가 쏜다. 다가가면 부끄러운 듯 흐려진다.", wish: "", farewell: "", tip: "", partner: ""),
            CodexEntry(id: "skeleton_captain", name: "해골 기사단장", role: "보스", note: "죽어서도 근무 중이다. 방패 끝으로 앞줄을 한 번에 쓸어 낸다. 밀리기 시작하면 잠든 부하들까지 깨운다.", wish: "", farewell: "", tip: "", partner: ""),
        ]),
        CodexRoom(id: "anthill", name: "개미굴", intro: "좁은 굴들이 하나의 통로로 모인다. 발자국 간격이 자로 잰 듯 고르다. 여기서 줄을 안 서는 건 우리뿐이다.", foes: [
            CodexEntry(id: "ant", name: "일개미", role: "", note: "앞 개미의 냄새만 보고 걷는다. 앞이 멈춰도 뒤는 계속 온다. 그래서 늘 한꺼번에 도착한다.", wish: "", farewell: "", tip: "", partner: ""),
            CodexEntry(id: "ant_soldier", name: "병정개미", role: "", note: "굴을 몸으로 막는 것이 직업이다. 턱을 벌리기 전에 앞다리로 땅을 짚는다. 예의 바른 편이다.", wish: "", farewell: "", tip: "", partner: ""),
            CodexEntry(id: "ant_winged", name: "날개개미", role: "", note: "동료들 머리 위에서 쏜다. 걷기 싫어서 나는 건지, 날 수 있어서 안 걷는 건지는 모른다.", wish: "", farewell: "", tip: "", partner: ""),
            CodexEntry(id: "ant_queen", name: "여왕개미", role: "보스", note: "몸을 들 때마다 흙 속에서 일개미가 둘씩 나온다. 화가 나면 직접 나선다. 산성 침이 바닥에 구멍을 낸다.", wish: "", farewell: "", tip: "", partner: ""),
        ]),
        CodexRoom(id: "wolf", name: "늑대의 방", intro: "바위 틈에서 숨소리가 되울린다. 발톱 자국은 모두 굴 안쪽으로 나 있다. 나오는 자국이 없다.", foes: [
            CodexEntry(id: "wolf", name: "늑대", role: "", note: "가장 가까운 발소리를 좇는다. 귀를 뒤로 눕히면 온다. 눕히지 않아도 온다.", wish: "", farewell: "", tip: "", partner: ""),
            CodexEntry(id: "wolf_pup", name: "새끼 늑대", role: "", note: "달려오다 자갈에 미끄러진다. 귀엽다고 손을 내민 손님이 붕대를 감고 있다.", wish: "", farewell: "", tip: "", partner: ""),
            CodexEntry(id: "bat", name: "박쥐", role: "", note: "소리가 난 곳을 보면 이미 없다. 뒤에서 자주, 조금씩 문다. 재단사가 제일 싫어한다. 구멍이 작아서.", wish: "", farewell: "", tip: "", partner: ""),
            CodexEntry(id: "wolf_alpha", name: "우두머리 늑대", role: "보스", note: "한 번 울면 새끼들이 온다. 두 번 울면 새끼들이 빨라진다. 세 번째 울음은 아무도 끝까지 듣지 못했다.", wish: "", farewell: "", tip: "", partner: ""),
        ]),
        CodexRoom(id: "mushroom", name: "버섯 숲", intro: "숨을 들이쉬면 달큰하다. 두 번 들이쉬면 졸리다. 세 번째는 참는 것이 좋다.", foes: [
            CodexEntry(id: "mushroom", name: "포자 버섯", role: "", note: "통통한 갓이 걸을 때마다 출렁인다. 요리사가 유심히 보고 있다. 말려야 한다.", wish: "", farewell: "", tip: "", partner: ""),
            CodexEntry(id: "mushroom_toxic", name: "독버섯", role: "", note: "“나 독 있어요”라고 온몸으로 말하는 색이다. 그런데도 요리사가 또 보고 있다.", wish: "", farewell: "", tip: "", partner: ""),
            CodexEntry(id: "mushroom_vine", name: "덩굴 버섯", role: "", note: "덩굴을 갓 아래 얌전히 감아 둔다. 풀리는 소리가 나면 두 걸음 물러서도 이미 닿는다.", wish: "", farewell: "", tip: "", partner: ""),
            CodexEntry(id: "mushroom_lord", name: "버섯 군주", role: "보스", note: "갓이 떨릴 때마다 포자가 쏟아진다. 처음에는 두 명, 화가 나면 전부에게. 재채기한 쪽이 진다.", wish: "", farewell: "", tip: "", partner: ""),
        ]),
        CodexRoom(id: "plains", name: "거친 평야", intro: "노을이 지지 않는 벌판. 멀리서 북소리가 들리면 이미 늦었고, 안 들리면 더 늦었다.", foes: [
            CodexEntry(id: "orc", name: "오크", role: "", note: "곧장 온다. 돌아가는 법을 모르고, 물어도 안 듣는다. 앞에 단단한 사람이 있으면 된다.", wish: "", farewell: "", tip: "", partner: ""),
            CodexEntry(id: "orc_warrior", name: "오크 전사", role: "", note: "동료와 보폭을 맞춰 걷다가 때릴 때만 한 발 크게 내딛는다. 그 한 발이 문제다.", wish: "", farewell: "", tip: "", partner: ""),
            CodexEntry(id: "orc_shaman", name: "오크 샤먼", role: "", note: "무리 뒤에서 낮게 중얼거린다. 북소리에 묻혀 잘 안 들린다. 맞고 나면 그게 주문이었다는 걸 안다.", wish: "", farewell: "", tip: "", partner: ""),
            CodexEntry(id: "orc_chief", name: "오크 대장", role: "보스", note: "먼지를 가르며 맨 앞사람을 들이받는다. 왜 하필 나냐고 물을 시간은 없다. 지칠수록 더 자주 온다.", wish: "", farewell: "", tip: "", partner: ""),
        ]),
        CodexRoom(id: "harbor", name: "선착장", intro: "물이 빠진 지 오래인데 밧줄은 아직 젖어 있다. 배를 기다리는 건 놀들도 마찬가지인 모양이다.", foes: [
            CodexEntry(id: "nol", name: "놀", role: "", note: "널빤지를 밟을 때마다 물기를 턴다. 젖는 건 싫은데 선착장에 산다. 사정이 있을 것이다.", wish: "", farewell: "", tip: "", partner: ""),
            CodexEntry(id: "nol_soldier", name: "놀 병사", role: "", note: "무리보다 반걸음 앞에 선다. 널빤지가 꺼져도 비키지 않는다. 뒤에 숨은 궁수가 믿는 구석이다.", wish: "", farewell: "", tip: "", partner: ""),
            CodexEntry(id: "nol_archer", name: "놀 궁수", role: "", note: "잔교 끝에서 활을 당긴다. 사냥꾼의 평가는 짧았다. “자세는 좋네요.” 사흘 치 말이었다.", wish: "", farewell: "", tip: "", partner: ""),
            CodexEntry(id: "nol_captain", name: "놀 대장", role: "보스", note: "뿔피리를 불면 궁수가 나타난다. 다시 불면 다 같이 돌격한다. 피리부터 뺏고 싶다는 의견이 많다.", wish: "", farewell: "", tip: "", partner: ""),
        ]),
        CodexRoom(id: "clocktower", name: "시계탑", intro: "톱니는 전부 도는데 가장 큰 시계의 초침만 서 있다. 여관의 시계와 같은 시각이다.", foes: [
            CodexEntry(id: "gear", name: "톱니 인형", role: "", note: "걸음마다 속에서 톱니가 맞물린다. 넘어져도 다리는 계속 걷는다. 시계공이 한참 쪼그려 앉아 보았다.", wish: "", farewell: "", tip: "", partner: ""),
            CodexEntry(id: "gear_soldier", name: "톱니 병정", role: "", note: "같은 간격으로 와서 같은 간격으로 때린다. 박자를 세면 피할 수 있다. 음유시인은 춤도 추었다.", wish: "", farewell: "", tip: "", partner: ""),
            CodexEntry(id: "gear_knight", name: "태엽 기사", role: "", note: "갑옷 안에서 태엽 감기는 소리가 난다. 소리가 멈추면 안심하고 싶겠지만, 그때 때린다.", wish: "", farewell: "", tip: "", partner: ""),
            CodexEntry(id: "clock_keeper", name: "시계탑 관리자", role: "보스", note: "시계 하나를 지키려고 다른 모두의 시간을 멈춘다. 왜 지키느냐고 물었다. 부탁을 받았다고만 했다.", wish: "", farewell: "", tip: "", partner: ""),
        ]),
        CodexRoom(id: "mountain", name: "거친 산", intro: "바위벽에 등을 대면 따뜻하다. 바위가 숨을 쉬면 그건 바위가 아니다.", foes: [
            CodexEntry(id: "dragon_blue", name: "푸른 용", role: "", note: "날개가 스친 자리에 찬 바람이 분다. 고개를 돌리는 쪽으로 공격이 온다. 눈을 마주치지 말 것.", wish: "", farewell: "", tip: "", partner: ""),
            CodexEntry(id: "dragon_red", name: "붉은 용", role: "", note: "바위인 척 웅크리고 있다가 천천히 일어선다. 바위에 도시락을 펴 둔 손님이 있었다. 도시락은 못 건졌다.", wish: "", farewell: "", tip: "", partner: ""),
            CodexEntry(id: "dragon_black", name: "검은 용", role: "", note: "날개를 펴면 산에 밤이 하나 더 온다. 우리 용이 한참 올려다보더니 말했다. “저만할 때가 있었다.”", wish: "", farewell: "", tip: "", partner: ""),
            CodexEntry(id: "dragon_king", name: "용왕", role: "보스", note: "그림자만으로 고개를 들게 한다. 숨결은 앞줄을 훑고, 화가 나면 모두에게 닿는다. 숨을 들이쉬는 소리를 놓치지 말 것.", wish: "", farewell: "", tip: "", partner: ""),
        ]),
        CodexRoom(id: "abyss", name: "심연 입구", intro: "등불을 아무리 낮춰도 바닥이 보이지 않는다. 돌을 던졌다. 소리 대신 돌이 돌아왔다.", foes: [
            CodexEntry(id: "shade", name: "그림자", role: "", note: "벽과 바닥이 만나는 어둠을 타고 온다. 등불을 비추면 내 그림자인 척한다. 내 그림자는 저렇게 웃지 않는다.", wish: "", farewell: "", tip: "", partner: ""),
            CodexEntry(id: "tentacle", name: "촉수", role: "", note: "끝이 먼저 나와 바닥을 짚어 본다. 보이는 길이의 두 배쯤 뻗는다. 나머지가 어디 붙어 있는지는 알고 싶지 않다.", wish: "", farewell: "", tip: "", partner: ""),
            CodexEntry(id: "eyeball", name: "눈알", role: "", note: "눈꺼풀이 없어 한 번도 깜빡이지 않는다. 눈싸움은 하지 말 것. 거인이 했다가 졌다.", wish: "", farewell: "", tip: "", partner: ""),
            CodexEntry(id: "abyss_being", name: "심연의 존재", role: "보스", note: "어둠이 뭉쳐 생긴 것 같기도 하고, 어둠이 여기서 새어 나온 것 같기도 하다. 등불이 꺼지면 우리 공격도 길을 잃는다.", wish: "", farewell: "", tip: "", partner: ""),
        ]),
        CodexRoom(id: "dawn", name: "새벽 문", intro: "지나온 방들의 발소리가 모두 이 문 앞에 모여 있다. 문틈의 빛이 손가락 하나만큼 넓다.", foes: [
            CodexEntry(id: "dawn_guardian", name: "새벽 문 수호자", role: "보스", note: "갈라진 석문에서 빛이 샌다. 손님을 해치려는 눈이 아니다. 지키려는 눈이다. 그래서 더 어렵다.", wish: "", farewell: "", tip: "", partner: ""),
        ]),
    ]
}
