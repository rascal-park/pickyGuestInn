import CoreGraphics
import Foundation

/// One journey (run) = fifteen nights. Pure rules, no UI: BattleScreen draws it, BattleScene fights it.
/// Night 1 is fixed (slimes). The others offer doors, zone by zone; night 15 is the dawn door and the final boss.

struct Buffs: Equatable, Codable {
    var attack: CGFloat = 1       // ally damage multiplier
    var hp: CGFloat = 1           // ally max hp multiplier
    var haste: CGFloat = 1        // ally attack interval multiplier (lower = faster)
}

struct Encounter {
    var title: String
    var waves: [[String]]
    var foeHp: CGFloat = 1
    var foeAtk: CGFloat = 1
    var intro: String = "적이 몰려온다"
    var area: String = "first"      // AreaData id: which battle background
    var boss = false                // boss night: the scene darkens the background
    var bossHp: CGFloat = 1         // extra multipliers on the boss unit only (docs/game/07_BALANCE.md)
    var gate = 0                    // zone (1...3) whose 문지기 stands tonight: nights 5, 10, 14 (docs/game/24 §6). 0 = no gatekeeper words
    var bossAtk: CGFloat = 1
    var strong = 0                  // 강화 몬스터: one in each of the first n waves (docs/game/05 §1)
    var elite: String? = nil        // red door (docs/game/09 #1): barrier / charge / summon / rage. One elite in the last ordinary wave
}

enum DoorKind: String, CaseIterable, Codable {
    case graveyard, antNest, wolfDen, mushroom, plains, mountain, dock, clocktower, abyss, frost, theater, library, rooms, dawn, rest, guardian, mystery     // areas: the name hints at the monsters inside
}

struct JourneyDoor: Identifiable, Codable {
    let kind: DoorKind
    var id: String { kind.rawValue }
    var name: String
    let hint: String          // what is behind the door (shown to the player)
    var reward: String        // what it gives (shown to the player)
    let isFight: Bool
    let healBonus: CGFloat    // extra heal at the next maintenance
    let extraChoice: Bool     // one more reward to choose from
    var open = true           // false = planned area, not offered yet
    var zones: ClosedRange<Int> = 1...1    // zones (1...3) in which this door can be offered
    var elite: String? = nil               // red door: elite ability id (nil = ordinary door)
    var bossOf: DoorKind? = nil            // guardian door: the area it guards (its monsters come back, plus the boss)
    var gift: RoomGift? = nil              // what this room gives on top of the three choices; drawn with the door
    var gift2: RoomGift? = nil             // 별이 보이는 창: one more
    var tip: Int? = nil                    // gold on top for a room that costs more HP
}

/// docs/game/04 §1-2: rewards of ordinary rooms. Dealt at random, never the same twice among the doors shown together.
enum RoomGift: String, Codable, CaseIterable {
    case relic, gold, fit, heal, choice, purse, shop, rare, curse
    enum Sure { case relic, fit, rare, curse }      // one more choice that is always of this sort
    var sure: [Sure] {
        switch self { case .relic: return [.relic]; case .fit: return [.fit]; case .rare: return [.rare]; case .curse: return [.rare, .curse]; default: return [] }
    }
    var goldGain: Int { self == .gold ? 45 : self == .purse ? 25 : 0 }
    var healGain: CGFloat { self == .heal ? 0.25 : self == .purse || self == .shop ? 0.1 : 0 }
    func text(tip: Int) -> String {
        let g = goldGain + tip, coins = "골드 +\(g)"
        let own: String
        switch self {
        case .relic: own = "보상에 소품 1개 추가"
        case .gold: own = ""
        case .fit: own = "손님·시너지 카드 1장 추가"
        case .heal: own = "정비 때 체력 +25%"
        case .choice: own = "보상 1장 추가 · 다시 뽑기 무료"
        case .purse: own = "체력 +10%"
        case .shop: own = "상점이 꼭 열림 · 체력 +10%"
        case .rare: own = "희귀 카드 1장 추가"
        case .curse: own = "희귀·저주 카드 1장씩 추가"
        }
        return own.isEmpty ? coins : g > 0 ? own + "\n" + coins : own
    }
}

struct PartyMember: Equatable, Codable {
    let id: String
    var hpFrac: CGFloat       // 0 = down
    var grown = false         // wish fulfilled in this journey: the bond (인연) is open
    var wish: CGFloat? = nil  // 작은 소원 progress of this journey (SkillBook.hopeGoal); optional so older saves load
    var hope: Bool? = nil     // 작은 소원 reached: stronger skill, the 소원 can come true from the next night on
    var since: Int? = nil     // first night this guest fights in (late guests have a smaller goal)
    var seat: Int? = nil      // 0, 1 front row, 2, 3 back row; nil = the first free one in party order (older saves, newcomers)
    var hoped: Bool { grown || hope == true }
    var hopeGoal: CGFloat { SkillBook.hopeGoal(id, since: since ?? 1) }
}

/// Who stands where. Any of the four seats may stay empty, the whole front row too.
extension Array where Element == PartyMember {
    /// The seat of every member, in party order. No seat is ever given twice.
    var seats: [Int] {
        var out = [Int?](repeating: nil, count: count), taken = Set<Int>()
        for (i, m) in enumerated() { if let s = m.seat, (0..<4).contains(s), taken.insert(s).inserted { out[i] = s } }
        for i in indices where out[i] == nil { let s = (0..<4).first { !taken.contains($0) } ?? 3; taken.insert(s); out[i] = s }
        return out.map { $0! }
    }
    func index(seat: Int) -> Int? { seats.firstIndex(of: seat) }
    /// Moves whoever sits at `a` to `b`; a guest already there changes places. The party stays in seat order.
    mutating func move(from a: Int, to b: Int) {
        let now = seats
        guard a != b, (0..<4).contains(b), now.contains(a) else { return }
        for i in indices { self[i].seat = now[i] == a ? b : now[i] == b ? a : now[i] }
        sort { $0.seat! < $1.seat! }
    }
}

enum RewardKind: String, CaseIterable, Codable {
    case attack, hp, haste, heal
    var title: String {
        switch self {
        case .attack: return "화살과 마법이 더 날카로워진다"
        case .hp: return "든든한 밤참을 먹는다"
        case .haste: return "손놀림이 가벼워진다"
        case .heal: return "촛불 곁에서 숨을 돌린다"
        }
    }
    var effect: String {
        switch self {
        case .attack: return "공격 +12%"
        case .hp: return "최대 체력 +12%"
        case .haste: return "공격 간격 -8%"
        case .heal: return "전원 체력 40% 회복"
        }
    }
}

final class JourneyState: ObservableObject {
    enum Step: String, Codable { case prepare, fight, reward, maintenance, doors, event, ended }

    static let totalNights = 15, zoneNights = 5            // 3 zones x 5 nights. Room boss on nights 5, 10, 14 (last picked room), night 15 = dawn door final boss.
    static func zone(of night: Int) -> Int { min(3, (night - 1) / zoneNights + 1) }
    /// Room boss nights: the last night of zones 1 and 2 (5, 10) and night 14 in zone 3, because night 15 is the dawn door (final boss).
    static let roomBossNights: Set<Int> = [5, 10, 14]
    static func isBossNight(_ night: Int) -> Bool { roomBossNights.contains(night) || night == totalNights }
    static let guestPool = ["witch", "hunter", "tailor", "clockmaker", "bard", "cook", "swordsman", "librarian", "potter",
                            "courier", "ferryman", "giant", "bathkeeper", "guide", "rabbit", "dragon"]
    static let clearsKey = "clearCount"
    static var clearCount: Int { UserDefaults.standard.integer(forKey: clearsKey) }
    static let maxParty = 4
    /// x_tight (비좁은 방): the inn only takes 3 including the innkeeper.
    var partyCap: Int { ruleCards.contains("x_tight") ? 3 : Self.maxParty }

    /// Opened from the test menu: nothing is written to the save, 등불 or clear count.
    private let sandbox = TestMode.on
    // for InnTalk only, not saved
    var lastKiller: String?, lastSpeaker: String?
    private(set) var revenge = false
    @Published var step = Step.prepare { didSet { autosave() } }
    @Published var night = 1                       // 1...15
    @Published var party: [PartyMember] = []       // order: first two = front row, rest = back row
    @Published var buffs = Buffs()
    /// The two synergies Lumière counts for: two at random on the first night, one can turn at random between the nights (`turnKeeper`).
    @Published private(set) var keeperPick: [InnTheme]? { didSet { SkillBook.keeperPick = keeperPick; autosave() } }
    @Published private(set) var keeperTurn: [InnTheme] = []      // [before, after] of the last turn, shown until the next one
    @Published var door: JourneyDoor?              // door taken for the current night (nil on night 1)
    @Published var doors: [JourneyDoor] = []
    @Published var rewards: [RewardKind] = []      // legacy (old saves); the night-end choices live in rewardOptions
    @Published var rewardOptions: [String] = []    // night-end 3-pick: "s_<RewardKind>", card id, relic id or "heal"
    @Published var rerolled = false                // this reward screen already used its one reroll
    private(set) var appliedTx: Set<String> = []      // transactionId: one reward/purchase/event outcome is applied once, even after retry or resume
    private(set) var rerollsUsed = 0               // paid rerolls this journey (each costs 10 more)
    @Published var visitors: [String] = []
    @Published var picking: Int?
    @Published var joining: String?                // guest waiting for a free place (party is full): pick who leaves
    @Published var cleared = false
    enum EndKind { case cleared, defeated, forfeited }
    @Published var endKind: EndKind = .defeated     // why the journey ended (summary screen)
    @Published var endNight = 1 {                   // night on which it ended; set last on every ending, so it also writes the play log
        didSet { PlayLog.mark("journey.end", "\(endKind) \(endNight) first=\(firstRun)") }
    }
    var nightsBeaten: Int { endKind == .cleared ? endNight : max(0, endNight - 1) }
    /// What the guest said at the door when sent off (TalkLines `farewell`). Shown once on the lineup screen, then cleared. Not saved.
    @Published var farewellLine: InnTalk.Line?
    @Published var log: [String] = []              // short story of the journey, shown at the end
    @Published var gold = 0                        // docs/game/11: earned per night, spent in the shop
    @Published var shopOpen = false                // this maintenance offers the shop instead of guests
    @Published var lastGain = 0                    // gold earned by the night just won (reward screen)
    @Published var relics: [String] = []           // owned relic ids (passive)
    @Published var ruleCards: [String] = []        // owned rule-changing cards (docs/game/17); battle reads them via ruleFlags
    @Published private(set) var retries = 0        // 되감는 태엽: BattleScreen starts the night again when this changes
    @Published var eventId: String?                // 수상한 문: the event room being shown (nil = none)
    @Published var eventResult: String?            // what the chosen option did (shown until the player moves on)
    @Published var shelfOrder: [String] = []        // shop display order fixed at open; sold slots stay in place (saved)
    @Published var stock: [String] = []            // this shop's goods: card/relic ids ("heal" = 40% heal item)
    private var noShopStreak = 0                   // maintenances in a row without a shop (2 in a row -> next is certain)
    @Published var lanternGain = 0                 // 등불 earned by this journey (end screen)
    private(set) var lanternNote = ""              // what they were for
    @Published var newWishes: [String] = []        // guests whose wish came true tonight (shown on the reward screen)
    @Published var newHopes: [String] = []         // guests whose 작은 소원 came true tonight (shown on the reward screen)
    @Published var level = 0                       // docs/game/12 #4: longer night level of this journey
    @Published var startRelics: [String] = []      // docs/game/12 #2: 3 candidates (2nd journey on)
    private(set) var joinedIds: Set<String> = []   // guests who joined this journey (for regulars, docs/game/12 #3)
    @Published private(set) var statCards: [String] = []      // cards that only move a number (날 선 칼날): the number is in `buffs`, the id is kept so 가진 것 can list them
    @Published private(set) var gifts: [String] = []   // 배웅: groups (InnTheme raw values) of the gifts left so far, one entry per guest sent off
    private(set) var fulfilled: Set<String> = []   // wishes already granted in this journey (each guest once)
    /// docs/game/23 §1: this journey is the guided first one (tutorial on, base level). Decided when the journey starts and saved with it,
    /// so switching the tutorial on again only changes the next new journey.
    private(set) var firstRun = false

