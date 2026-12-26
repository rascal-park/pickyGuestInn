import Foundation
import CoreGraphics

/// docs/game/12: persistent progress across journeys. No stat boosts. Pure rules + Codable JSON (portable to Android).
struct MetaProgress: Codable, Equatable {
    var version = 1
    var journeys = 0            // finished journeys (win or lose)
    var lanterns = 0            // docs/game/04 §1: 등불, the only currency kept between journeys: longer nights or outfits, the player chooses
    var joins: [String: Int] = [:]  // docs/game/12 #3: journeys each guest has joined
    var clears: [String: Int] = [:] // journeys each guest saw through to dawn (cleared); "innkeeper" = every clear. Guestbook stories 1·2·3 open on the 1st·2nd·3rd clear
    var maxLevel = 0            // docs/game/12 #4: highest "longer night" level unlocked with 등불 (0 = only the ordinary night)
    var level = 0               // level chosen for the next journey
    var bestCleared = 0         // hardest level that has been cleared
    var firstClears: [Int] = []     // levels whose first clear has been paid for
    var lastNote = ""           // what the last journey's 등불 were for (end screen)

    init() {}
    init(from d: Decoder) throws {   // older saves lack the newer keys
        let c = try d.container(keyedBy: CodingKeys.self)
        version = try c.decodeIfPresent(Int.self, forKey: .version) ?? 1
        journeys = try c.decodeIfPresent(Int.self, forKey: .journeys) ?? 0
        if let l = try c.decodeIfPresent(Int.self, forKey: .lanterns) { lanterns = l }
        else { lanterns = try d.container(keyedBy: OldKeys.self).decodeIfPresent(Int.self, forKey: .reputation) ?? 0 }      // saves from before 등불: as many as the 평판
        joins = try c.decodeIfPresent([String: Int].self, forKey: .joins) ?? [:]
        clears = try c.decodeIfPresent([String: Int].self, forKey: .clears) ?? [:]
        maxLevel = try c.decodeIfPresent(Int.self, forKey: .maxLevel) ?? 0
        level = try c.decodeIfPresent(Int.self, forKey: .level) ?? 0
        bestCleared = try c.decodeIfPresent(Int.self, forKey: .bestCleared) ?? 0
        firstClears = try c.decodeIfPresent([Int].self, forKey: .firstClears) ?? (bestCleared > 0 ? Array(0...bestCleared) : [])
    }

    private enum OldKeys: String, CodingKey { case reputation }

    static let levelCap = 5
    /// `title` of whoever has cleared the hardest level.
    var honour: String? { bestCleared >= Self.levelCap ? "새벽을 본 사람" : nil }
    /// Price of 난이도 1...5, only in 등불, so that they compete with the outfits.
    static func levelPrice(_ l: Int) -> Int? { (1...levelCap).contains(l) ? 100 + 100 * l : nil }
    var nextLevelPrice: Int? { Self.levelPrice(maxLevel + 1) }
    mutating func openLevel() -> Bool {
        guard let price = nextLevelPrice, lanterns >= price else { return false }
        lanterns -= price; maxLevel += 1
        return true
    }
    static let regularSteps = [3, 6, 10]
    /// Regular stage 0...3 from the number of joins.
    static func regularStage(joins: Int) -> Int { regularSteps.filter { joins >= $0 }.count }
    func stage(of id: String) -> Int { Self.regularStage(joins: joins[id] ?? 0) }
    /// Clears this guest was part of (the innkeeper is on every journey).
    func clearCount(_ id: String) -> Int { clears[id] ?? 0 }

