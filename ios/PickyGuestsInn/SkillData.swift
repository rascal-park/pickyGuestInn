import CoreGraphics
import Foundation

/// docs/game/03: one guest = one synergy group (시너지) + one mana skill + 작은 소원 (stronger skill) + 소원 that opens its bond (인연).
/// Names are first drafts until GPT confirms them. Numbers come from tools/balance/design.json; change both together.
/// Strength of the synergies: about +12-15% at two guests and +24-27% at three, measured as "how much stronger enemies the party holds" (docs/game/07).
/// The same numbers are in tools/balance/design.json.
enum SynTune {
    static let burn2: CGFloat = 2, burn3: CGFloat = 6, pop: CGFloat = 170      // 불씨 2, 3: burn damage, explosion
    static let emberSkill: CGFloat = 1.8                                  // 불씨 2: skill damage of the 불씨 guests
    static let ward: CGFloat = 1.3, wardWave: CGFloat = 0.1            // 방벽 2
    static let shard: CGFloat = 16                                        // 방벽 3
    static let startMana: CGFloat = 35, castMana: CGFloat = 8             // 발걸음 2, 3
    static let heal: CGFloat = 1.4, healWave: CGFloat = 0.1, healWave3: CGFloat = 0.14      // 온기 2, 2, 3
    // four and five of one synergy (tools/balance/design.json has the same numbers)
    static let emberSkill4: CGFloat = 2.5, leap: TimeInterval = 4
    static let wall4: CGFloat = 0.12, again: TimeInterval = 3
    static let warm4: CGFloat = 0.3
    static let fiveAtk: CGFloat = 1.5, fiveGuard: CGFloat = 0.6, bossHalf: CGFloat = 0.5, eliteHit5: CGFloat = 0.5       // any five: everybody hits harder and takes less; bosses feel half of the big scenes
    static let fiveStart: TimeInterval = 0.8, fiveEvery: TimeInterval = 10      // all four alike: when a wave has walked in, then again while it stands
    static let blaze5: CGFloat = 120
    static let ward5: CGFloat = 0.15, wardHit5: CGFloat = 60
    static let stop5: TimeInterval = 2, stopHit5: CGFloat = 60
    static let hearth5: CGFloat = 0.15, hearthHit5: CGFloat = 60
    static func pct(_ v: CGFloat) -> Int { Int((v * 100).rounded()) }
}

enum InnTheme: String, CaseIterable {
    case ember, wall, step, warm