    init() { reset() }

    /// Player gives up the run from the pause menu: same result as a defeat on this night (save cleared, meta recorded).
    func forfeit() {
        dropSave(); step = .ended; cleared = false; endKind = .forfeited; endNight = night
        recordMeta(won: max(0, night - 1))
        log.append("\(night)번째 밤, 등불을 거두고 돌아왔다")
    }

    /// `tutorial`: the 첫 판 안내 is on (TutorialFlow.enabled). Only a new journey from the screen passes it; tests and init do not.
    func reset(tutorial: Bool = false) {
        step = .prepare; night = 1; buffs = Buffs(); keeperPick = Array(InnTheme.allCases.shuffled().prefix(2)); keeperTurn = []; door = nil; doors = []; rewards = []; rewardOptions = []; rerolled = false; rerollsUsed = 0; appliedTx = []; visitors = []
        lanternGain = 0; lanternNote = ""; picking = nil; joining = nil; refused = []; cleared = false; endKind = .defeated; endNight = 1; log = []; visited = []; newWishes = []; newHopes = []; fulfilled = []
        gold = 0; statDelta = ""; shopOpen = false; lastGain = 0; noShopStreak = 0; relics = []; ruleCards = []; statCards = []; gifts = []; stock = []; shelfOrder = []; eventId = nil; eventResult = nil
        // Start: the innkeeper alone. Four first guests wait at the door, two of them from the same synergy group (docs/game/04 §4); the player takes 2.
        party = [PartyMember(id: "innkeeper", hpFrac: 1)]
        joinedIds = []
        let meta = MetaProgress.load()
        level = sandbox ? min(MetaProgress.levelCap, UserDefaults.standard.integer(forKey: "inn.testLevel")) : min(meta.level, meta.maxLevel)      // test screens: `-inn.testLevel 4`
        firstRun = tutorial && !sandbox && level == 0
        startRelics = !firstRun && meta.startChoiceN > 0 ? Array(ShopData.allRelics.filter { $0.grade < .epic }.shuffled().prefix(meta.startChoiceN + 1).map { $0.id }) : []
        visitors = firstRun ? Self.guidedVisitors : Self.firstVisitors()
    }

    // MARK: guided first journey (docs/game/23 §1)
    /// Same four for everyone: 거인·재단사 = one 방벽 pair that likes the front row, 사냥꾼 = shoots from the back, 요리사 = 온기.
    static let guidedVisitors = ["giant", "tailor", "hunter", "cook"]
    /// Lumière's 첫 장사 밑천 at the first maintenance with a shop: 22 gold by then and the cheapest good costs 25.
    static let guidedSeedGold = 15
    /// 1밤 cannot be lost on the guided journey (docs/game/23 §2). The tutorial switch still has the last word (TutorialFlow.guardsNight).
    var guardsThisNight: Bool { firstRun && night == 1 && level == 0 }

    static func firstVisitors() -> [String] {
        let pool = guestPool.filter { $0 != "dragon" }
        let theme = InnTheme.allCases.randomElement()!
        let pair = SkillBook.members(of: theme).filter { $0 != "dragon" }.shuffled().prefix(2)
        return (pair + pool.filter { !pair.contains($0) }.shuffled().prefix(2)).shuffled()
    }

    /// docs/game/12 #2: from the 2nd journey the player must take one of the offered small items before opening the door.
    func toggleStartRelic(_ id: String) { relics = relics.contains(id) ? [] : [id] }
    var startChoiceDone: Bool { startRelics.isEmpty || !relics.isEmpty }
    static let maxStartGuests = 2
    var startGuests: Int { party.count - 1 }

    /// Night 1 opening: tap a waiting guest to take (or tap again to send back). 1 or 2 guests, the innkeeper always stays.
    func toggleStart(_ id: String) {
        if let i = party.firstIndex(where: { $0.id == id }) { party.remove(at: i); return }
        guard startGuests < Self.maxStartGuests else { return }
        party.append(PartyMember(id: id, hpFrac: 1))
        joinedIds.insert(id)
        CodexRecord.meet(id)
    }

    /// Some rules moved between cards and relics (docs/game/03 §12): look in both, so older saves keep working.
    func owns(_ id: String) -> Bool { ruleCards.contains(id) || relics.contains(id) }

    var ids: [String] { party.map { $0.id } }
    var isLastNight: Bool { night == Self.totalNights }

    // MARK: wishes (docs/game/03). 작은 소원 adds up over the journey, 소원 is one scene in a fight and opens the bond.
    /// "작은 소원 3/6", then "소원 도전". nil when the bond is open or the guest has no wish.
    static func wishProgress(_ m: PartyMember) -> String? {
        guard !m.grown, SkillBook.wishes[m.id] != nil else { return nil }
        return m.hoped ? "소원 도전" : "작은 소원 \(Int(min(m.hopeGoal, m.wish ?? 0)))/\(Int(m.hopeGoal))"
    }

    /// The same with what is being counted, for the lineup and recruit screens: "작은 소원 · 막은 피해 120/250", "소원 · 21초 안에 승리", "인연 · 한 통 더".
    static func wishNote(_ m: PartyMember) -> String? {
        guard let w = SkillBook.wishes[m.id] else { return nil }
        if m.grown { return "3단계 인연 · " + (SkillBook.bonds[m.id]?.name ?? "열림") }
        if m.hoped { return "2단계 소원 · " + w.aim }
        return "1단계 작은 소원 · \(w.count) \(Int(min(m.hopeGoal, m.wish ?? 0)))/\(Int(m.hopeGoal))"
    }

    // MARK: synergies (docs/game/03): four groups, stronger at two and at three members. `ids` is always in party order.
    struct ActiveSynergy { let name: String, text: String, count: Int }

    static func synergies(for ids: [String], cards: [String] = []) -> [ActiveSynergy] {
        let counts = SkillBook.themeCounts(ids, cards: cards)
        return InnTheme.allCases.compactMap { t -> ActiveSynergy? in
            guard let n = counts[t], n >= 2 else { return nil }
            return ActiveSynergy(name: t.name, text: t.text(count: n), count: n)
        }
    }
    static func has(_ name: String, _ ids: [String]) -> Bool { synergies(for: ids).contains { $0.name == name } }

    /// One chip on the synergy bar: lit from two members on.
    struct SynProgress: Identifiable {
        let theme: InnTheme, name: String, text: String, have: Int, need: Int
        var id: String { name }
        var icon: String { "synergy_\(theme.rawValue)_\(have >= 3 ? 3 : (have == 2 ? 2 : 0))" }
        var lit: Bool { have >= 2 }
        var label: String { "\(name) \(min(have, need))/\(need)" }
    }

    /// Groups with at least one member in the party, the strongest first.
    static func synergyProgress(for ids: [String], cards: [String] = []) -> [SynProgress] {
        let counts = SkillBook.themeCounts(ids, cards: cards)
        let all = InnTheme.allCases.compactMap { t -> SynProgress? in
            guard let n = counts[t], n > 0 else { return nil }
            let next: String
            switch n {
            case 1: next = "1명 더 모이면: " + t.textTwo
            case 2...4: next = t.text(count: n) + " 1명 더 모이면: " + t.step(n + 1)
            default: next = t.text(count: n)
            }
            return SynProgress(theme: t, name: t.name, text: next, have: n, need: min(5, max(2, n + 1)))
        }
        return all.sorted { $0.have > $1.have }
    }

    /// Synergy members before and after `id` joins, or takes the place of the member at `leaving`. Only the groups that change; 5 is the most that counts.
    func synergyChanges(_ id: String, leaving: Int? = nil) -> [(theme: InnTheme, from: Int, to: Int)] {
        var next = ids
        if let leaving { next[leaving] = id } else { next.append(id) }
        let before = SkillBook.themeCounts(ids, cards: ruleCards), after = SkillBook.themeCounts(next, cards: ruleCards)
        return InnTheme.allCases.compactMap { t in
            let a = min(5, before[t] ?? 0), b = min(5, after[t] ?? 0)
            return a == b ? nil : (theme: t, from: a, to: b)
        }
    }

    /// Five of one synergy: that one of Lumière's is safe, only her other one can turn.
    var keeperHeld: InnTheme? { let c = SkillBook.themeCounts(ids, cards: ruleCards); return keeperPick?.first { (c[$0] ?? 0) >= 5 } }
    /// Once between two nights, only if the player asks for it: one of her two, at random, turns into one of the two she does not have.
    var canTurnKeeper: Bool { step == .maintenance && keeperPick != nil && !appliedTx.contains("keeper.n\(night)") }
    func turnKeeper() {
        guard canTurnKeeper, let now = keeperPick, let out = now.filter({ $0 != keeperHeld }).randomElement(), let next = InnTheme.allCases.filter({ !now.contains($0) }).randomElement() else { return }
        appliedTx.insert("keeper.n\(night)")
        keeperTurn = [out, next]
        keeperPick = now.map { $0 == out ? next : $0 }
        log.append("루미에의 시너지가 \(out.name)에서 \(josa(next.name, "으로", "로")) 바뀌었다")
    }
    /// Beside the heading of her synergies: what a tap did, or what it would do.
    var keeperNote: String {
        if step != .maintenance { return "다음 밤부터 교체" }
        if !canTurnKeeper { return keeperTurn.count == 2 ? "\(keeperTurn[0].name) → \(keeperTurn[1].name)" : "다음 밤에 또 가능" }
        if let h = keeperHeld { return "\(josa(h.name, "은", "는")) 안 바뀜" }
        return "안 바꾸면 그대로"
    }
    /// For the tests and the test menu.
    func setKeeper(_ two: [InnTheme]) { keeperPick = two; keeperTurn = [] }

