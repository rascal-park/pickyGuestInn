import CoreGraphics
import Foundation

/// docs/31: one guest = one synergy group (시너지) + one mana skill + one wish that opens its bond (인연).
/// Names are first drafts until GPT confirms them. Numbers come from tools/balance/design.json; change both together.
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
        case .ember: return "불씨 손님의 스킬이 적에게 불을 붙입니다. 불 피해 ×1.5, 지속 +2초."
        case .wall: return "방벽 +25%. 파도가 시작될 때 전원 방벽 6%."
        case .step: return "전원 마나 30으로 밤을 시작합니다."
        case .warm: return "회복 +30%. 파도가 시작될 때 전원 체력 8% 회복."
        }
    }
    /// Extra effect at three members.
    var textThree: String {
        switch self {
        case .ember: return "불 피해 ×3.5. 불붙은 적이 쓰러지면 주변으로 폭발합니다."
        case .wall: return "방벽이 깨지면 파편이 적 2명을 찌릅니다."
        case .step: return "누군가 스킬을 쓸 때마다 다른 동료 마나 +12."
        case .warm: return "넘친 회복이 방벽이 됩니다 (최대 체력 25%까지)."
        }
    }
    func text(count: Int) -> String { count >= 3 ? textTwo + " " + textThree : textTwo }
}

struct SkillInfo {
    let name: String
    let text: String
    let mana: CGFloat
}

struct WishInfo {
    let text: String
    let goal: CGFloat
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
    /// Lumière counts as 방벽 with the key (front row) and as 불씨 with the lantern (back row).
    static func theme(_ id: String, front: Bool) -> InnTheme? {
        if id == "innkeeper" { return front ? .wall : .ember }
        return themeTable[id]
    }
    /// `ids` in party order: the first two stand in the front row.
    static func themeCounts(_ ids: [String]) -> [InnTheme: Int] {
        var out: [InnTheme: Int] = [:]
        for (i, id) in ids.enumerated() {
            if let t = theme(id, front: i < 2) { out[t, default: 0] += 1 }
        }
        return out
    }
    static func members(of theme: InnTheme) -> [String] {
        JourneyState.guestPool.filter { themeTable[$0] == theme }
    }

    // MARK: skills
    static let keeperKey = SkillInfo(name: "문단속", text: "4초간 적의 공격을 끌어옴. 자신 방벽 16%, 동료 방벽 7%", mana: 80)
    static let keeperLantern = SkillInfo(name: "등불 올리기", text: "적 전체에 300%. 동료의 다음 공격 +50%", mana: 60)
    private static let skillTable: [String: SkillInfo] = [
        "hunter": SkillInfo(name: "꿰뚫는 화살", text: "한 명에게 340%, 4초간 불", mana: 80),
        "witch": SkillInfo(name: "별똥 폭발", text: "주변에 210%. 불붙은 적에게 80% 추가", mana: 60),
        "dragon": SkillInfo(name: "한 모금 불", text: "적 전체에 170%, 4초간 불", mana: 60),
        "librarian": SkillInfo(name: "먹물 책갈피", text: "체력이 가장 많은 적에게 240%. 6초간 받는 피해 +25%", mana: 50),
        "tailor": SkillInfo(name: "꿰매기", text: "가장 다친 동료 2명에게 방벽 12%", mana: 60),
        "potter": SkillInfo(name: "두 겹 굽기", text: "자신 방벽 16%, 앞열 동료 방벽 6%", mana: 80),
        "giant": SkillInfo(name: "쿵!", text: "앞열 적에게 120%, 0.8초 기절. 4초간 공격을 끌어옴", mana: 90),
        "swordsman": SkillInfo(name: "마무리 베기", text: "체력이 가장 적은 적에게 270%. 처치하면 마나 절반 회수", mana: 80),
        "courier": SkillInfo(name: "급행 배달", text: "180%로 3번 연속. 4초간 자기 공격 간격 -30%", mana: 90),
        "rabbit": SkillInfo(name: "달빛 뜀", text: "뒷열 적에게 180%. 다음 공격 2번 회피", mana: 80),
        "clockmaker": SkillInfo(name: "태엽 감기", text: "동료 마나 +22. 적 전체 0.5초 정지", mana: 70),
        "bard": SkillInfo(name: "후렴", text: "6초간 전원 공격 +25%", mana: 80),
        "cook": SkillInfo(name: "한 솥 가득", text: "전원 체력 7% 회복. 가장 다친 동료는 8% 더", mana: 70),
        "bathkeeper": SkillInfo(name: "따뜻한 물", text: "4초간 전원 초당 2.5% 회복, 받는 피해 -25%", mana: 60),
        "guide": SkillInfo(name: "이쪽이에요", text: "가장 위험한 적에게 120%. 5초간 모두가 노리고 받는 피해 +25%. 가장 다친 동료 12% 회복", mana: 60),
        "ferryman": SkillInfo(name: "노 젓기", text: "가까운 적 2명에게 160%. 가장 다친 동료 10% 회복", mana: 70),
    ]
    static func skill(_ id: String, front: Bool) -> SkillInfo? {
        if id == "innkeeper" { return front ? keeperKey : keeperLantern }
        return skillTable[id]
    }

    // MARK: wishes. Progress adds up over the whole journey (about 2-3 nights after joining).
    static let wishes: [String: WishInfo] = [
        "hunter": WishInfo(text: "적 5마리를 쓰러뜨린다", goal: 5),
        "witch": WishInfo(text: "폭발로 적을 5번 맞힌다", goal: 5),
        "dragon": WishInfo(text: "불붙은 적 8마리가 쓰러진다", goal: 8),
        "librarian": WishInfo(text: "표식이 찍힌 적 3마리가 쓰러진다", goal: 3),
        "tailor": WishInfo(text: "동료들의 방벽으로 피해 150을 막는다", goal: 150),
        "potter": WishInfo(text: "자기 방벽으로 피해 20을 막는다", goal: 20),
        "giant": WishInfo(text: "피해 150을 버틴다", goal: 150),
        "swordsman": WishInfo(text: "적 5마리를 쓰러뜨린다", goal: 5),
        "courier": WishInfo(text: "적 6마리를 쓰러뜨린다", goal: 6),
        "rabbit": WishInfo(text: "적 4마리를 쓰러뜨린다", goal: 4),
        "clockmaker": WishInfo(text: "스킬을 3번 쓴다", goal: 3),
        "bard": WishInfo(text: "스킬을 3번 쓴다", goal: 3),
        "cook": WishInfo(text: "체력 60을 회복시킨다", goal: 60),
        "bathkeeper": WishInfo(text: "체력 50을 회복시킨다", goal: 50),
        "guide": WishInfo(text: "가리킨 적 3마리가 쓰러진다", goal: 3),
        "ferryman": WishInfo(text: "아무도 쓰러지지 않은 밤을 2번 보낸다", goal: 2),
    ]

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
        if id == "innkeeper" { return "앞열이면 방벽, 뒷열이면 불씨" }
        guard let t = themeTable[id] else { return "" }
        let names = members(of: t).filter { $0 != id }.map { BattleScene.specs[$0]?.name ?? $0 }
        return t.name + " · " + names.joined(separator: ", ")
    }
}
