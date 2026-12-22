import Foundation
import CoreGraphics

/// docs/15: persistent progress across journeys. No stat boosts. Pure rules + Codable JSON (portable to Android).
struct MetaProgress: Codable, Equatable {
    var version = 1
    var journeys = 0            // finished journeys (win or lose)
    var reputation = 0          // cumulative score
    var lanterns = 0            // docs/39 §1: 등불, earned like the reputation and spent on longer nights (later on outfits)
    var claimed: [Int] = []     // reputation tiers already shown as unlocked
    var joins: [String: Int] = [:]  // docs/15 #3: journeys each guest has joined
    var maxLevel = 0            // docs/15 #4: highest "longer night" level unlocked (0 = locked, opens after the first clear)
    var level = 0               // level chosen for the next journey

    init() {}
    init(from d: Decoder) throws {   // older saves lack the newer keys
        let c = try d.container(keyedBy: CodingKeys.self)
        version = try c.decodeIfPresent(Int.self, forKey: .version) ?? 1
        journeys = try c.decodeIfPresent(Int.self, forKey: .journeys) ?? 0
        reputation = try c.decodeIfPresent(Int.self, forKey: .reputation) ?? 0
        lanterns = try c.decodeIfPresent(Int.self, forKey: .lanterns) ?? reputation      // the first time: as many as the reputation so far
        claimed = try c.decodeIfPresent([Int].self, forKey: .claimed) ?? []
        joins = try c.decodeIfPresent([String: Int].self, forKey: .joins) ?? [:]
        maxLevel = try c.decodeIfPresent(Int.self, forKey: .maxLevel) ?? 0
        level = try c.decodeIfPresent(Int.self, forKey: .level) ?? 0
    }

    static let levelCap = 5
    static let levelStep = 0.08
    /// Enemy hp/attack multiplier of a level (+8% each, on top of the night growth).
    static func levelScale(_ level: Int) -> CGFloat { 1 + CGFloat(levelStep) * CGFloat(level) }
    /// Price of opening 더 긴 밤 2...5 early. Stage 1 always comes with the first clear.
    static func levelPrice(_ l: Int) -> Int? { (2...levelCap).contains(l) ? 100 + 100 * l : nil }
    var nextLevelPrice: Int? { maxLevel >= 1 ? Self.levelPrice(maxLevel + 1) : nil }
    mutating func openLevel() -> Bool {
        guard let price = nextLevelPrice, lanterns >= price else { return false }
        lanterns -= price; maxLevel += 1
        return true
    }
    static let regularSteps = [3, 6, 10]
    /// Regular stage 0...3 from the number of joins.
    static func regularStage(joins: Int) -> Int { regularSteps.filter { joins >= $0 }.count }
    func stage(of id: String) -> Int { Self.regularStage(joins: joins[id] ?? 0) }

    static let tiers = [50, 150, 300, 500, 800, 1200]

    /// docs/15: nights won x10 + wishes x5 + zone/final bosses x20 + clear 100.
    static func score(nightsWon: Int, wishes: Int, cleared: Bool) -> Int {
        let bosses = nightsWon / 4          // nights 4, 8, 12 are boss nights
        return nightsWon * 10 + wishes * 5 + bosses * 20 + (cleared ? 100 : 0)
    }
    /// Number of tiers reached by a score.
    static func tierCount(_ rep: Int) -> Int { tiers.filter { rep >= $0 }.count }
    /// Reputation is shown from the end of the first journey.
    var showsReputation: Bool { journeys >= 1 }
    /// docs/15 #2 (start choice) opens from the 2nd journey; the current free first-guest pick stays for everyone.
    var startChoiceN: Int { journeys >= 1 ? 2 : 0 }
    var tier: Int { Self.tierCount(reputation) }
    var nextTier: Int? { Self.tiers.first { reputation < $0 } }

    /// Adds one finished journey. Returns the tier numbers newly reached.
    @discardableResult
    mutating func record(nightsWon: Int, wishes: Int, cleared: Bool, joined: [String] = []) -> [Int] {
        journeys += 1
        for id in Set(joined) where id != "innkeeper" { joins[id, default: 0] += 1 }
        if cleared {   // first clear opens level 1; clearing level L opens L+1
            maxLevel = min(Self.levelCap, max(maxLevel, level + 1, 1))
        }
        let earned = Self.score(nightsWon: nightsWon, wishes: wishes, cleared: cleared)
        reputation += earned; lanterns += earned
        let reached = (1...max(1, Self.tiers.count)).filter { $0 <= tier && !claimed.contains($0) }
        claimed += reached
        return reached
    }

    private static let key = "metaProgress"
    static func load() -> MetaProgress {
        guard let d = UserDefaults.standard.data(forKey: key), let m = try? JSONDecoder().decode(MetaProgress.self, from: d) else { return MetaProgress() }
        return m
    }
    func save() { if let d = try? JSONEncoder().encode(self) { UserDefaults.standard.set(d, forKey: Self.key) } }
}