    // MARK: row order
    /// docs/game/19: the innkeeper's role follows her place. Front row = key (tank), back row = lantern (dealer).
    static func keeperAtk(row: Int) -> CGFloat { row == 0 ? 0.7 : 2.2 }
    static func keeperHp(row: Int) -> CGFloat { row == 0 ? 1.3 : 1.15 }

    func tapSlot(_ i: Int) {
        guard i < party.count else { return }
        guard let first = picking else { picking = i; return }
        if first != i { party.swapAt(first, i) }
        picking = nil
    }

    // MARK: encounters
    /// docs/game/07_BALANCE.md. Foes: HP +11% and ATK +3% per night, times `nightK`: a clear step up on nights 6 and 11, gentle inside a zone. Boss nights +5% HP more,
    /// and the boss unit has its own multipliers (`bossBoost`). Player rewards are additive (see `pick`/`buy`), so a pure-attack
    /// build tops out near x3.2 instead of x8. Numbers come from tools/balance/journey.js, which has the same tables; confirm by playing.
    private static let nightK: [CGFloat] = [1, 1.33, 1.39, 1.41, 1.43, 1.41, 1.46, 1.48, 1.51, 1.52, 1.55, 1.6, 1.61, 1.63, 1.62, 1.57]
    /// [HP, attack] that make the rooms of one zone about as hard, and the bosses that can stand on one night as well.
    private static let roomScale: [DoorKind: (hp: CGFloat, atk: CGFloat)] = [
        .graveyard: (0.92, 0.88), .antNest: (1.15, 1.1), .wolfDen: (1.06, 1.05), .theater: (0.97, 0.97), .mountain: (0.9, 0.92),
        .clocktower: (1.1, 1.08), .library: (1.12, 1.12), .frost: (1.02, 1.02), .abyss: (0.9, 0.88)]
    private static let guardScale: [DoorKind: (hp: CGFloat, atk: CGFloat)] = [
        .graveyard: (0.8, 0.94), .antNest: (0.96, 1.19), .rooms: (0.96, 1.3), .mushroom: (1, 1.24), .plains: (0.95, 1.14), .theater: (0.97, 1.21), .wolfDen: (1.15, 1.36),
        .dock: (1, 1.16), .abyss: (0.92, 1.29), .library: (1.12, 1.2), .clocktower: (1.05, 1.57), .mountain: (0.92, 1.08), .frost: (1.08, 1.4)]
    private static func scale(_ n: Int) -> (hp: CGFloat, atk: CGFloat) {
        let k = nightK[min(max(1, n), nightK.count - 1)]
        let hp = 1 + 0.11 * CGFloat(n - 1) + (isBossNight(n) ? 0.05 : 0)
        return (hp * k, (1 + 0.03 * CGFloat(n - 1)) * k.squareRoot())
    }
    private static func bossBoost(_ n: Int) -> (hp: CGFloat, atk: CGFloat) {
        switch n { case 5: return (1.25, 1.3); case 10: return (1.4, 1.4); case 14: return (1.7, 1.35); case 15: return (1.9, 1.73); default: return (1, 1) }
    }
    static let hasteFloor: CGFloat = 0.5    // attack interval never goes below 50% of normal

    /// docs/game/05 §1: what 난이도 adds to a night.
    static func encounter(night: Int, door: JourneyDoor?, level: Int) -> Encounter {
        var e = encounter(night: night, door: door)
        if roomBossNights.contains(night) { e.gate = zone(of: night) }
        if level >= 1, night >= 3, !isBossNight(night) { e.strong = level >= 5 ? 2 : 1 }
        if night >= 2 {      // every foe tougher: a part of it until night 5, all of it from night 6
            let t = NightLevel.tough[min(max(0, level), NightLevel.tough.count - 1)], k = night < 6 ? 1 + (t - 1) * NightLevel.early : t
            e.foeHp *= k; e.foeAtk *= k.squareRoot()
        }
        if level >= 4, night >= NightLevel.extraFrom, let more = e.waves.first?.first { e.waves[0].append(more) }
        return e
    }
    static func encounter(night: Int, door: JourneyDoor?) -> Encounter {
        if night == 1 {
            return Encounter(title: "첫 번째 밤",
                             waves: [["slime", "slime", "slime"],
                                     ["slime", "slime_honey", "slime_mage"],
                                     ["slime_king"]],
                             foeHp: 0.96, foeAtk: 0.82, intro: "웅덩이들이 일제히 눈을 떴다", area: "first")
        }
        let kind = door?.bossOf ?? door?.kind ?? .graveyard
        var waves: [[String]]
        var hp: CGFloat = 1, atk: CGFloat = 1
        var intro = "문이 등 뒤에서 닫혔다"
        switch kind {
        case .graveyard:
            waves = [["skeleton", "skeleton", "ghost"], ["skeleton", "coffin_keeper", "zombie", "ghost"]]
            intro = "묘비가 하나씩 기울기 시작한다"
        case .antNest:
            waves = [["ant", "ant", "ant", "ant_winged"], ["ant", "ant_honey", "ant_soldier", "ant_winged"]]
            intro = "벽인 줄 알았던 것이 줄지어 움직인다"; hp = 0.9
        case .wolfDen:
            waves = [["wolf", "wolf_pup", "bat"], ["wolf", "boar", "wolf_pup", "bat"]]
            intro = "어둠 속에서 눈이 둘, 넷, 여섯"
        case .mushroom:
            waves = [["mushroom", "mushroom_toxic", "mushroom_vine"], ["mushroom", "mushroom_toxic", "mushroom_vine", "mushroom_shaman"]]
            intro = "포자가 눈처럼 내린다. 숨을 참아라"
        case .plains:
            waves = [["orc", "orc_warrior", "orc_shaman"], ["orc", "orc_warrior", "orc_drummer", "orc_shaman"]]
            intro = "북소리가 멎었다. 도착했다는 뜻이다"
        case .mountain:
            waves = [["dragon_red", "dragon_red", "dragon_blue"], ["dragon_red", "dragon_black", "dragon_blue", "egg_keeper"]]
            intro = "바위가 숨을 쉬었다"
        case .dock:
            waves = [["nol", "nol_soldier", "nol_archer"], ["nol", "nol_soldier", "rope_crab", "nol_archer"]]
            intro = "젖은 밧줄이 아래에서 당겨진다"
        case .clocktower:
            waves = [["gear", "gear_soldier", "gear_knight"], ["gear", "gear_soldier", "cuckoo", "gear_knight"]]
            intro = "멎었던 초침이 한 칸 움직였다"
        case .abyss:
            waves = [["shade", "tentacle", "eyeball"], ["shade", "name_eater", "tentacle", "eyeball"]]
            intro = "던진 돌이 되돌아왔다"
        case .frost:
            waves = [["snowball", "frost_fox", "icicle_hunter"], ["snowball", "ice_porter", "frost_fox", "icicle_hunter"]]
            intro = "눈보라가 멎자 발자국이 셋 늘어 있었다"
        case .theater:
            waves = [["puppet", "mask_dancer", "candle_tech"], ["puppet", "jack_box", "mask_dancer", "candle_tech"]]
            intro = "막이 올랐다. 객석이 아니라 무대 위였다"
        case .library:
            waves = [["bookworm", "biting_book", "ink_ghost"], ["bookworm", "paper_knight", "biting_book", "ink_ghost"]]
            intro = "책장에서 책 한 권이 스스로 걸어 나왔다"
        case .rooms:
            waves = [["walking_bag", "quilt_ghost", "lamp_servant"], ["walking_bag", "chair_guard", "quilt_ghost", "lamp_servant"]]
            intro = "빈방의 문이 차례로 열렸다"
        case .dawn:
            waves = [["key_soldier", "lock_guard", "door_plate", "dead_lantern"], ["wolf", "skeleton", "mushroom_vine", "shade"]]
            intro = "지나온 밤들이 문 앞을 막아선다"
        case .rest, .guardian, .mystery:
            waves = []
        }
        let own = hp, sc = scale(night)      // the boss does not share what the room's own monsters have less or more
        let rs = roomScale[kind] ?? (1, 1)
        hp *= sc.hp * rs.hp; atk *= sc.atk * rs.atk
        if isBossNight(night) { waves = Array(waves.prefix(1)) }               // docs/game/27: one ordinary wave, then the boss
        if isBossNight(night) { waves.append([AreaData.bossId(for: kind)]) }   // room boss (docs/game/10): last picked room; night 15 = dawn guardian
        let title = night == totalNights ? "마지막 밤 · " + (door?.name ?? "") : (door?.name ?? "")
        let eliteId = isBossNight(night) || night == totalNights ? nil : door?.elite
        let bb = bossBoost(night)
        let gs: (hp: CGFloat, atk: CGFloat) = isBossNight(night) ? guardScale[kind] ?? (1, 1) : (1, 1)
        return Encounter(title: title, waves: waves, foeHp: hp, foeAtk: atk, intro: intro,
                         area: AreaData.id(for: kind), boss: isBossNight(night) || night == totalNights, bossHp: bb.hp * gs.hp / rs.hp / own, bossAtk: bb.atk * gs.atk / rs.atk, elite: eliteId)
    }

    // MARK: flow
    func startFight() { step = .fight; PlayLog.mark("night", "\(night) first=\(firstRun)") }

