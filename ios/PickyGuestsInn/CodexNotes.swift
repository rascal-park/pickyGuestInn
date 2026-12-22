import Foundation

/// Texts of the two books that are not rules: what a 소망 and a 소원 mean to the guest, the best place, three short stories (docs/39 §2), and how to deal with each foe.
/// First drafts until GPT polishes them. Skill and move numbers are read from SkillBook, BossMove and BattleScene.
struct GuestNote {
    let hope: String, wish: String, seat: String
    /// Share of the attack one hit of the skill deals; nil = the skill deals no damage.
    let damage: CGFloat?
    let stories: [String]
}

enum CodexNotes {
    /// Journeys together before the 1st, 2nd and 3rd story can be read.
    static let storySteps = [1, 3, 6]

    static let guests: [String: GuestNote] = [
        "innkeeper": GuestNote(hope: "", wish: "", seat: "앞열에서는 동료를 지키고, 뒷열에서는 적 전체를 비춥니다.", damage: nil, stories: [
            "열쇠를 물려받던 날, 문패에는 이미 다른 이름이 긁혀 있었다. 루미에는 그 위에 제 이름을 쓰지 않았다.",
            "객실마다 차를 두 잔씩 놓는다. 한 잔은 손님 것, 한 잔은 곧 돌아올지도 모를 누군가의 것이다.",
            "“나가는 문도 제가 열어 드려요.” 루미에가 가장 자주 하는 말이고, 아직 한 번도 지키지 못한 약속이다."]),
        "hunter": GuestNote(hope: "식은 활시위를 다시 손에 익힌다.", wish: "놓쳤던 큰 사냥감 앞에서 숨을 멈춘다.", seat: "뒷열. 보스 밤에 가장 빛납니다.", damage: 3.4, stories: [
            "사냥꾼은 방에 들어오면 창문부터 연다. 바람이 어디로 부는지 알아야 잠이 온다고 한다.",
            "화살통 맨 아래에 깃이 다 닳은 화살이 하나 있다. 딱 한 번 빗나간 화살이라 버리지 못했다.",
            "“제가 말 한마디 없이 사흘을 묵은 적이 있어요. 그분은 사흘 내내 아침마다 차를 두 잔 내주셨죠.”"]),
        "tailor": GuestNote(hope: "해진 곳마다 한 땀씩 덧댄다.", wish: "모두가 제 솜씨를 두른 채 아침을 맞는다.", seat: "앞열과 뒷열 어디든. 다친 동료가 많을수록 좋습니다.", damage: nil, stories: [
            "인사보다 먼저 소매를 본다. 실밥이 나온 손님은 방 열쇠와 함께 바늘 한 쌈을 받는다.",
            "가방 속 옷 한 벌은 몇 년째 소매가 한쪽뿐이다. 입을 사람을 아직 못 만났다고 한다.",
            "“예전 주인님은 제가 해진 소매를 숨길 때마다 바느질감을 조용히 옆에 두고 가셨어요.”"]),
        "witch": GuestNote(hope: "흩어진 불꽃을 한자리에 모은다.", wish: "별 하나로 문 너머를 전부 밝힌다.", seat: "뒷열. 불을 붙이는 동료와 함께 두세요.", damage: 2.1, stories: [
            "마녀의 방 앞에는 신발 대신 흙 묻은 붓이 놓인다. 유물은 급하게 닦으면 안 된다고 한다.",
            "문마다 같은 글자가 새겨져 있다는 것을 처음 알아챘다. 뜻은 아직 말해 주지 않는다.",
            "“읽었어요. 문에 적힌 건 주문이 아니라 부탁이더군요. ‘조금만 더.’ 그뿐이었어요.”"]),
        "clockmaker": GuestNote(hope: "멈춘 것들에 조금씩 태엽을 감는다.", wish: "네 사람의 움직임이 한 번에 맞물린다.", seat: "뒷열. 스킬이 센 동료가 많을수록 좋습니다.", damage: nil, stories: [
            "시계공은 여관의 멈춘 시계를 보고 고장이 아니라고 했다. 고장 난 시계는 저렇게 조용하지 않단다.",
            "주머니에는 늘 톱니 하나가 남는다. 다 고친 시계에서 나온 것인데, 시계는 잘만 간다.",
            "“그날은 태엽보다 문 쪽에서 먼저 소리가 났어요. 열쇠가 돌아가고, 초침이 멈췄죠.”"]),
        "bard": GuestNote(hope: "잊어버린 후렴을 다시 불러 본다.", wish: "노래가 끝나기 전에 두 사람이 따라 부른다.", seat: "뒷열. 공격이 센 동료와 함께 두세요.", damage: nil, stories: [
            "음유시인의 노래에는 마지막 소절이 없다. 물으면 아직 못 들은 이야기가 있다고만 한다.",
            "밤마다 식당에서 손님들의 콧노래를 받아 적는다. 악보에는 음표보다 이름이 더 많다.",
            "“끝은 정했어요. 문이 열리는 소리로요. 그러니 그 소리를 들을 때까지는 못 가요.”"]),
        "cook": GuestNote(hope: "빈 그릇을 하나씩 따뜻하게 채운다.", wish: "한 사람도 빠짐없이 아침 밥상에 앉는다.", seat: "앞열. 체력이 넉넉해 버티면서 회복합니다.", damage: nil, stories: [
            "요리사는 손님이 몇이든 한 그릇을 더 뜬다. 늦게 오는 사람의 밥이 식는 게 제일 싫단다.",
            "국자 손잡이에 눈금이 새겨져 있다. 간이 아니라, 많이 다친 손님에게 더 줄 양이다.",
            "“맛있다는 말은 됐어요. 다 먹은 그릇 소리, 저는 그게 제일 좋아요.”"]),
        "swordsman": GuestNote(hope: "흔들리는 상대를 끝까지 살핀다.", wish: "마지막 하나를 제 손으로 벤다.", seat: "앞열. 적이 약해졌을 때 마무리합니다.", damage: 2.7, stories: [
            "검사는 식탁에서도 등을 벽에 붙이고 앉는다. 습관이라더니, 사냥꾼 앞에서만은 먼저 잔을 채운다.",
            "칼집에 금이 하나 있다. 진 승부의 자국이라며 고치지 않고 매일 닦는다.",
            "“이겨도 져도 다음 날 같이 아침을 먹는다. 그런 승부를 하고 싶었습니다.”"]),
        "librarian": GuestNote(hope: "읽던 자리에 빠짐없이 표시한다.", wish: "흩어진 세 장을 하룻밤에 찾아낸다.", seat: "뒷열. 단단한 적이 많은 밤에 좋습니다.", damage: 2.4, stories: [
            "사서는 방명록을 빌려 달라고 했다. 하룻밤 만에 다 읽고는 빠진 쪽수를 적어 돌려주었다.",
            "귀퉁이가 접힌 책을 보면 한참 말이 없다. 화가 난 게 아니라, 어디까지 읽었을지 상상하는 중이다.",
            "“마지막 장은 찢긴 게 아니었어요. 쓰다 만 거예요. 쓰던 사람이 끝내기 싫었던 거죠.”"]),
        "potter": GuestNote(hope: "금 간 그릇을 다시 불에 올린다.", wish: "깨진 뒤에도 자리에 서 있다.", seat: "앞열. 앞을 함께 지킬 동료를 옆에 세우세요.", damage: nil, stories: [
            "도공은 찻잔을 받으면 두드려 소리를 듣는다. 이 여관 잔은 모두 한 사람이 빚은 소리가 난다고 한다.",
            "처음 구운 그릇을 아직 갖고 있다. 물이 새서 쓸 수 없지만, 꽃은 꽂을 수 있다.",
            "“안 깨지는 그릇은 없더군요. 깨져도 다시 구우면 되는 그릇, 그걸 만들기로 했습니다.”"]),
        "courier": GuestNote(hope: "밀린 편지를 한 통씩 돌린다.", wish: "종이 울리기 전에 마지막 편지를 전한다.", seat: "뒷열. 짧게 끝나는 밤에 가장 빠릅니다.", damage: 1.8, stories: [
            "배달부는 복도에서도 뛴다. 계단은 열두 칸인데 발소리는 늘 네 번만 난다.",
            "가슴 주머니의 편지는 받는 사람 칸이 번져 있다. 비를 맞은 날, 자기 몸보다 편지를 먼저 덮었는데도 그랬다.",
            "“받는 분 이름이 읽혔어요. 이 여관이에요. 그런데 문패에 그 이름이 없더라고요.”"]),
        "ferryman": GuestNote(hope: "모두 태우고 무사히 건넌다.", wish: "물에 빠질 뻔한 이까지 놓치지 않는다.", seat: "앞열과 뒷열 어디든. 공격과 회복을 함께 합니다.", damage: 1.6, stories: [
            "뱃사공은 마룻바닥이 흔들리지 않으면 잠을 설친다. 그래서 침대 다리 하나 밑에 종이를 접어 넣는다.",
            "노에는 건너 준 사람 수만큼 눈금이 있다. 돌아온 사람은 반대쪽에 새긴다.",
            "“첫배를 놓칠까 봐 깨워 달랬더니, 그분이 그러시더군요. ‘오늘은 새벽에 서두르지 않으셔도 돼요.’”"]),
        "giant": GuestNote(hope: "작은 이들 앞에서 묵묵히 버틴다.", wish: "여섯 번을 맞고도 비켜서지 않는다.", seat: "앞열. 보스의 예고가 보이면 쿵!으로 끊습니다.", damage: 1.2, stories: [
            "거인은 문을 지날 때마다 문틀에 사과한다. 문틀에는 이마 자국이 세 개 있다.",
            "식당 구석의 작은 의자를 매일 닦아 둔다. 앉지는 않는다. 앉으면 부서질 테니까.",
            "“발을 구르면 다들 멈춰요. 무서워서가 아니라, 제가 앞에 있다는 걸 알아서면 좋겠어요.”"]),
        "bathkeeper": GuestNote(hope: "식은 몸을 조금씩 데운다.", wish: "반쯤 식은 이를 끝까지 따뜻하게 한다.", seat: "앞열. 오래 끄는 밤에 좋습니다.", damage: nil, stories: [
            "목욕탕지기는 손등으로 물 온도를 잰다. 손님 얼굴을 보면 뜨겁게 할지 미지근하게 할지 안다고 한다.",
            "수건은 늘 하나가 남게 갠다. 마지막 손님이 두 장을 쓸 수도 있으니까.",
            "“마지막 손님이 나간 뒤에도 물을 데워 달라고 하셨어요. 돌아왔을 때 식어 있으면 서운할 거라고요.”"]),
        "guide": GuestNote(hope: "갈림길마다 손을 들어 알려 준다.", wish: "가장 위험한 문을 먼저 열고 돌아온다.", seat: "뒷열. 센 적 하나를 다 함께 노릴 때 좋습니다.", damage: 1.2, stories: [
            "안내인은 처음 온 여관에서도 화장실 위치를 먼저 안다. 물어보는 사람이 제일 많아서란다.",
            "지도에는 길보다 쉬어 갈 자리가 더 많이 그려져 있다. 이 여관은 아직 그려 넣지 않았다.",
            "“나가는 길을 묻는 손님이 없어요. 이상하지 않아요? 여관인데.”"]),
        "rabbit": GuestNote(hope: "높이 뛰어 달까지의 거리를 잰다.", wish: "세 번을 피하고도 제자리에 내려앉는다.", seat: "뒷열. 뒤에 숨은 약한 적부터 노립니다.", damage: 1.8, stories: [
            "토끼는 절구 이야기만 나오면 귀가 선다. 부엌의 절구를 보고 한참 냄새를 맡다가 고개를 저었다.",
            "보름달이 뜬 밤에는 지붕에 있다. 이 여관의 달이 며칠째 같은 모양이라는 것도 토끼가 먼저 알았다.",
            "“절구는 달에 두고 온 게 아닌 것 같아. 누가 빌려 간 거야. 떡을 나눠 먹고 싶은 누가.”"]),
        "dragon": GuestNote(hope: "작은 불씨를 꺼뜨리지 않고 옮긴다.", wish: "셋을 한꺼번에 태울 만큼 크게 숨 쉰다.", seat: "뒷열. 적이 많이 나오는 밤에 좋습니다.", damage: 1.7, stories: [
            "용은 벽난로 바로 앞자리를 고른다. 추워서가 아니라 불에게 말을 거는 중이다.",
            "예전에는 산 하나를 밝혔다고 한다. 지금은 촛불 하나를 켜고 조금 으쓱한다.",
            "“큰 불은 멀리서 보고, 작은 불은 가까이 와서 쬐더라. 나는 요즘이 더 좋아.”"]),
    ]