    /// docs/game/12: the deeper the night the more it pays (8, 10, 12 by zone), guardians 15, 25, 35, a wish 10, the clear 125.
    static let bossPay = [5: 15, 10: 25, 14: 35], clearPay = 125, wishPay = 10, firstPay = 100
    static func nightPay(_ won: Int) -> Int { won < 1 ? 0 : (1...won).reduce(0) { $0 + 6 + 2 * JourneyState.zone(of: $1) } }
    static func guardPay(_ won: Int) -> Int { bossPay.filter { $0.key <= won }.values.reduce(0, +) }
    static func score(nightsWon: Int, wishes: Int, cleared: Bool) -> Int {
        nightPay(nightsWon) + guardPay(nightsWon) + wishes * wishPay + (cleared ? clearPay : 0)
    }
    /// 등불 are shown from the end of the first journey.
    var showsLanterns: Bool { journeys >= 1 }
    /// docs/game/12 #2 (start choice) opens from the 2nd journey; the current free first-guest pick stays for everyone.
    var startChoiceN: Int { journeys >= 1 ? 2 : 0 }
    /// Adds one finished journey. Returns the 등불 earned.
    @discardableResult
    mutating func record(nightsWon: Int, wishes: Int, cleared: Bool, joined: [String] = [], level: Int = 0) -> Int {
        journeys += 1
        for id in Set(joined) where id != "innkeeper" { joins[id, default: 0] += 1 }
        if cleared { for id in Set(joined).union(["innkeeper"]) { clears[id, default: 0] += 1 } }
        let times = NightLevel.of(level).lanterns, first = cleared && !firstClears.contains(level)
        let earned = Int((Double(Self.score(nightsWon: nightsWon, wishes: wishes, cleared: cleared)) * times).rounded()) + (first ? Self.firstPay : 0)
        if cleared { bestCleared = max(bestCleared, level) }
        if first { firstClears.append(level) }
        lastNote = ["밤 \(Self.nightPay(nightsWon))", Self.guardPay(nightsWon) > 0 ? "보스 \(Self.guardPay(nightsWon))" : nil, wishes > 0 ? "소원 \(wishes * Self.wishPay)" : nil, cleared ? "완주 \(Self.clearPay)" : nil,
                    level > 0 ? "난이도 ×" + String(format: "%g", times) : nil, first ? "첫 완주 +\(Self.firstPay)" : nil].compactMap { $0 }.joined(separator: " · ")
        lanterns += earned
        return earned
    }

    private static let key = "metaProgress"
    static func load() -> MetaProgress {
        guard let d = UserDefaults.standard.data(forKey: key), let m = try? JSONDecoder().decode(MetaProgress.self, from: d) else { return MetaProgress() }
        return m
    }
    func save() { if let d = try? JSONEncoder().encode(self) { UserDefaults.standard.set(d, forKey: Self.key) } }
}

/// 난이도 (docs/game/05 §1). Only the enemies get stronger; every level adds one thing to the ones before. `foe` and `gain` list what is new.
/// The rules themselves: `JourneyState.encounter`, `enterMaintenance`, `rewardCount`, `bonusPicks`, `fightEnded`.
struct NightLevel {
    let name: String, say: String, foe: [String], gain: [String], lanterns: Double

    static func of(_ level: Int) -> NightLevel { all[min(max(0, level), all.count - 1)] }
    static func title(_ level: Int) -> String { level == 0 ? all[0].name : "난이도 \(level) · " + of(level).name }

    static let strongAtk: CGFloat = 1.4, strongHp: CGFloat = 1.2, strongGold = 10
    static let tough: [CGFloat] = [1, 1.02, 1.05, 1.15, 1.21, 1.26]      // HP of every foe; attack grows by its square root
    static let early: CGFloat = 0.4      // share of `tough` that already counts on nights 2-5: there must be time to build a party
    static let extraFrom = 11            // 불청객: from the third zone on
    static let bossGold = 30
    static let all: [NightLevel] = [
        NightLevel(name: "보통의 밤", say: "처음 오신 분께 권하는 밤입니다.", foe: [], gain: [], lanterns: 1),
        NightLevel(name: "강화 몬스터", say: "유난히 사나운 녀석이 하나 섞여 있습니다.", foe: ["3번째 밤부터 강화 몬스터 1마리 등장 (보스전 제외)", "강화 몬스터: 공격력 +40%, 체력 +20%", "모든 적 체력 +2%, 공격 +1%"], gain: ["강화 몬스터를 처치하면 골드 +10"], lanterns: 1.2),
        NightLevel(name: "뒤척이는 밤", say: "바깥이 시끄러워 깊이 잠들지 못합니다.", foe: ["정비할 때 체력 회복 60% → 50%", "모든 적 체력 +5%, 공격 +2%"], gain: ["보상 카드 후보 3장 → 4장"], lanterns: 1.4),
        NightLevel(name: "벼르고 온 문지기", say: "문지기가 이를 갈며 기다립니다.", foe: ["모든 적 체력 +15%, 공격 +7%"], gain: ["보스를 이기면 골드 +30"], lanterns: 1.7),
        NightLevel(name: "불청객", say: "예약에 없던 손님이 하나 더 왔습니다.", foe: ["11번째 밤부터 몬스터 1마리 추가", "모든 적 체력 +21%, 공격 +10%"], gain: ["5번째, 10번째 밤을 넘기면 카드 1장 추가 선택"], lanterns: 2.1),
        NightLevel(name: "새벽은 멀다", say: "오늘 밤은 유난히 깁니다.", foe: ["강화 몬스터가 두 번째 파도에도 등장", "정비할 때 체력 회복 50% → 45%", "모든 적 체력 +26%, 공격 +12%"], gain: ["완주하면 칭호 ‘새벽을 본 사람’"], lanterns: 2.6),
    ]
}