    /// Called by the scene when the fight ends. `hp` holds each ally's remaining fraction.
    func fightEnded(win: Bool, hp: [String: CGFloat], hopes: Set<String> = [], wishes: Set<String> = [], progress: [String: CGFloat] = [:]) {
        if !win, let i = relics.firstIndex(of: "k_spring") {      // 되감는 태엽: the same night once more, as it was before the fight
            relics.remove(at: i); retries += 1
            log.append("\(night)번째 밤, 태엽이 거꾸로 돌았다. 밤이 처음부터 다시 시작됐다")
            return autosaveNow()
        }
        for i in party.indices { if let p = progress[party[i].id] { party[i].wish = p } }
        for i in party.indices { party[i].hpFrac = hp[party[i].id] ?? 0 }
        newWishes = []; newHopes = []
        revenge = win && bossTonight != nil && InnTalk.lostTo == bossTonight
        if let boss = bossTonight { if !win { InnTalk.lostTo = boss } else if revenge { InnTalk.lostTo = nil } }
        if win {
            for i in party.indices where hopes.contains(party[i].id) && !party[i].hoped {
                party[i].hope = true; newHopes.append(party[i].id)
                log.append("\(BattleScene.specs[party[i].id]?.name ?? party[i].id)의 작은 소원이 이루어졌다")
            }
            for i in party.indices where wishes.contains(party[i].id) { party[i].grown = true }      // also for a guest who left and came back
            for id in wishes where !fulfilled.contains(id) {                                          // gold and extra choice: once per guest
                fulfilled.insert(id); newWishes.append(id)
                log.append("\(BattleScene.specs[id]?.name ?? id)의 소원이 이루어졌다. 인연이 열렸다")
            }
        }
        if !win { dropSave(); step = .ended; cleared = false; endKind = .defeated; endNight = night; recordMeta(won: night - 1); log.append("\(night)번째 밤, 등불이 꺼졌다"); return }
        log.append("\(night)번째 밤을 넘겼다. 찻잔 수는 그대로다")
        lastGain = Self.goldGain(night: night, wishes: newWishes.count)
        if door?.elite != nil { lastGain = Int((Double(lastGain) * 1.5).rounded()) }   // red door: gold +50%
        let map = ruleCards.contains("cu_map") ? 1.5 : 1                                // 접은 지도
        lastGain += Int((Double(roomGifts.reduce(0) { $0 + $1.goldGain } + (door?.tip ?? 0)) * map).rounded())
        if relics.contains("k_key") { lastGain = Int((Double(lastGain) * 1.4).rounded()) }
        if relics.contains("k_cane"), door?.elite != nil { lastGain += 20 }                // 손때 묻은 지팡이
        if ruleCards.contains("cu_receipt"), hp.values.allSatisfy({ $0 > 0 }) { lastGain += 12 }      // 깨끗한 영수증
        if relics.contains("k_coin") { lastGain += 50 * newWishes.count }
        if level >= 3, night == 1 || Self.isBossNight(night) { lastGain += NightLevel.bossGold }
        gold += lastGain
        if isLastNight {
            dropSave(); step = .ended; cleared = true; endKind = .cleared; endNight = night; recordMeta(won: night)
            if !sandbox { UserDefaults.standard.set(Self.clearCount + 1, forKey: Self.clearsKey) }
            return
        }
        rewards = []; rerolled = false
        rewardOptions = makeRewardOptions()
        step = .reward
    }

    private func recordMeta(won: Int) {
        var m = MetaProgress.load()
        lanternGain = m.record(nightsWon: won, wishes: fulfilled.count, cleared: cleared, joined: Array(joinedIds), level: level); lanternNote = m.lastNote
        if !sandbox { m.save() }
    }

    /// docs/game/11: win 8 + night x 2, wish +10 each, zone boss +40 (night 15 ends the journey before this is shown).
    static func goldGain(night: Int, wishes: Int) -> Int { 8 + night * 2 + wishes * 10 + (isBossNight(night) ? 40 : 0) }
    /// docs/game/11: boss night -> certain, otherwise 30%, certain after 2 maintenances without a shop.
    static func shopChance(afterNight n: Int, streak: Int) -> Double { n == 1 ? 0 : (isBossNight(n) || streak >= 2 ? 1 : 0.3) }   // night 1: the first guest always comes

    // MARK: night-end reward (3-pick). Night 1: three common cards. Later: one stat boost + a mix of cards, items, cursed cards.
    var rewardCount: Int {
        let extra = (door?.extraChoice == true || roomGifts.contains(.choice) ? 1 : 0) + roomGifts.reduce(0) { $0 + $1.sure.count } + newWishes.count + (ids.contains("ferryman") ? 1 : 0) + (relics.contains("k_hourglass") ? 1 : 0)
        let base = min(5, 3 + extra + (level >= 2 ? 1 : 0))
        // x_gamble (외상 장부): the night after taking it offers one fewer choice (min 2)
        return appliedTx.contains("gamble.n\(night - 1)") ? max(2, base - 1) : base
    }
    /// Cards that may be offered right now (docs/game/17 section 4): guest/synergy condition met, rule cards not owned twice, at most two epics.
    private var offerableCards: [ShopCard] {
        let names = Set(Self.synergies(for: ids, cards: ruleCards).map { $0.name })
        return ShopData.allCards.filter { ShopData.offerable($0, guests: ids, synergyNames: names, owned: ruleCards + relics) && !($0.rule == "x_tight" && party.count > 3) && !($0.rule == "e_chair" && party.count >= partyCap) && !($0.rule == "x_lone" && crowded) }
    }
    /// Four or five of one synergy: 외톨이 would put it out.
    private var crowded: Bool { SkillBook.themeCounts(ids, cards: ruleCards).values.contains { $0 >= 4 } }
    private var offerableRelics: [ShopRelic] { ShopData.allRelics.filter { ShopData.offerable($0, owned: relics) } }
    /// docs/game/04 §3. One plain stat card is always there; the other places are a card by grade (65%), a relic (25%) or a cursed card (10%, night 3 on).
    /// Nights 4, 8 and 11 promise at least one 희귀 or better.
    func makeRewardOptions(cardsOnly: Bool = false) -> [String] {
        if door?.kind == .rest {                                    // 보온병
            return Array(offerableCards.filter { $0.grade == .uncommon && !$0.cursed }.shuffled().prefix(3).map { $0.id })
        }
        let count = rewardCount
        let pool = offerableCards.filter { !$0.cursed }, cursed = offerableCards.filter { $0.cursed }
        if door?.elite != nil, !Self.isBossNight(night) {          // elite win: three small items to pick from
            var three: [String] = []
            while three.count < 3, let id = drawRelic(but: three) { three.append(id) }
            if three.count == 3 { return three }
        }
        var opts = [["c_blade", "c_coat", "c_gear"].randomElement()!]
        if Self.isBossNight(night) {
            let top: CardGrade = Int.random(in: 0..<100) < 30 ? .epic : .rare
            if let id = Self.weighted(pool.filter { $0.grade == top }) ?? Self.weighted(pool.filter { $0.grade == .rare }) { opts.append(id) }
        }
        for kind in roomGifts.flatMap({ $0.sure }) {
            let left = pool.filter { !opts.contains($0.id) }, rare = left.filter { $0.grade >= .rare }
            let id: String?
            switch kind {
            case .relic: id = drawRelic(but: opts)
            case .fit: id = Self.weighted(left.filter { $0.fits }) ?? Self.weighted(rare)
            case .rare: id = Self.weighted(rare.filter { $0.grade == .rare }) ?? Self.weighted(rare)
            case .curse: id = cursed.randomElement()?.id
            }
            if let id, !opts.contains(id) { opts.append(id) }
        }
        var tries = 0
        while opts.count < count && tries < 80 {
            tries += 1
            let roll = night == 1 ? 0 : Int.random(in: 0..<100)
            var id: String?
            if roll < 65 { id = draw(pool) }
            else if roll < 90 { id = cardsOnly ? draw(pool) : drawRelic(but: opts) }
            else { id = night >= 3 ? cursed.randomElement()?.id : nil }
            if let id, !opts.contains(id) { opts.append(id) }
        }
        return opts.shuffled()
    }
    /// One card: first the grade, then the card. An empty grade falls to the one below.
    private func draw(_ pool: [ShopCard]) -> String? {
        var r = Int.random(in: 0..<100), grade = CardGrade.common
        for (g, share) in zip(CardGrade.allCases, ShopData.odds(night: night)) { grade = g; r -= share; if r < 0 { break } }
        while true {
            if let id = Self.weighted(pool.filter { $0.grade == grade }) { return id }
            guard let lower = CardGrade(rawValue: grade.rawValue - 1) else { return nil }
            grade = lower
        }
    }
    /// One relic: first the grade, then the relic. An empty grade falls to the one below, then to whatever is left.
    private func drawRelic(but taken: [String] = []) -> String? {
        let pool = offerableRelics.filter { !taken.contains($0.id) && (night >= 5 || $0.grade < .epic) }
        var r = Int.random(in: 0..<100), grade = CardGrade.common
        for (g, share) in zip(CardGrade.allCases, ShopData.relicOdds(night: night)) { grade = g; r -= share; if r < 0 { break } }
        while true {
            if let id = pool.filter({ $0.grade == grade }).randomElement()?.id { return id }
            guard let lower = CardGrade(rawValue: grade.rawValue - 1) else { return pool.randomElement()?.id }
            grade = lower
        }
    }
    /// Cards that fit the party (guest, synergy and pair cards) come up twice as often as the rest of their grade.
    private static func weighted(_ list: [ShopCard]) -> String? {
        let weights = list.map { $0.fits ? 2.0 : 1.0 }
        guard !list.isEmpty else { return nil }
        var r = Double.random(in: 0..<weights.reduce(0, +))
        for (c, w) in zip(list, weights) { r -= w; if r < 0 { return c.id } }
        return list.last?.id
    }
    /// Label, name, effect text of a reward option (card / relic / stat boost).
    static func rewardInfo(_ id: String) -> (tag: String, name: String, text: String) {
        if id.hasPrefix("s_"), let k = RewardKind(rawValue: String(id.dropFirst(2))) { return (k == .heal ? "회복" : "강화", k.title, k.effect) }
        if let c = ShopData.card(id) { return (c.cursed ? "저주" : c.grade.name + (c.needsGuest != nil ? " · 손님 전용" : (c.needsSynergy != nil ? " · 시너지" : c.pair != nil ? " · 짝" : "")), c.name, c.text) }
        if let r = ShopData.relic(id) { return ("소품 · " + r.grade.name, r.name, r.text) }
        return ("", id, "")
    }
    /// DEBUG feel check: "공격 100% → 120%" after a card/relic/stat pick. Shown by BattleScreen, never in release builds.
    @Published var statDelta = ""
    private func noteDelta(_ before: Buffs) {
        #if DEBUG
        let a = effectiveBuffs
        func pct(_ v: CGFloat) -> Int { Int((v * 100).rounded()) }
        var parts: [String] = []
        if pct(a.attack) != pct(before.attack) { parts.append("공격 \(pct(before.attack))% → \(pct(a.attack))%") }
        if pct(a.hp) != pct(before.hp) { parts.append("체력 \(pct(before.hp))% → \(pct(a.hp))%") }
        if pct(a.haste) != pct(before.haste) { parts.append("간격 \(pct(before.haste))% → \(pct(a.haste))%") }
        let note = parts.isEmpty ? "수치 변화 없음 (규칙 효과)" : parts.joined(separator: "   ")
        statDelta = note
        DispatchQueue.main.asyncAfter(deadline: .now() + 3) { [weak self] in if self?.statDelta == note { self?.statDelta = "" } }
        #endif
    }
    func pickReward(_ id: String) {
        guard rewardOptions.contains(id), appliedTx.insert(pickKey).inserted else { return }
        let before = effectiveBuffs; defer { noteDelta(before) }
        if id.hasPrefix("s_"), let k = RewardKind(rawValue: String(id.dropFirst(2))) {
            switch k {
            case .attack: buffs.attack += 0.12          // additive on the base (1 + sum), so stacking one stat does not snowball
            case .hp: buffs.hp += 0.12
            case .haste: buffs.haste = max(Self.hasteFloor, buffs.haste - 0.08)
            case .heal: healAll(0.4)
            }
            log.append("보상: " + k.effect)
        } else if let c = ShopData.card(id) { applyCard(c); log.append("보상 카드: \(c.name)") }
        else if let r = ShopData.relic(id) { relics.append(id); log.append("보상 소품: \(r.name)") }
        nextPick()
    }
    var skipGold: Int { relics.contains("k_purse") ? ShopData.skipGoldPurse : ShopData.skipGold }
    func skipReward() {
        guard appliedTx.insert(pickKey).inserted else { return }
        gold += skipGold; if relics.contains("k_purse") { healAll(0.15) }
        log.append("보상을 넘기고 \(skipGold)골드를 챙겼다")
        nextPick()
    }
    /// 난이도 4: two more cards after nights 5 and 10. What has been taken is counted from the saved ids, so a restart does not give one twice.
    var picks: Int { (level >= 4 && (night == 5 || night == 10) ? 2 : 1) + (appliedTx.contains("keys.n\(night)") ? 1 : 0) }
    /// 두 개의 열쇠: once in every zone the player may open one more reward.
    var canUseKeys: Bool { relics.contains("k_twokeys") && door?.kind != .rest && !appliedTx.contains("keys.z\(zone)") }
    func useKeys() {
        guard canUseKeys else { return }
        appliedTx.insert("keys.z\(zone)"); appliedTx.insert("keys.n\(night)")
        log.append("두 개의 열쇠로 보상을 하나 더 열었다"); objectWillChange.send(); autosaveNow()
    }
    var picksDone: Int { appliedTx.filter { $0.hasPrefix("n\(night).reward") }.count }
    private var pickKey: String { picksDone == 0 ? "n\(night).reward" : "n\(night).reward#\(picksDone)" }
    private func nextPick() {
        guard picksDone < picks else {
            rewardOptions = []
            return door?.kind == .rest ? openDoors() : enterMaintenance()
        }
        rerolled = false
        rewardOptions = makeRewardOptions(cardsOnly: true)
        autosaveNow()
    }
    /// One reroll per reward screen. Costs 20 gold, +10 for every paid reroll earlier in the journey. The dice item makes it free.
    var rerollFree: Bool { relics.contains("k_dice") || roomGifts.contains(.choice) }
    var rerollCost: Int { rerollFree ? 0 : ShopData.rerollBase + ShopData.rerollStep * rerollsUsed }
    var canReroll: Bool { !rerolled && gold >= rerollCost }
    func rerollReward() {
        guard canReroll else { return }
        gold -= rerollCost
        if !rerollFree { rerollsUsed += 1 }
        rerolled = true
        rewardOptions = makeRewardOptions(cardsOnly: picksDone > 0)
        autosaveNow()
    }
    private func applyCard(_ c: ShopCard) {
        if let r = c.rule, !ruleCards.contains(r) { ruleCards.append(r) }
        if c.rule == nil, c.attack != 1 || c.hp != 1 || c.haste != 1 { statCards.append(c.id) }
        if c.rule == "x_gamble" { gold += 120; appliedTx.insert("gamble.n\(night)") }
        let cost: CGFloat = c.cursed && relics.contains("k_clean") ? 0.5 : 1          // 헌 거울: half of every loss
        let soft = { (d: CGFloat, bad: Bool) -> CGFloat in bad ? d * cost : d }
        buffs.attack = max(0.5, buffs.attack + soft(c.attack - 1, c.attack < 1)); buffs.hp = max(0.5, buffs.hp + soft(c.hp - 1, c.hp < 1))
        buffs.haste = max(Self.hasteFloor, buffs.haste + soft(c.haste - 1, c.haste > 1))
        if c.heal != 0 { healAll(soft(c.heal, c.heal < 0)) }
    }