    private static let tips: [String: String] = [
        "slime_king": "네 번째 공격마다 앞열을 내리친다. 예고가 보이면 방벽을 채우거나 거인의 쿵!으로 끊는다.",
        "skeleton": "튼튼하지도 빠르지도 않다. 뒤의 유령부터 줄일 여유를 주는 상대다.",
        "zombie": "느리지만 오래 버틴다. 검사의 마무리는 마지막까지 아껴 둔다.",
        "ghost": "몸이 약하고 멀리서 쏜다. 토끼가 먼저 뛰어들면 금세 사라진다.",
        "skeleton_captain": "방패 베기는 앞열 모두를 벤다. 앞열 방벽을 채우고, 분노한 뒤에는 부른 병사부터 줄인다.",
        "ant": "빠르고 많다. 여러 적을 맞히는 스킬로 한꺼번에 줄인다.",
        "ant_soldier": "개미 가운데 가장 단단하다. 사서의 표식을 찍고 함께 때린다.",
        "ant_winged": "뒤에서 쏜다. 앞의 개미를 오래 두면 피해가 쌓인다.",
        "ant_queen": "일개미를 두 마리씩 부른다. 부른 개미를 지우는 광역 스킬이 있으면 훨씬 쉽다.",
        "wolf": "공격이 아프다. 여관주인이나 거인이 끌어오면 뒷열이 편해진다.",
        "wolf_pup": "약하지만 빠르다. 그냥 두면 앞열이 야금야금 깎인다.",
        "bat": "뒤에서 자주 공격한다. 뒷열을 노리는 손님이 잘 잡는다.",
        "wolf_alpha": "분노한 뒤 8초 동안 무리가 빨라진다. 그 전에 새끼들을 줄여 두고, 방벽이나 회복을 아껴 둔다.",
        "mushroom": "느리고 통통하다. 불을 붙이고 다음 적을 노린다.",
        "mushroom_toxic": "버섯 가운데 가장 단단하다. 여러 명이 함께 때린다.",
        "mushroom_vine": "멀리서도 닿는다. 앞열이 버티는 동안 먼저 줄인다.",
        "mushroom_lord": "포자는 약하지만 자주 퍼지고, 분노하면 모두에게 닿는다. 한 명을 고치기보다 전원 회복이 낫다.",
        "orc": "정면으로만 온다. 앞열이 받아 내면 어렵지 않다.",
        "orc_warrior": "체력이 많고 묵직하다. 힘을 한 명에게 모은다.",
        "orc_shaman": "뒤에서 가장 아프게 때린다. 안내인이 가리키기 좋은 상대다.",
        "orc_chief": "돌격은 앞열 한 명을 노리는 강한 한 방이다. 도발한 동료가 대신 맞거나, 거인의 쿵!으로 끊는다.",
        "nol": "빠르게 붙는다. 첫 공격이 오기 전에 앞열 방벽을 채운다.",
        "nol_soldier": "앞을 오래 막는다. 불과 표식으로 천천히 깎는다.",
        "nol_archer": "뒤에서 쏜다. 놀 대장이 부르는 졸개도 이 궁수다.",
        "nol_captain": "궁수를 부르다가, 분노하면 졸개들을 돌격시킨다. 졸개가 없으면 돌격할 무리도 없다.",
        "gear": "같은 박자로 움직인다. 멈추게 하는 스킬이 그 박자를 끊는다.",
        "gear_soldier": "느리고 단단하다. 여러 적을 맞히는 스킬이 앞에서 막히지 않게 한다.",
        "gear_knight": "멀리서도 닿는 공격이 아프다. 가장 먼저 줄인다.",
        "clock_keeper": "한 명의 시간을 3초 멈춘다. 도발로는 막을 수 없다. 목욕탕지기의 인연이나 약초 주머니가 풀어 준다.",
        "dragon_blue": "뒤에서 멀리 쏜다. 토끼나 배달부가 빠르게 닿는다.",
        "dragon_red": "앞에서 버티며 때린다. 회복보다 방벽이 잘 듣는다.",
        "dragon_black": "용 가운데 가장 단단하다. 표식을 찍고 모두 함께 때린다.",
        "dragon_king": "브레스는 앞열을, 분노한 뒤에는 모두를 태운다. 예고 1.4초 안에 쿵!으로 끊거나 방벽을 두른다.",
        "shade": "단단하고 끈질기다. 불을 붙여 두고 약한 눈알부터 줄인다.",
        "tentacle": "보기보다 멀리 닿는다. 앞열을 비우지 않는다.",
        "eyeball": "몸은 약하지만 공격이 매섭다. 보이는 대로 먼저 줄인다.",
        "abyss_being": "분노하면 다섯 번에 한 번은 공격이 빗나간다. 그 전에 센 스킬을 쏟아붓고, 눈알이 쌓이지 않게 한다.",
        "dawn_guardian": "두 번째 단계부터 한 명을 10초 봉인한다. 한 사람에게만 기대지 말고, 마지막 단계가 오기 전에 마나를 모아 둔다.",
    ]
    static func tip(_ e: CodexEntry) -> String { tips[e.id] ?? e.tip }