    var name: String {
        switch self {
        case .ember: return "불씨"
        case .wall: return "방벽"
        case .step: return "발걸음"
        case .warm: return "온기"
        }
    }
    /// Effect at two members.
    var textTwo: String {
        switch self {
        case .ember: return "불씨 손님의 스킬 피해 +\(SynTune.pct(SynTune.emberSkill - 1))%. 스킬이 적에게 불을 붙입니다."
        case .wall: return "방벽 +\(SynTune.pct(SynTune.ward - 1))%. 파도가 시작될 때 전원 방벽 \(SynTune.pct(SynTune.wardWave))%."
        case .step: return "전원 마나 \(Int(SynTune.startMana))으로 밤을 시작합니다."
        case .warm: return "회복 +30%. 파도가 시작될 때 전원 체력 8% 회복."
        }
    }
    /// Extra effect at three members.
    var textThree: String {
        switch self {
        case .ember: return "불 피해 ×\(Int(SynTune.burn3)). 불붙은 적이 쓰러지면 주변으로 폭발합니다."
        case .wall: return "방벽이 깨지면 파편이 적 2명을 찌릅니다."
        case .step: return "누군가 스킬을 쓸 때마다 다른 동료 마나 +\(Int(SynTune.castMana))."
        case .warm: return "파도 회복 \(SynTune.pct(SynTune.healWave))% → \(SynTune.pct(SynTune.healWave3))%. 넘친 회복은 방벽이 됩니다."
        }
    }
    /// Extra effect at four members.
    var textFour: String {
        switch self {
        case .ember: return "불씨 스킬 피해 +\(SynTune.pct(SynTune.emberSkill4 - 1))%. 붙은 불이 옆 적에게 옮겨붙습니다."
        case .wall: return "방벽이 깨지면 \(Int(SynTune.again))초 뒤 \(SynTune.pct(SynTune.wall4))%로 되살아납니다 (파도마다 한 번)."
        case .step: return "파도가 시작될 때마다 전원 마나를 가득 채웁니다."
        case .warm: return "파도마다 한 번, 쓰러질 동료가 체력 \(SynTune.pct(SynTune.warm4))%로 버팁니다."
        }
    }
    /// The great scene at five members.
    var fiveName: String {
        switch self { case .ember: return "여관 대화재"; case .wall: return "무너지지 않는 여관"; case .step: return "멈춘 밤"; case .warm: return "꺼지지 않는 난로" }
    }
    var textFive: String {
        let own: String
        switch self {
        case .ember: own = "불길이 방을 덮칩니다."
        case .wall: own = "전원 방벽 \(SynTune.pct(SynTune.ward5))%, 막은 피해를 적에게 돌려줍니다."
        case .step: own = "적이 \(Int(SynTune.stop5))초 멈추고 전원 마나가 가득 찹니다."
        case .warm: own = "전원 회복. 전투마다 한 번 전원 완전 회복."
        }
        return "\(fiveName)! 전원 피해 +\(SynTune.pct(SynTune.fiveAtk - 1))%, 받는 피해 -\(SynTune.pct(1 - SynTune.fiveGuard))%. 파도가 시작되면 바로, 그 뒤 \(Int(SynTune.fiveEvery))초마다 발동: " + own + " 보통 몬스터는 모두 쓰러집니다."
    }
    /// What the n-th member adds.
    func step(_ n: Int) -> String { n <= 2 ? textTwo : n == 3 ? textThree : n == 4 ? textFour : textFive }
    /// The same in a few words, for the lines that are always visible.
    var shortTwo: String {
        switch self {
        case .ember: return "불씨 스킬 피해 +\(SynTune.pct(SynTune.emberSkill - 1))%"
        case .wall: return "방벽 +\(SynTune.pct(SynTune.ward - 1))%"
        case .step: return "마나 \(Int(SynTune.startMana))으로 시작"
        case .warm: return "회복 +30%"
        }
    }
    var shortThree: String {
        switch self {
        case .ember: return "불 피해 ×\(Int(SynTune.burn3)), 폭발"
        case .wall: return "깨진 방벽이 적을 찌름"
        case .step: return "스킬마다 동료 마나 +\(Int(SynTune.castMana))"
        case .warm: return "넘친 회복은 방벽으로"
        }
    }
    var shortFour: String {
        switch self {
        case .ember: return "불이 옮겨붙음"
        case .wall: return "깨진 방벽이 되살아남"
        case .step: return "파도마다 마나 가득"
        case .warm: return "쓰러질 동료가 버팀"
        }
    }
    func short(_ n: Int) -> String { n <= 2 ? shortTwo : n == 3 ? shortThree : n == 4 ? shortFour : fiveName }
    func text(count: Int) -> String { (2...min(5, max(2, count))).map(step).joined(separator: " ") }
}

/// 배웅 (docs/game/04 §4): a guest whose 소원 came true may leave for good. The gift stays with the party for the rest of the journey.
extension InnTheme {
    var giftName: String {
        switch self {
        case .ember: return "꺼지지 않는 불씨"
        case .wall: return "덧댄 문짝"
        case .step: return "길들인 신발"
        case .warm: return "식지 않는 찻주전자"
        }
    }
    /// Size of the gift: attack share, ward share per wave, starting mana, heal share per wave.
    var giftSize: CGFloat {
        switch self {
        case .ember: return 0.10
        case .wall: return 0.05
        case .step: return 20
        case .warm: return 0.06
        }
    }
    func giftText(_ times: CGFloat = 1) -> String {
        let v = giftSize * times, pct = Int((v * 100).rounded())
        switch self {
        case .ember: return "전원 공격 +\(pct)%"
        case .wall: return "파도가 시작될 때 전원 방벽 \(pct)%"
        case .step: return "전원 마나 \(Int(v))을 더 가지고 밤을 시작"
        case .warm: return "파도가 시작될 때 전원 체력 \(pct)% 회복"
        }
    }
}

struct SkillInfo {
    let name: String
    let text: String
    let mana: CGFloat
}

/// Two steps (docs/game/03 §11). 작은 소원: `hope` adds up over the journey ("#" = goal). 소원: one scene inside one fight, from the night after the 작은 소원.
struct WishInfo {
    let hope: String
    let goal: CGFloat
    let scene: String
    let count: String          // what the 작은 소원 counts, short enough for the HUD: "막은 피해 120/250"
    let aim: String            // the scene in a few words: "21초 안에 승리"
    var need: Int = 1          // how many times / how many units the scene asks for
    var counted = false        // the battle HUD shows "1/3" instead of "도전"
}

struct BondInfo {
    let name: String
    let text: String
}