    /// What the scene fights with: card/stat buffs + passive items. Synergy items scale with S (active synergies) and Q (guests inside one).
    var effectiveBuffs: Buffs {
        var b = buffs
        // docs/game/18: relics no longer add raw stats; their rules live in BattleScene. Cards that depend on the party or the purse are counted here.
        if ruleCards.contains("e_table") { let n = CGFloat(Self.synergies(for: ids, cards: ruleCards).count); b.attack += 0.08 * n; b.hp += 0.08 * n }
        if ruleCards.contains("e_chair") { let n = CGFloat(max(0, partyCap - party.count)); b.attack += 0.2 * n; b.hp += 0.2 * n }      // 빈 의자
        if ruleCards.contains("cr_coin") { b.attack += min(0.25, CGFloat(gold / 5) * 0.01) }
        b.attack += InnTheme.ember.giftSize * (giftPower[.ember] ?? 0)
        b.haste = max(Self.hasteFloor, b.haste)
        return b
    }

    func enterMaintenance() {   // internal so Tests/JourneyCheck.swift can drive it
        var heal = (level >= 5 ? 0.45 : level >= 2 ? 0.5 : 0.6) + (door?.healBonus ?? 0) + roomGifts.reduce(0) { $0 + $1.healGain } * (ruleCards.contains("cu_map") ? 1.5 : 1) + (ids.contains("bathkeeper") ? 0.1 : 0)   // was 0.4: HP carried over nights and the last night became unwinnable
        if ruleCards.contains("cc_grit") { heal -= 0.10 }
        if owns("cc_aftercare") { heal *= 0.9 }
        let worst = party.indices.min { party[$0].hpFrac < party[$1].hpFrac }
        for i in party.indices {
            var h = heal
            if relics.contains("k_stove") { h = 1 }                   // 영원한 난로
            if relics.contains("k_cushion"), i == worst { h = 1 }     // 낡은 방석
            party[i].hpFrac = min(1, party[i].hpFrac + h)
        }
        // 여관주인은 필수 고정 멤버: 손님 후보에는 나오지 않는다.
        var candidates = Self.guestPool.filter { !ids.contains($0) && !refused.contains($0) }
        candidates.shuffle()
        visitors = Array(candidates.prefix(night == 1 || ids.contains("guide") ? 3 : 2))      // docs/game/04 §4: one more after the first night
        picking = nil; joining = nil
        shopOpen = Double.random(in: 0..<1) < Self.shopChance(afterNight: night, streak: noShopStreak) || roomGifts.contains(.shop) || relics.contains("k_card")
            || (firstRun && night == 2)
        if firstRun, shopOpen, !appliedTx.contains("guided.seed") { appliedTx.insert("guided.seed"); gold += Self.guidedSeedGold; log.append("루미에가 첫 장사 밑천 \(Self.guidedSeedGold)골드를 건넸다") }
        noShopStreak = shopOpen ? 0 : noShopStreak + 1
        if shopOpen { stock = makeStock(); shelfOrder = stock }          // guests come on shop days too (docs/game/04 §4)
        step = .maintenance
    }
    private var refused: Set<String> = []
    private var visited: [DoorKind] = []     // areas already met in this journey (no repeats while others remain)

    /// Free place: joins at once. Full party: waits for `replace` (any guest may be replaced; the innkeeper never).
    func accept(_ id: String) {
        guard visitors.contains(id) else { return }
        if party.count < partyCap {
            party.append(PartyMember(id: id, hpFrac: 1, since: night + 1)); joinedIds.insert(id)
            CodexRecord.meet(id)
            visitors.removeAll { $0 == id }
            log.append("\(josa(BattleScene.specs[id]?.name ?? id, "이", "가")) 파티에 합류했다")
        } else { joining = id; picking = nil }
    }

    /// The guest at `i` leaves for `joining`. After an open bond it is a 배웅: a gift stays and the newcomer's 작은 소원 is already met.
    /// Otherwise the newcomer takes over half of the 작은 소원 progress.
    func replace(at i: Int) {
        guard let id = joining, i < party.count, party[i].id != "innkeeper" else { return }   // the innkeeper is mandatory and can never leave
        let old = party[i], gone = BattleScene.specs[old.id]?.name ?? old.id, name = BattleScene.specs[id]?.name ?? id
        refused.insert(old.id)      // a guest who left never returns this run
        party[i] = Self.newcomer(id, after: old, since: night + 1); joinedIds.insert(id)
        CodexRecord.meet(id)
        visitors.removeAll { $0 == id }
        joining = nil
        if old.grown, let t = SkillBook.theme(old.id, front: true) {
            gifts.append(t.rawValue)
            if !sandbox { CodexRecord.farewell(old.id) }
            farewellLine = InnTalk.pick(old.id, "farewell")
            log.append("\(josa(gone, "을", "를")) 배웅했다. 남긴 선물: \(t.giftName). \(josa(name, "이", "가")) 그 이야기를 듣고 합류했다")
        } else { log.append("\(josa(name, "이", "가")) \(gone) 대신 합류했다") }
    }

    static func newcomer(_ id: String, after old: PartyMember, since: Int) -> PartyMember {
        var m = PartyMember(id: id, hpFrac: 1, since: since); m.seat = old.seat
        if old.grown { m.hope = true; return m }
        let share = old.hoped ? 1 : min(1, (old.wish ?? 0) / max(1, old.hopeGoal))
        m.wish = (m.hopeGoal * share * 0.5).rounded(.down)
        return m
    }

    /// How many times each gift counts: one per guest sent off, half more with 낡은 방명록.
    var giftPower: [InnTheme: CGFloat] {
        var out: [InnTheme: CGFloat] = [:]
        for g in gifts { if let t = InnTheme(rawValue: g) { out[t, default: 0] += relics.contains("k_guestbook") ? 1.5 : 1 } }
        return out
    }

    func cancelJoin() { joining = nil }

    /// 안내인: the first wave of a door is revealed (names of the foes).
    func foePreview(_ d: JourneyDoor) -> String? {
        guard ids.contains("guide") else { return nil }
        let enc = Self.encounter(night: night + 1, door: d)
        let names = (enc.waves.first ?? []).compactMap { BattleScene.specs[$0]?.name }
        return names.isEmpty ? nil : "나오는 적: " + Array(Set(names)).sorted().joined(separator: ", ")
    }

    func openDoors() {
        doors = drawDoors(night: night + 1, extra: party.contains { $0.id == "guide" && $0.grown } ? 1 : 0)      // 안내인 인연
        step = .doors
    }

    /// One in four 수상한 문 leads into a monster room of this zone, with a reward of its own.
    static let trapChance = 0.25
    private func behindMystery(_ d: JourneyDoor) -> JourneyDoor {
        let zone = Self.zone(of: night)
        guard d.kind == .mystery, Double.random(in: 0..<1) < Self.trapChance,
              let room = Self.doorTable.values.filter({ $0.isFight && $0.open && $0.kind != .dawn && $0.zones.contains(zone) }).randomElement(), let gift = RoomGift.allCases.randomElement() else { return d }
        return Self.dealt(room, gift)
    }