    /// Damage of one hit of the skill: as it is, after the 소망, after the 소원.
    static func damageLine(_ id: String, front: Bool) -> String? {
        guard let spec = BattleScene.specs[id] else { return nil }
        let share: CGFloat
        if id == "innkeeper" { if front { return nil }; share = 3 * JourneyState.keeperAtk(row: 1) }
        else if let d = guests[id]?.damage { share = d } else { return nil }
        let n = { (k: CGFloat) -> Int in Int((spec.atk * share * k).rounded()) }
        if id == "innkeeper" { return "한 번에 \(n(1)) 피해" }
        return "한 번에 \(n(1)) 피해 → 소망 \(n(SkillBook.hopeUp)) → 소원 \(n(SkillBook.wishUp))"
    }

    /// Moves of a boss for the diary: name, whom it hits, warning length, what stops it. The same table the battle uses.
    struct MoveLine: Identifiable { let id: Int, name: String, text: String, late: Bool }
    static func moves(_ boss: String) -> [MoveLine] {
        if boss == "slime_king" { return [line(0, .slam, every: "네 번째 공격마다", late: false)] }
        var out: [MoveLine] = [], known: Set<String> = []
        for phase2 in [false, true] {
            guard let every = BossMove.every(boss, phase2: phase2) else { continue }
            for n in 1...2 {
                for m in BossMove.turn(boss, phase2: phase2, n: n) {
                    let key = m.name + target(m.aim)
                    if known.insert(key).inserted { out.append(line(out.count, m, every: "\(Int(every))초마다", late: phase2)) }
                }
            }
        }
        return out
    }
    private static func line(_ i: Int, _ m: BossMove, every: String, late: Bool) -> MoveLine {
        var parts = [every, target(m.aim)]
        if m.mult > 0 { parts.append("공격의 \(Int((m.mult * 100).rounded()))%") }
        parts.append(String(format: "예고 %.1f초", m.lead))
        parts.append(m.canBeTaunted ? "쿵!으로 끊기 · 도발로 대신 맞기" : "쿵!으로 끊기")
        return MoveLine(id: i, name: m.name, text: parts.joined(separator: " · "), late: late)
    }
    private static func target(_ aim: BossMove.Aim) -> String {
        switch aim {
        case .front: return "앞열 전원"
        case .firstFront: return "앞열 첫 번째"
        case .anyone: return "아무나 한 명"
        case .two: return "두 명"
        case .everyone: return "전원"
        case .sealable: return "한 명 10초 봉인"
        case .pack: return "졸개 공격 가속"
        case .places(let n): return "졸개 \(n)마리"
        }
    }
}