enum SkillBook {
    // MARK: mana rules
    static let manaPerAttack: CGFloat = 10
    static let manaPerHit: CGFloat = 5
    static let hitGate: TimeInterval = 0.5       // damage taken gives mana at most once per 0.5 s
    static let castTime: TimeInterval = 0.5

    // MARK: themes
    private static let themeTable: [String: InnTheme] = [
        "hunter": .ember, "witch": .ember, "dragon": .ember, "librarian": .ember,
        "tailor": .wall, "potter": .wall, "giant": .wall, "swordsman": .wall,
        "courier": .step, "rabbit": .step, "clockmaker": .step, "bard": .step,
        "cook": .warm, "bathkeeper": .warm, "guide": .warm, "ferryman": .warm,
    ]
    /// Lumière is the bridge between the groups: she counts for two of the four, dealt at random; once a night the player may turn one of them at random.
    /// Written by `JourneyState.keeperPick` only. nil = no journey yet: 방벽 and 온기 in front, 불씨 and 발걸음 in the back.
    static var keeperPick: [InnTheme]?
    static func keeperDefault(front: Bool) -> [InnTheme] { front ? [.wall, .warm] : [.ember, .step] }
    static func themes(_ id: String, front: Bool) -> [InnTheme] {
        if id == "innkeeper" { let p = keeperPick ?? keeperDefault(front: front); return InnTheme.allCases.filter(p.contains) }
        return themeTable[id].map { [$0] } ?? []
    }
    static func themeNames(_ id: String, front: Bool) -> String { themes(id, front: front).map { $0.name }.joined(separator: "·") }
    /// The group whose skill is cast. For Lumière it follows her row (key or lantern), not the synergies she counts for.
    static func theme(_ id: String, front: Bool) -> InnTheme? {
        if id == "innkeeper" { return front ? .wall : .ember }
        return themeTable[id]
    }
    /// `ids` in party order: the first two stand in the front row.
    /// `cards`: owned cards. A crest (e_ember ...) adds one member to a group that has at least one.
    static func themeCounts(_ ids: [String], cards: [String] = []) -> [InnTheme: Int] {
        var out: [InnTheme: Int] = [:]
        for (i, id) in ids.enumerated() {
            for t in themes(id, front: i < 2) { out[t, default: 0] += 1 }
        }
        if cards.contains("x_lone") { return out.mapValues { _ in 1 } }      // 외톨이: no synergy lights up
        for t in InnTheme.allCases where cards.contains("e_" + t.rawValue) { if let n = out[t] { out[t] = n + 1 } }
        return out
    }
    static func members(of theme: InnTheme) -> [String] {
        JourneyState.guestPool.filter { themeTable[$0] == theme }
    }

    /// "A, B. C" as separate effects, one per line on screen.
    static func parts(_ text: String) -> [String] {
        text.components(separatedBy: ". ").flatMap { $0.components(separatedBy: ", ") }
            .map { $0.hasSuffix(".") ? String($0.dropLast()) : $0 }.filter { !$0.isEmpty }
    }

    // MARK: skills
    static let keeperKey = SkillInfo(name: "문단속", text: "4초간 적의 공격을 끌어옴. 자신 방벽 16%, 동료 방벽 7%", mana: 80)
    static let keeperLantern = SkillInfo(name: "등불 올리기", text: "적 전체에 300%. 동료의 다음 공격 +50%", mana: 60)
    private static let skillTable: [String: SkillInfo] = [
        "hunter": SkillInfo(name: "꿰뚫는 화살", text: "한 명에게 370%, 4초간 불", mana: 80),
        "witch": SkillInfo(name: "별똥 폭발", text: "주변에 210%. 불붙은 적에게 80% 추가", mana: 60),
        "dragon": SkillInfo(name: "한 모금 불", text: "적 전체에 170%, 4초간 불", mana: 60),
        "librarian": SkillInfo(name: "먹물 책갈피", text: "체력이 가장 많은 적에게 300%. 6초간 받는 피해 +25%", mana: 53),
        "tailor": SkillInfo(name: "꿰매기", text: "가장 다친 동료 2명에게 방벽 14%", mana: 60),
        "potter": SkillInfo(name: "두 겹 굽기", text: "자신 방벽 17%, 앞열 동료 방벽 7%", mana: 80),
        "giant": SkillInfo(name: "쿵!", text: "앞열 적에게 240%, 1초 기절. 4초간 공격을 끌어옴", mana: 90),
        "swordsman": SkillInfo(name: "마무리 베기", text: "체력이 가장 적은 적에게 330%. 처치하면 마나 60% 회수", mana: 80),
        "courier": SkillInfo(name: "급행 배달", text: "220%로 3번 연속. 4초간 자기 공격 간격 -30%", mana: 90),
        "rabbit": SkillInfo(name: "달빛 뜀", text: "뒷열 적에게 320%. 다음 공격 2번 회피", mana: 80),
        "clockmaker": SkillInfo(name: "태엽 감기", text: "동료 마나 +22. 적 전체 0.5초 정지", mana: 70),
        "bard": SkillInfo(name: "후렴", text: "6초간 전원 공격 +25%", mana: 80),
        "cook": SkillInfo(name: "한 솥 가득", text: "전원 체력 5% 회복. 가장 다친 동료는 6% 더", mana: 70),
        "bathkeeper": SkillInfo(name: "따뜻한 물", text: "4초간 전원 초당 1.5% 회복, 받는 피해 -25%", mana: 60),
        "guide": SkillInfo(name: "이쪽이에요", text: "가장 위험한 적에게 120%. 5초간 모두가 노리고 받는 피해 +25%. 가장 다친 동료 8% 회복", mana: 60),
        "ferryman": SkillInfo(name: "노 젓기", text: "가까운 적 2명에게 160%. 가장 다친 동료 7% 회복", mana: 70),
    ]
    static func skill(_ id: String, front: Bool) -> SkillInfo? {
        if id == "innkeeper" { return front ? keeperKey : keeperLantern }
        return skillTable[id]
    }