    func choose(_ picked: JourneyDoor) {
        night += 1
        let d = behindMystery(picked)
        door = d
        if d.isFight, d.kind != .rest { visited.append(d.bossOf ?? d.kind) }
        picking = nil
        if d.kind == .mystery {
            eventId = EventData.events.randomElement()?.id; eventResult = nil
            log.append("\(night - 1)번째 밤은 손잡이가 따뜻한 문 너머에서 보냈다")
            step = .event
        } else if d.isFight { step = .fight }
        else {
            // resting room: no fight, big heal, then straight to the next doors
            for i in party.indices { party[i].hpFrac = min(1, party[i].hpFrac + 0.7) }
            log.append("\(night - 1)번째 밤은 촛불 켜진 방에서 쉬었다. 아무도 코를 골지 않았다고 우겼다")
            guard relics.contains("k_flask") else { return openDoors() }
            newWishes = []; newHopes = []; rerolled = false          // 보온병: a card over a warm cup
            rewardOptions = makeRewardOptions()
            if rewardOptions.isEmpty { openDoors() } else { step = .reward }
        }
    }

    // MARK: doors (areas). The name and hint only hint at the monster; they never name it.
    // To open a new area: add its monsters to BattleScene.variant, its waves to `encounter`, then set `open: true`.
    /// Extra gold of the deepest rooms.
    static func tip(_ kind: DoorKind) -> Int { switch kind { case .clocktower: return 20; case .mountain: return 25; case .abyss: return 30; default: return 0 } }
    static func dealt(_ d: JourneyDoor, _ gift: RoomGift) -> JourneyDoor {
        var d = d; let t = tip(d.kind)
        d.gift = gift; d.tip = t; d.reward = gift.text(tip: t)
        return d
    }
    /// A red door has its own reward, a guardian door gives what every guardian gives.
    private var roomGifts: [RoomGift] { [door?.gift, door?.gift2].compactMap { $0 } }

    static let doorTable: [DoorKind: JourneyDoor] = [
        .graveyard: JourneyDoor(kind: .graveyard, name: "묘지", hint: "비뚤어진 묘비와 마른 바람. 어딘가에서 뼈 부딪히는 소리가 난다.",
                                reward: "", isFight: true, healBonus: 0, extraChoice: false, zones: 1...1),
        .antNest: JourneyDoor(kind: .antNest, name: "개미굴", hint: "흙 냄새가 짙다. 땅 아래에서 작은 발소리가 끝없이 들린다.",
                              reward: "", isFight: true, healBonus: 0, extraChoice: false, zones: 1...1),
        .wolfDen: JourneyDoor(kind: .wolfDen, name: "늑대의 방", hint: "짐승 냄새와 낮은 울음소리. 바닥에 깊은 발톱 자국.",
                              reward: "", isFight: true, healBonus: 0, extraChoice: false, zones: 2...2),
        .mushroom: JourneyDoor(kind: .mushroom, name: "버섯 숲", hint: "달콤하고 눅눅한 냄새. 발밑에서 포자가 폴폴 피어오른다.",
                               reward: "", isFight: true, healBonus: 0, extraChoice: false, zones: 1...1),
        .plains: JourneyDoor(kind: .plains, name: "거친 평야", hint: "노을빛 흙먼지. 멀리서 북소리와 거친 발소리가 다가온다.",
                             reward: "", isFight: true, healBonus: 0, extraChoice: false, zones: 2...2),
        .mountain: JourneyDoor(kind: .mountain, name: "거친 산", hint: "붉은 바위벽에서 열기가 오른다. 하늘에서 큰 날갯짓 소리가 난다.",
                               reward: "", isFight: true, healBonus: 0, extraChoice: false, zones: 3...3),
        .dock: JourneyDoor(kind: .dock, name: "물 빠진 선착장", hint: "젖은 밧줄 소리. 말라붙은 바닥에 물 자국이 길게 이어진다.",
                           reward: "", isFight: true, healBonus: 0, extraChoice: false, zones: 3...3),
        .clocktower: JourneyDoor(kind: .clocktower, name: "시계탑", hint: "멎은 초침 소리가 어딘가에서 한 번 울린다.",
                                 reward: "", isFight: true, healBonus: 0, extraChoice: false, zones: 3...3),
        .abyss: JourneyDoor(kind: .abyss, name: "심연 입구", hint: "발아래에서 차가운 바람이 분다. 바닥이 보이지 않는다.",
                            reward: "", isFight: true, healBonus: 0, extraChoice: false, zones: 3...3),
        .frost: JourneyDoor(kind: .frost, name: "얼어붙은 고개", hint: "문고리에 서리가 앉았다. 눈 밟는 소리가 문 앞에서 멈춘다.",
                            reward: "", isFight: true, healBonus: 0, extraChoice: false, zones: 3...3),
        .theater: JourneyDoor(kind: .theater, name: "붉은 인형극장", hint: "막 뒤에서 박수 소리. 객석은 비어 있는데 인형이 고개를 든다.",
                              reward: "", isFight: true, healBonus: 0, extraChoice: false, zones: 2...2),
        .library: JourneyDoor(kind: .library, name: "잊힌 서고", hint: "마른 종이 냄새. 아무도 없는데 책장이 한 장 넘어간다.",
                              reward: "", isFight: true, healBonus: 0, extraChoice: false, zones: 3...3),
        .rooms: JourneyDoor(kind: .rooms, name: "빈 객실 복도", hint: "아무도 묵지 않는 방. 문 밑으로 누군가 지나간다.",
                            reward: "", isFight: true, healBonus: 0, extraChoice: false, zones: 1...1),
        .dawn: JourneyDoor(kind: .dawn, name: "새벽 문", hint: BossMove.doorHint("dawn_guardian") + ". 이 문 너머가 마지막이다.",
                           reward: "여관에 새벽이 온다", isFight: true, healBonus: 0, extraChoice: false, zones: 3...3),
        .mystery: JourneyDoor(kind: .mystery, name: "수상한 문", hint: "손잡이가 따뜻하다. 안에서 누군가 웃는 소리가 난다.",
                              reward: "도박·거래·휴식·싸움 중 하나", isFight: false, healBonus: 0, extraChoice: false, zones: 1...3),
        .rest: JourneyDoor(kind: .rest, name: "촛불 켜진 방", hint: "싸움 없이 쉴 수 있는 방. 이번 밤은 지나간다.",
                           reward: "체력 +70% 회복, 보상 없음", isFight: false, healBonus: 0, extraChoice: false, zones: 1...3),
    ]

    /// Nights 5, 10 and 14: one guardian door for the area just fought. Night 15: the dawn door. Other nights: up to 3 doors of the next night's zone
    /// (no rest room on the first night of a zone; areas already met are skipped while enough others remain).
    static let eliteNights: Set<Int> = [2, 4, 7, 9, 12]
    static let eliteAbilities: [(id: String, name: String)] = [("barrier", "방벽"), ("charge", "돌진"), ("summon", "소환"), ("rage", "격노")]

    func drawDoors(night next: Int, extra: Int = 0) -> [JourneyDoor] {
        if next == Self.totalNights { return [Self.doorTable[.dawn]!] }
        if Self.roomBossNights.contains(next) {
            let area = visited.last ?? .graveyard
            let name = Self.doorTable[area]?.name ?? ""
            return [JourneyDoor(kind: .guardian, name: "\(name)의 문지기", hint: BossMove.doorHint(AreaData.bossId(for: area)) + ". 이 구역의 주인이 기다린다.",
                                reward: "희귀 카드 확정\n골드 +40", isFight: true, healBonus: 0.1, extraChoice: true, zones: 1...3, bossOf: area)]
        }
        let zone = Self.zone(of: next)
        let pos = (next - 1) % Self.zoneNights          // 0 = first night of the zone
        // docs/game/23 §1: the guided journey's first doors are two plain fighting rooms. No red door, no 수상한 문, no rest room.
        if firstRun && next == 2 {
            let plain = DoorKind.allCases.compactMap { Self.doorTable[$0] }.filter { $0.open && $0.isFight && $0.kind != .dawn && $0.zones.contains(zone) }
            var gifts = RoomGift.allCases.filter { $0 != .curse }.shuffled()
            return plain.shuffled().prefix(2).map { Self.dealt($0, gifts.removeLast()) }
        }
        var pool = DoorKind.allCases.compactMap { Self.doorTable[$0] }
            .filter { $0.open && $0.kind != .guardian && $0.kind != .dawn && $0.kind != .mystery && $0.zones.contains(zone) && ($0.kind != .rest || pos >= 1) }
        let fresh = pool.filter { !visited.contains($0.kind) }
        if fresh.filter({ $0.kind != .rest }).count >= 2 { pool = fresh }
        var drawn = Array(pool.shuffled().prefix(3 + extra))
        // 붉은 문 (docs/game/09 #1): elite nights only, at most one of the doors, shown in advance. Takes priority over the mystery door.
        var hasElite = false
        if Self.eliteNights.contains(next), relics.contains("k_door") || Double.random(in: 0..<1) < 0.7,
           let i = drawn.indices.filter({ drawn[$0].kind != .rest }).randomElement() {
            let ability = Self.eliteAbilities.randomElement()!
            drawn[i].elite = ability.id
            drawn[i].name = "붉은 문 · " + drawn[i].name
            drawn[i].reward = "정예 · \(ability.name) · 소품 3택1 · 골드 +50%"
            hasElite = true
        }
        // 수상한 문: 35% of ordinary nights, takes the last slot so the number of doors stays the same
        if !hasElite, relics.contains("k_door") || Double.random(in: 0..<1) < 0.35, let m = Self.doorTable[.mystery] {
            if drawn.count >= 3 { drawn[drawn.count - 1] = m } else { drawn.append(m) }
        }
        // every other room gets a reward of its own
        var gifts = RoomGift.allCases.shuffled()
        for i in drawn.indices where drawn[i].isFight && drawn[i].elite == nil {
            drawn[i] = Self.dealt(drawn[i], gifts.removeLast())
            if relics.contains("k_window"), let more = RoomGift.allCases.filter({ $0 != drawn[i].gift }).randomElement() {      // 별이 보이는 창
                drawn[i].gift2 = more; drawn[i].reward += "\n" + more.text(tip: 0)
            }
        }
        return drawn
    }

    // MARK: save / resume (docs/13(옛 문서, git cc11251)). Saved at every stop except the title card of night 1; a fight in progress restarts from its beginning.
    private struct Save: Codable {
        var step: Step, night: Int, party: [PartyMember], buffs: Buffs, door: JourneyDoor?, doors: [JourneyDoor], rewards: [RewardKind]
        var visitors: [String], refused: [String], visited: [DoorKind], fulfilled: [String], newWishes: [String], log: [String]
        var rewardOpts: [String]?, rerolled: Bool?, rerolls: Int?, gold: Int?, noShopStreak: Int?, shopOpen: Bool?, relics: [String]?, ruleCards: [String]?, stock: [String]?, shelfOrder: [String]?, level: Int?, joined: [String]?, eventId: String?, eventResult: String?, schemaVersion: Int?, appliedTx: [String]?, newHopes: [String]?, gifts: [String]?, keeperPick: [String]?, keeperTurn: [String]?, firstRun: Bool?, statCards: [String]?   // optional: older saves still load
    }
    static let schemaVersion = 4          // 1 = no version field (older saves). 3 = two-step wishes. 4 = 15 nights. Unknown newer versions are not loaded.
    private static let saveKey = "journeySave.v1"
    static var hasSave: Bool { UserDefaults.standard.data(forKey: saveKey) != nil }
    static func clearSave() { UserDefaults.standard.removeObject(forKey: saveKey) }
    private func dropSave() { if !sandbox { Self.clearSave() } }
    private var restoring = false

