import Foundation
import CoreGraphics

/// docs/15: persistent progress across journeys. No stat boosts. Pure rules + Codable JSON (portable to Android).
struct MetaProgress: Codable, Equatable {
    var version = 1
    var journeys = 0            // finished journeys (win or lose)
    var lanterns = 0            // docs/39 §1: 등불, the only currency kept between journeys: longer nights or outfits, the player chooses
    var joins: [String: Int] = [:]  // docs/15 #3: journeys each guest has joined
    var maxLevel = 0            // docs/15 #4: highest "longer night" level unlocked with 등불 (0 = only the ordinary night)
    var level = 0               // level chosen for the next journey
    var bestCleared = 0         // hardest level that has been cleared

    init() {}
    init(from d: Decoder) throws {   // older saves lack the newer keys
        let c = try d.container(keyedBy: CodingKeys.self)
        version = try c.decodeIfPresent(Int.self, forKey: .version) ?? 1
        journeys = try c.decodeIfPresent(Int.self, forKey: .journeys) ?? 0
        if let l = try c.decodeIfPresent(Int.self, forKey: .lanterns) { lanterns = l }
        else { lanterns = try d.container(keyedBy: OldKeys.self).decodeIfPresent(Int.self, forKey: .reputation) ?? 0 }      // saves from before 등불: as many as the 평판
        joins = try c.decodeIfPresent([String: Int].self, forKey: .joins) ?? [:]
        maxLevel = try c.decodeIfPresent(Int.self, forKey: .maxLevel) ?? 0
        level = try c.decodeIfPresent(Int.self, forKey: .level) ?? 0
        bestCleared = try c.decodeIfPresent(Int.self, forKey: .bestCleared) ?? 0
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

    /// docs/15: nights won x10 + wishes x5 + zone/final bosses x20 + clear 100.
    static func score(nightsWon: Int, wishes: Int, cleared: Bool) -> Int {
        let bosses = nightsWon / 4          // nights 4, 8, 12 are boss nights
        return nightsWon * 10 + wishes * 5 + bosses * 20 + (cleared ? 100 : 0)
    }
    /// 등불 are shown from the end of the first journey.
    var showsLanterns: Bool { journeys >= 1 }
    /// docs/15 #2 (start choice) opens from the 2nd journey; the current free first-guest pick stays for everyone.
    var startChoiceN: Int { journeys >= 1 ? 2 : 0 }
    /// Adds one finished journey. Returns the 등불 earned.
    @discardableResult
    mutating func record(nightsWon: Int, wishes: Int, cleared: Bool, joined: [String] = [], level: Int = 0) -> Int {
        journeys += 1
        for id in Set(joined) where id != "innkeeper" { joins[id, default: 0] += 1 }
        let earned = Int((Double(Self.score(nightsWon: nightsWon, wishes: wishes, cleared: cleared)) * NightLevel.of(level).lanterns).rounded())
        if cleared { bestCleared = max(bestCleared, level) }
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

/// 난이도 (docs/42 §1). Only the enemies get stronger; every level adds one thing to the ones before. `foe` and `gain` list what is new.
/// The rules themselves: `JourneyState.encounter`, `enterMaintenance`, `rewardCount`, `bonusPicks`, `fightEnded`.
struct NightLevel {
    let name: String, say: String, foe: [String], gain: [String], lanterns: Double

    static func of(_ level: Int) -> NightLevel { all[min(max(0, level), all.count - 1)] }
    static func title(_ level: Int) -> String { level == 0 ? all[0].name : "난이도 \(level) · " + of(level).name }

    static let strongAtk: CGFloat = 1.4, strongHp: CGFloat = 1.2, strongGold = 10
    static let tough: [CGFloat] = [1, 1.04, 1.04, 1.09, 1.15, 1.2]      // HP of every foe; attack grows by its square root
    static let bossHp: CGFloat = 1.15, bossAtk: CGFloat = 1.1, bossGold = 30
    static let all: [NightLevel] = [
        NightLevel(name: "보통의 밤", say: "처음 오신 분께 권하는 밤입니다.", foe: [], gain: [], lanterns: 1),
        NightLevel(name: "강화 몬스터", say: "유난히 사나운 녀석이 하나 섞여 있습니다.", foe: ["3번째 밤부터 강화 몬스터 1마리 등장 (보스전 제외)", "강화 몬스터: 공격력 +40%, 체력 +20%", "모든 적 체력 +4%, 공격 +2%"], gain: ["강화 몬스터를 처치하면 골드 +10"], lanterns: 1.1),
        NightLevel(name: "뒤척이는 밤", say: "바깥이 시끄러워 깊이 잠들지 못합니다.", foe: ["정비할 때 체력 회복 60% → 50%"], gain: ["보상 카드 후보 3장 → 4장"], lanterns: 1.25),
        NightLevel(name: "벼르고 온 문지기", say: "문지기가 이를 갈며 기다립니다.", foe: ["보스 체력 +15%, 공격력 +10%", "모든 적 체력 +9%, 공격 +4%"], gain: ["보스를 이기면 골드 +30"], lanterns: 1.4),
        NightLevel(name: "불청객", say: "예약에 없던 손님이 하나 더 왔습니다.", foe: ["5번째 밤부터 몬스터 1마리 추가", "모든 적 체력 +15%, 공격 +7%"], gain: ["4번째, 8번째 밤을 넘기면 카드 2장 추가 선택"], lanterns: 1.7),
        NightLevel(name: "새벽은 멀다", say: "오늘 밤은 유난히 깁니다.", foe: ["강화 몬스터가 두 번째 파도에도 등장", "모든 적 체력 +20%, 공격 +10%"], gain: ["완주하면 칭호 ‘새벽을 본 사람’"], lanterns: 2),
    ]
}