    // MARK: wishes. Goals and scenes were measured with tools/balance/journey.js; keep them equal to tools/balance/wishes.json.
    static let hopeUp: CGFloat = 1.3             // skill strength after the 작은 소원
    static let wishUp: CGFloat = 1.6             // after the 소원 (작은 소원 included)
    static let promptDelivery: TimeInterval = 21 // 배달부: win within this many battle seconds
    static let wishes: [String: WishInfo] = [
        "hunter": WishInfo(hope: "스킬을 #번 쓴다", goal: 6, scene: "보스를 스킬 화살로 2번 맞히고 이긴다", count: "스킬", aim: "보스를 스킬로 2번", need: 2, counted: true),
        "witch": WishInfo(hope: "한 폭발로 2마리 이상을 #번 맞힌다", goal: 3, scene: "한 폭발로 4마리를 맞힌다", count: "함께 터뜨리기", aim: "한 번에 4마리", need: 4),
        "dragon": WishInfo(hope: "스킬로 적에게 불을 #번 붙인다", goal: 10, scene: "적 3마리를 동시에 3초 동안 태운다", count: "불붙이기", aim: "3마리 함께 태우기", need: 3),
        "librarian": WishInfo(hope: "표식을 #번 찍는다", goal: 6, scene: "한 전투에서 서로 다른 적 3마리에게 표식을 찍는다", count: "표식", aim: "서로 다른 3마리 표식", need: 3, counted: true),
        "tailor": WishInfo(hope: "동료들의 방벽으로 피해 #을 막는다", goal: 250, scene: "3명 이상이 방벽을 두른 채 이긴다", count: "막은 피해", aim: "3명 방벽 두르고 승리", need: 3),
        "potter": WishInfo(hope: "자기 방벽으로 피해 #을 막는다", goal: 60, scene: "방벽이 깨지고도 끝까지 서서 이긴다", count: "막은 피해", aim: "방벽 깨져도 서서 승리"),
        "giant": WishInfo(hope: "피해 #을 버틴다", goal: 300, scene: "공격을 6번 맞고도 끝까지 서서 이긴다", count: "버틴 피해", aim: "6번 맞고 서서 승리", need: 6, counted: true),
        "swordsman": WishInfo(hope: "스킬을 #번 쓴다", goal: 6, scene: "한 파도의 마지막 적을 직접 벤다", count: "스킬", aim: "파도의 마지막 적 베기"),
        "courier": WishInfo(hope: "스킬로 적을 #번 맞힌다", goal: 18, scene: "정시 배달: 21초 안에 이긴다", count: "명중", aim: "21초 안에 승리"),
        "rabbit": WishInfo(hope: "스킬을 #번 쓴다", goal: 6, scene: "공격을 3번 피하고 끝까지 서서 이긴다", count: "스킬", aim: "3번 피하고 승리", need: 3, counted: true),
        "clockmaker": WishInfo(hope: "동료 마나를 #만큼 채운다", goal: 200, scene: "네 명이 2초 안에 모두 스킬을 쓴다", count: "채운 마나", aim: "넷이 함께 스킬", need: 4),
        "bard": WishInfo(hope: "후렴을 #번 부른다", goal: 6, scene: "후렴 한 번 동안 동료 2명이 스킬을 쓴다", count: "후렴", aim: "후렴 중 2명 스킬", need: 2),
        "cook": WishInfo(hope: "체력 #을 회복시킨다", goal: 75, scene: "아무도 쓰러지지 않고 이긴다", count: "회복량", aim: "모두 무사히 승리"),
        "bathkeeper": WishInfo(hope: "체력 #을 회복시킨다", goal: 60, scene: "절반 아래로 다친 동료를 60%까지 데운다", count: "회복량", aim: "반 아래 동료 60%까지"),
        "guide": WishInfo(hope: "적을 #번 가리킨다", goal: 6, scene: "붉은 문(정예)을 골라 이긴다", count: "가리키기", aim: "붉은 문에서 승리"),
        "ferryman": WishInfo(hope: "아무도 쓰러지지 않은 밤을 #번 보낸다", goal: 2, scene: "체력 40% 아래로 다친 동료까지 모두 살려 이긴다", count: "무사한 밤", aim: "40% 아래 동료 살려 승리"),
    ]
    /// Guests who join late need less. `since` = first night they fight in.
    static func hopeGoal(_ id: String, since: Int) -> CGFloat {
        guard let w = wishes[id] else { return 0 }
        return max(1, (w.goal * (since > 10 ? 0.4 : (since > 5 ? 0.6 : 1))).rounded())
    }
    static func hopeText(_ id: String, since: Int) -> String {
        (wishes[id]?.hope ?? "").replacingOccurrences(of: "#", with: "\(Int(hopeGoal(id, since: since)))")
    }