    private func autosave() {
        guard !sandbox, !restoring, step != .prepare, step != .ended else { return }
        let s = Save(step: step, night: night, party: party, buffs: buffs, door: door, doors: doors, rewards: [], visitors: visitors,
                     refused: Array(refused), visited: visited, fulfilled: Array(fulfilled), newWishes: newWishes, log: log,
                     rewardOpts: rewardOptions, rerolled: rerolled, rerolls: rerollsUsed, gold: gold, noShopStreak: noShopStreak, shopOpen: shopOpen, relics: relics, ruleCards: ruleCards, stock: stock, shelfOrder: shelfOrder, level: level, joined: Array(joinedIds), eventId: eventId, eventResult: eventResult, schemaVersion: Self.schemaVersion, appliedTx: Array(appliedTx), newHopes: newHopes, gifts: gifts, keeperPick: keeperPick?.map { $0.rawValue }, keeperTurn: keeperTurn.map { $0.rawValue }, firstRun: firstRun, statCards: statCards)
        if let data = try? JSONEncoder().encode(s) { UserDefaults.standard.set(data, forKey: Self.saveKey) }
    }

    /// Returns false when there is no readable save (the journey then stays as it is).
    @discardableResult
    func resume() -> Bool {
        guard let data = UserDefaults.standard.data(forKey: Self.saveKey), let s = try? JSONDecoder().decode(Save.self, from: data),
              (s.schemaVersion ?? 1) <= Self.schemaVersion, !s.party.isEmpty, s.party.allSatisfy({ BattleScene.specs[$0.id] != nil }) else { Self.clearSave(); return false }
        restoring = true
        night = s.night; party = Self.migrated(s.party, from: s.schemaVersion ?? 1); buffs = s.buffs; door = s.door; doors = s.doors; rewards = s.rewards
        visitors = s.visitors; refused = Set(s.refused); visited = s.visited; fulfilled = Set(s.fulfilled); newWishes = s.newWishes; newHopes = s.newHopes ?? []; log = s.log
        rewardOptions = s.rewardOpts ?? []; rerollsUsed = s.rerolls ?? 0; rerolled = s.rerolled ?? false; gold = s.gold ?? 0; noShopStreak = s.noShopStreak ?? 0; shopOpen = s.shopOpen ?? false; relics = Self.current(s.relics ?? []); gifts = s.gifts ?? []; ruleCards = s.ruleCards ?? []; stock = s.stock ?? []; shelfOrder = s.shelfOrder ?? (s.stock ?? []); level = s.level ?? 0; joinedIds = Set(s.joined ?? []); eventId = s.eventId; eventResult = s.eventResult; appliedTx = Set(s.appliedTx ?? []); firstRun = s.firstRun ?? false; statCards = s.statCards ?? []
        rewardOptions = Self.offers(rewardOptions, owned: relics); stock = Self.offers(stock, owned: relics); shelfOrder = Self.offers(shelfOrder, owned: [])
        let pick = (s.keeperPick ?? []).compactMap { InnTheme(rawValue: $0) }
        keeperTurn = (s.keeperTurn ?? []).compactMap { InnTheme(rawValue: $0) }
        keeperPick = Set(pick).count == 2 && pick.count == 2 ? pick : Array(InnTheme.allCases.shuffled().prefix(2))
        if (s.schemaVersion ?? 1) < 4 { stretch(s.step) }
        picking = nil; joining = nil; cleared = false
        restoring = false
        if s.step == .reward && rewardOptions.isEmpty { rewardOptions = makeRewardOptions(cardsOnly: picksDone > 0) }
        step = (s.step == .event && s.eventId == nil) ? .doors : s.step          // .fight restarts the night from its beginning (BattleScreen reacts to the change)
        return true
    }

    /// A journey saved when there were 12 nights goes on at the same place of the 15: a guardian or the dawn door that is already chosen, or shown, keeps its night.
    static func stretched(_ n: Int) -> Int { n <= 3 ? n : n == 4 ? 5 : n <= 7 ? n + 1 : n == 8 ? 10 : n <= 10 ? n + 2 : n + 3 }
    private func stretch(_ step: Step) {
        let old = night, new = step == .doors ? Self.stretched(old + 1) - 1 : Self.stretched(old)
        night = new
        for i in party.indices { party[i].since = party[i].since.map(Self.stretched) }
        appliedTx = Set(appliedTx.map { $0.hasPrefix("n\(old).") ? "n\(new)" + $0.dropFirst("n\(old)".count) : $0.hasSuffix(".n\(old)") ? $0.dropLast("n\(old)".count) + "n\(new)" : $0 })
    }

    /// Relics that left the game (docs/game/04) turn into the closest one.
    static func current(_ relics: [String]) -> [String] {
        var out: [String] = []
        for id in relics.map({ ShopData.renamed[$0] ?? $0 }) where ShopData.relic(id) != nil && !out.contains(id) { out.append(id) }
        return out
    }
    /// The same for rewards and goods that were on display when the journey was saved.
    static func offers(_ list: [String], owned: [String]) -> [String] {
        var out: [String] = []
        for id in list {
            let now = ShopData.renamed[id] ?? id
            if !out.contains(now), id == now || !owned.contains(now) { out.append(now) }
        }
        return out
    }
    /// Before version 3 the progress counted another goal (for example kills): it starts again. Open bonds stay open.
    static func migrated(_ party: [PartyMember], from version: Int) -> [PartyMember] {
        guard version < 3 else { return party }
        return party.map { var m = $0; m.wish = nil; return m }
    }

    // MARK: shop (docs/game/11)
    var zone: Int { Self.zone(of: night) }
    func price(_ id: String) -> Int {
        if id == "heal" { return ShopData.healItemPrice }
        if id == "heal_big" { return ShopData.healBigPrice }
        if id.hasPrefix("g_") { return ShopData.guestPrice(String(id.dropFirst(2)), zone: zone, ledger: relics.contains("k_ledger")) }
        let base = ShopData.card(id)?.base ?? ShopData.relic(id)?.base ?? 0
        return ShopData.price(base: base, zone: zone, ledger: relics.contains("k_ledger"))
    }
    /// 할인 전 정가(시안의 취소선 가격). 장부 소품 할인만 뺀 값.
    func listPrice(_ id: String) -> Int {
        if id == "heal" { return ShopData.healItemPrice }
        if id == "heal_big" { return ShopData.healBigPrice }
        if id.hasPrefix("g_") { return ShopData.guestPrice(String(id.dropFirst(2)), zone: zone, ledger: false) }
        let base = ShopData.card(id)?.base ?? ShopData.relic(id)?.base ?? 0
        return ShopData.price(base: base, zone: zone, ledger: false)
    }
    /// 4 slot types (docs/game/11): cards (2 일반·고급 + 1 희귀, from the second zone sometimes 에픽), 1 relic (not owned), heal (small and big), 1 guest introduction.
    private func makeStock() -> [String] {
        let pool = offerableCards
        let common = pool.filter { $0.grade < .rare && !$0.cursed }.shuffled().prefix(2).map { $0.id }
        let top: CardGrade = zone >= 2 && Int.random(in: 0..<100) < 20 ? .epic : .rare
        var rare = [Self.weighted(pool.filter { $0.grade == top }) ?? Self.weighted(pool.filter { $0.grade == .rare })].compactMap { $0 }
        if relics.contains("k_scale"), let more = Self.weighted(pool.filter { $0.grade == .rare && !rare.contains($0.id) }) { rare.append(more) }      // 떠돌이 저울
        let relic = drawRelic()
        let guest = party.count < partyCap ? Self.guestPool.filter { !ids.contains($0) && !refused.contains($0) }.randomElement().map { "g_" + $0 } : nil      // a full inn is not offered a guest
        return common + rare + [relic].compactMap { $0 } + ["heal", "heal_big"] + [guest].compactMap { $0 }
    }
    /// 로벨의 명함: once per shop the cards and the relic on display are changed for others.
    var canRestock: Bool { shopOpen && relics.contains("k_card") && !appliedTx.contains("restock.n\(night)") }
    func restock() {
        guard canRestock else { return }
        appliedTx.insert("restock.n\(night)")
        let isItem = { (id: String) in ShopData.card(id) != nil || ShopData.relic(id) != nil }
        stock = makeStock().filter { isItem($0) && !appliedTx.contains("n\(night).buy.\($0)") } + stock.filter { !isItem($0) }
        shelfOrder = stock
        autosaveNow()
    }
    func buy(_ id: String) {
        let before = effectiveBuffs; defer { noteDelta(before) }
        guard let i = stock.firstIndex(of: id), gold >= price(id), !appliedTx.contains("n\(night).buy.\(id)") else { return }
        if id.hasPrefix("heal"), !anyoneHurt { return }      // nobody to heal: keep the gold
        if id.hasPrefix("g_"), party.count >= partyCap || ids.contains(String(id.dropFirst(2))) { return }     // a full inn cannot take an introduced guest
        appliedTx.insert("n\(night).buy.\(id)")
        gold -= price(id)
        stock.remove(at: i)
        if id == "heal" { healAll(0.4); log.append("상점: 체력 회복") }
        else if id == "heal_big" { healAll(0.8); log.append("상점: 큰 체력 회복") }
        else if id.hasPrefix("g_") {
            let gid = String(id.dropFirst(2))
            visitors.append(gid); accept(gid)
            log.append("상점: 손님 소개 (\(BattleScene.specs[gid]?.name ?? gid))")
        }
        else if let c = ShopData.card(id) {
            applyCard(c)
            log.append("상점: \(c.name)")
        } else if let r = ShopData.relic(id) {
            relics.append(id)
            log.append("상점: 소품 \(r.name)")
        }
        autosaveNow()
    }
    var lowestHp: CGFloat { party.map(\.hpFrac).filter { $0 > 0 }.min() ?? 1 }
    var anyoneHurt: Bool { lowestHp < 0.995 }      // what the shop rounds to 100%
    private func healAll(_ f: CGFloat) { for i in party.indices where party[i].hpFrac > 0 { party[i].hpFrac = f < 0 ? max(0.1, party[i].hpFrac + f) : min(1, party[i].hpFrac + f) } }
    // MARK: 수상한 문 events (EventData.swift)
    func eventEnabled(_ o: EventOption) -> Bool {
        guard let id = eventId, eventResult == nil, gold >= o.cost else { return false }
        if id == "lost" && o.id == 0 { return party.count < partyCap && !Self.guestPool.filter({ !ids.contains($0) }).isEmpty }
        if id == "peddler" && o.id == 0 { return !offerableRelics.isEmpty }
        return true
    }
    func chooseEvent(_ o: EventOption) {
        guard let id = eventId, eventEnabled(o), appliedTx.insert("n\(night).event").inserted else { return }
        gold -= o.cost
        var r = ""
        switch (id, o.id) {
        case ("roulette", 0):
            if Bool.random() { gold += 60; r = "구슬이 금빛 칸에서 멈췄다. 60골드를 땄다. 한 판 더 하자는 눈빛은 못 본 척했다." } else { r = "구슬이 금빛 칸을 스치고 빈 칸에 앉았다. 20골드를 잃었다." }
        case ("peddler", 0):
            if let rel = drawRelic().flatMap({ ShopData.relic($0) }) {
                relics.append(rel.id); healAll(-0.25); r = "소품 \(josa(rel.name, "을", "를")) 받았다. 짐이 무거워진 만큼 몸도 무겁다. 전원 체력이 25% 줄었다."
            }
        case ("peddler", 1): gold += 35; r = "떠돌이는 웃으며 35골드를 쥐여 주었다. 돌아보니 발자국이 없다."
        case ("bed", 0): healAll(0.5); r = "꿈도 없이 잤다. 일어나니 이불이 한 겹 더 덮여 있었다. 전원 체력 50% 회복."
        case ("bed", 1): buffs.attack += 0.06; r = "숫돌 소리에 침대 밑의 무언가가 조용해졌다. 공격 +6%."
        case ("well", 0):
            if Bool.random() { buffs.hp += 0.10; r = "우물물이 찻물처럼 따뜻해졌다. 체력 +10%." } else { healAll(-0.2); r = "대답 대신 차가운 손이 발목을 잡았다. 전원 체력이 20% 줄었다." }
        case ("cards", 0):
            if let c = offerableCards.filter({ $0.grade < .rare && !$0.cursed }).randomElement() { applyCard(c); r = "\(c.grade.name) 카드 '\(c.name)' · \(c.line)" }
        case ("cards", 1):
            if let c = offerableCards.filter({ $0.grade == .rare }).randomElement() { applyCard(c); r = "희귀 카드 '\(c.name)' · \(c.line)" }
        case ("lost", 0):
            if let g = Self.guestPool.filter({ !ids.contains($0) }).randomElement() {
                visitors = [g]; accept(g); visitors = []; r = "\(josa(BattleScene.specs[g]?.name ?? g, "이", "가")) 파티에 합류했다."
            }
        case ("lost", 1): gold += 20; r = "손님은 20골드를 두고 갔다. 알려 준 길의 반대쪽으로."
        case ("mirror", 0):
            if let c = offerableCards.filter({ $0.cursed }).randomElement() { applyCard(c); r = "저주 카드 '\(c.name)' · \(c.line)" }
        case ("mirror", 1): gold += 40; healAll(-0.15); r = "거울이 깨지며 40골드가 쏟아졌다. 유리 조각도 함께였다. 전원 체력이 15% 줄었다."
        case ("campfire", 0): healAll(0.3); gold += 20; r = "이야기는 끝나지 않았는데 다들 잠들었다. 체력 30% 회복, 20골드."
        case ("campfire", 1): buffs.haste = max(Self.hasteFloor, buffs.haste - 0.04); r = "주머니 속에서 불씨가 두근거린다. 공격 간격 -4%."
        default: r = "문을 조용히 닫았다. 안에서 누가 아쉬워하는 소리가 났다."
        }
        eventResult = r
        log.append("수상한 문: " + r)
        autosaveNow()
    }
    func finishEvent() { eventId = nil; eventResult = nil; openDoors() }

    private func autosaveNow() { let s = step; step = s }   // re-triggers didSet autosave
}

// MARK: test menu (TestMenu.swift). Lives here because it fills private state.
extension JourneyState {
    /// Puts the journey right in front of one screen. `step` is set last: BattleScreen reacts to it.
    func loadTest(_ stage: TestStage) {
        reset()
        gold = 300
        testParty(4)
        switch stage {
        case .firstGuests:
            reset()
        case .firstRelic, .firstRoom, .firstLineup:
            reset()
            for id in Array(visitors.prefix(Self.maxStartGuests)) { toggleStart(id) }
            startRelics = Array(ShopData.allRelics.shuffled().prefix(3).map { $0.id })
            if stage == .firstRoom { relics = Array(startRelics.prefix(1)) }
        case .skills(let ids, let bond, let hope):
            testNight(hope && ids.contains("hunter") ? 5 : 6)          // 사냥꾼's 소원 needs a boss, 안내인's an elite
            party = ids.map { PartyMember(id: $0, hpFrac: 1, grown: bond, hope: hope) }
            door = hope && ids.contains("guide") ? Self.redDoor(.wolfDen, ability: "rage") : Self.doorTable[.wolfDen]
            visited = [.wolfDen]
            step = .fight
        case .five(let t):
            testNight(6)
            testFive(t)
            door = Self.doorTable[.wolfDen]; visited = [.wolfDen]
            step = .fight
        case .firstNight:
            testParty(3); testFive(TestStage.autoFive)
            step = .fight
        case .fight(let kind):
            testNight((Self.firstZone(kind) - 1) * Self.zoneNights + 2)
            door = Self.doorTable[kind]
            visited = [kind]; testFive(TestStage.autoFive)
            step = .fight
        case .elite(let ability):
            testNight(3)
            door = Self.redDoor(.wolfDen, ability: ability)
            visited = [.wolfDen]; testFive(TestStage.autoFive)
            step = .fight
        case .boss(let kind):
            testNight(kind == .dawn ? Self.totalNights : [5, 10, 14][Self.firstZone(kind) - 1])
            party = ["innkeeper", "giant", "witch", "hunter"].map { PartyMember(id: $0, hpFrac: 1) }       // 도발 and 끊기 can both be seen
            visited = [kind]; testFive(TestStage.autoFive)
            door = drawDoors(night: night).first
            step = .fight
        case .rewardThree:
            testReward(["c_blade", testCard { $0.grade == .uncommon && !$0.cursed }, testRelics(1).first])
        case .rewardFive:
            testReward([testCard { $0.grade == .uncommon && !$0.cursed }, testCard { $0.grade == .epic },
                        testCard { $0.needsGuest != nil }, testCard { $0.cursed }, testRelics(1).first])
        case .rewardPairs:
            party = ["innkeeper", "hunter", "witch", "giant"].map { PartyMember(id: $0, hpFrac: 1) }
            testReward(["pc_fan", "e_gatekey", "k_window"])
        case .rewardRelics:
            testReward(testRelics(3))
        case .rewardExtra:
            testNight(5); level = max(4, level)
            visited = [.graveyard]; door = drawDoors(night: 5).first
            appliedTx.insert("n5.reward")
            rewardOptions = makeRewardOptions(cardsOnly: true); step = .reward
        case .recruitFree, .recruitFull:
            testNight(2)
            if stage == .recruitFree { testParty(3) }
            visitors = Array(Self.guestPool.filter { !ids.contains($0) }.shuffled().prefix(3))
            step = .maintenance
        case .lineup:
            testNight(2)
            step = .maintenance
        case .shop, .shopPoor:
            testNight(5)
            if stage == .shop { testParty(3) } else { gold = 10 }
            for i in party.indices { party[i].hpFrac = 0.5 }
            shopOpen = true
            stock = makeStock(); shelfOrder = stock
            step = .maintenance
        case .doors:
            testNight(2)
            doors = [Self.dealt(Self.doorTable[.graveyard]!, .relic), Self.redDoor(.wolfDen, ability: "barrier"), Self.doorTable[.rest]].compactMap { $0 }
            step = .doors
        case .doorsFour:
            testNight(2)
            party = ["innkeeper", "guide", "hunter"].map { PartyMember(id: $0, hpFrac: 1, grown: $0 == "guide") }
            doors = [Self.dealt(Self.doorTable[.antNest]!, .choice), Self.dealt(Self.doorTable[.mushroom]!, .gold), Self.redDoor(.wolfDen, ability: "rage"), Self.doorTable[.mystery]].compactMap { $0 }
            step = .doors
        case .doorBoss:
            testNight(4)
            visited = [.graveyard]
            doors = drawDoors(night: 5)
            step = .doors
        case .event(let id):
            testNight(3)
            testParty(3)
            for i in party.indices { party[i].hpFrac = 0.6 }
            eventId = id
            step = .event
        case .endCleared: testEnd(.cleared, night: Self.totalNights)
        case .endDefeated: testEnd(.defeated, night: 7)
        case .endForfeited: testEnd(.forfeited, night: 5)
        }
    }

    private static func firstZone(_ kind: DoorKind) -> Int { doorTable[kind]?.zones.lowerBound ?? 1 }

    private static func redDoor(_ kind: DoorKind, ability: String) -> JourneyDoor? {
        guard var d = doorTable[kind] else { return nil }
        d.elite = ability
        d.name = "붉은 문 · " + d.name
        d.reward = "정예 · \(eliteAbilities.first { $0.id == ability }?.name ?? "") · 소품 3택1 · 골드 +50%"
        return d
    }

    private func testParty(_ count: Int) {
        party = ["innkeeper", "swordsman", "hunter", "witch"].prefix(count).map { PartyMember(id: $0, hpFrac: 1) }
    }

    /// Four guests and the crest of the group: a synergy of five. nil leaves the party as it is.
    private func testFive(_ t: InnTheme?) {
        guard let t else { return }
        party = (["innkeeper"] + SkillBook.members(of: t).prefix(3)).map { PartyMember(id: $0, hpFrac: 1) }
        setKeeper([t, InnTheme.allCases.first { $0 != t }!]); ruleCards = ["e_" + t.rawValue]
    }

    /// Later nights get roughly the strength a run would have by then (not balance data).
    private func testNight(_ n: Int) {
        night = n
        buffs.attack = 1 + 0.12 * CGFloat(n - 1)
        buffs.hp = 1 + 0.10 * CGFloat(n - 1)
    }

    private func testCard(_ match: (ShopCard) -> Bool) -> String? { offerableCards.filter(match).randomElement()?.id }
    private func testRelics(_ count: Int) -> [String] { Array(offerableRelics.shuffled().prefix(count).map { $0.id }) }

    private func testReward(_ options: [String?]) {
        testNight(3)
        door = Self.doorTable[.graveyard]
        lastGain = Self.goldGain(night: night, wishes: 0)
        rewardOptions = options.compactMap { $0 }
        step = .reward
    }

    private func testEnd(_ kind: EndKind, night n: Int) {
        night = n; endNight = n; endKind = kind; cleared = kind == .cleared
        log = (1..<n).map { "\($0)번째 밤을 넘겼다" }
        var m = MetaProgress(); lanternGain = m.record(nightsWon: kind == .cleared ? n : n - 1, wishes: 0, cleared: cleared); lanternNote = m.lastNote
        step = .ended
    }
}