    // MARK: bonds. Locked until the guest's wish comes true; then that guest's own skill changes.
    static let bonds: [String: BondInfo] = [
        "hunter": BondInfo(name: "열쇠구멍 조준", text: "화살이 옆에 선 적까지 같은 위력으로 꿰뚫음"),
        "witch": BondInfo(name: "두 번째 별똥", text: "폭발이 60% 위력으로 한 번 더 터짐"),
        "dragon": BondInfo(name: "꺼지지 않는 불", text: "스킬 피해 +25%. 용이 붙인 불은 꺼지지 않음"),
        "librarian": BondInfo(name: "이어지는 책장", text: "두 번째로 체력이 많은 적에게도 70% 위력으로 표식"),
        "tailor": BondInfo(name: "안감 덧대기", text: "방벽을 받은 동료 마나 +18"),
        "potter": BondInfo(name: "다시 굽는 그릇", text: "방벽이 깨지면 마나 40을 돌려받음"),
        "giant": BondInfo(name: "흔들리는 마루", text: "뒷열 적까지 맞고 1.6초 기절"),
        "swordsman": BondInfo(name: "이어 베기", text: "베고 나서 가장 약한 적을 한 번 더 벰"),
        "courier": BondInfo(name: "한 통 더", text: "3번 연속이 5번 연속으로"),
        "rabbit": BondInfo(name: "같이 뛰기", text: "앞열 동료도 다음 공격을 1번 회피"),
        "clockmaker": BondInfo(name: "맞물린 톱니", text: "루미에의 마나를 50 더 채움"),
        "bard": BondInfo(name: "문 앞 합창", text: "후렴 동안 전원 공격 간격 -15%"),
        "cook": BondInfo(name: "한 숟갈만 더", text: "전투마다 한 번, 쓰러질 동료를 체력 15%로 붙잡음"),
        "bathkeeper": BondInfo(name: "오래 데운 물", text: "7초 동안 이어지고, 멈춤과 봉인을 풀어 줌"),
        "guide": BondInfo(name: "먼 등불", text: "가리킨 적이 쓰러지면 전원 마나 +15. 문이 하나 더 나타남"),
        "ferryman": BondInfo(name: "등불 따라 젓는 노", text: "적 전체를 0.8초 밀어내고, 전원을 회복"),
    ]

    /// Guestbook line "같은 시너지": the other guests of the same synergy.
    static func partnerLine(_ id: String) -> String {
        if id == "innkeeper" { return "네 시너지 중 두 개를 맡아요. 밤마다 한 번, 하나를 무작위로 바꿀 수 있어요" }
        guard let t = themeTable[id] else { return "" }
        let names = members(of: t).filter { $0 != id }.map { BattleScene.specs[$0]?.name ?? $0 }
        return t.name + " · " + names.joined(separator: ", ")
    }
}
