import CoreGraphics
import Foundation

/// One journey (run) = five nights. Pure rules, no UI: BattleScreen draws it, BattleScene fights it.
/// Night 1 is fixed (slimes). Nights 2-4 offer doors (areas get harder), night 5 is the dawn door and the final boss.
/// There are no new monsters yet, so every door reuses the slime family with different mixes and strength.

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
    var bossHp: CGFloat = 1         // extra multipliers on the boss unit only (docs/14_BALANCE.md)
    var bossAtk: CGFloat = 1
    var elite: String? = nil        // red door (docs/16 #1): barrier / charge / summon / rage. One elite in the last ordinary wave
}

enum DoorKind: String, CaseIterable, Codable {
    case graveyard, antNest, wolfDen, mushroom, plains, mountain, dock, clocktower, abyss, dawn, rest, guardian, mystery     // areas: the name hints at the monsters inside
}

struct JourneyDoor: Identifiable, Codable {
    let kind: DoorKind
    var id: String { kind.rawValue }
    var name: String
    let hint: String          // what is behind the door (shown to the player)
    var reward: String        // what it gives (shown to the player)
    let isFight: Bool
    let healBonus: CGFloat    // extra heal at the next maintenance
    let extraChoice: Bool     // wish reward offers 3 instead of 2
    var open = true           // false = planned area, not offered yet
    var zones: ClosedRange<Int> = 1...1    // zones (1...3) in which this door can be offered
    var elite: String? = nil               // red door: elite ability id (nil = ordinary door)
    var bossOf: DoorKind? = nil            // guardian door: the area it guards (its monsters come back, plus the boss)
}

struct PartyMember: Equatable, Codable {
    let id: String
    var hpFrac: CGFloat       // 0 = down
    var grown = false         // wish fulfilled in this journey: +10% HP and attack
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
        case .attack: return "공격 +20%"
        case .hp: return "최대 체력 +20%"
        case .haste: return "공격 간격 -12%"
        case .heal: return "전원 체력 40% 회복"
        }
    }
}

final class JourneyState: ObservableObject {
    enum Step: String, Codable { case prepare, fight, reward, maintenance, doors, event, ended }

    static let totalNights = 12            // 3 zones x 4 nights. Room boss on nights 4, 8, 11 (last picked room), night 12 = dawn door final boss.
    static func zone(of night: Int) -> Int { (night - 1) / 4 + 1 }
    /// Room boss nights: the last night of zones 1 and 2 (4, 8) and night 11 in zone 3, because night 12 is the dawn door (final boss).
    static let roomBossNights: Set<Int> = [4, 8, 11]
    static func isBossNight(_ night: Int) -> Bool { roomBossNights.contains(night) || night == totalNights }
    static let zoneNames = ["", "첫 번째 구역", "두 번째 구역", "세 번째 구역"]
    static let guestPool = ["witch", "hunter", "tailor", "clockmaker", "bard", "cook", "swordsman", "librarian", "potter",
                            "courier", "ferryman", "giant", "bathkeeper", "guide", "rabbit", "dragon"]
    static let clearsKey = "clearCount"
    static var clearCount: Int { UserDefaults.standard.integer(forKey: clearsKey) }
    static let maxParty = 4
    /// x_tight (비좁은 방): the inn only takes 3 including the innkeeper.
    var partyCap: Int { ruleCards.contains("x_tight") ? 3 : Self.maxParty }

    /// Opened from the test menu: nothing is written to the save, reputation or clear count.
    private let sandbox = TestMode.on
    @Published var step = Step.prepare { didSet { autosave() } }
    @Published var night = 1                       // 1...12
    @Published var party: [PartyMember] = []       // order: first two = front row, rest = back row
    @Published var buffs = Buffs()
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
    @Published var endNight = 1                     // night on which it ended
    var nightsBeaten: Int { endKind == .cleared ? endNight : max(0, endNight - 1) }
    @Published var log: [String] = []              // short story of the journey, shown at the end
    @Published var gold = 0                        // docs/12: earned per night, spent in the shop
    @Published var shopOpen = false                // this maintenance offers the shop instead of guests
    @Published var lastGain = 0                    // gold earned by the night just won (reward screen)
    @Published var relics: [String] = []           // owned relic ids (passive)
    @Published var ruleCards: [String] = []        // owned rule-changing cards (docs/18); battle reads them via ruleFlags
    @Published var eventId: String?                // 수상한 문: the event room being shown (nil = none)
    @Published var eventResult: String?            // what the chosen option did (shown until the player moves on)
    @Published var shelfOrder: [String] = []        // shop display order fixed at open; sold slots stay in place (saved)
    @Published var stock: [String] = []            // this shop's goods: card/relic ids ("heal" = 40% heal item)
    private var noShopStreak = 0                   // maintenances in a row without a shop (2 in a row -> next is certain)
    @Published var repGain = 0                     // reputation earned by this journey (end screen)
    @Published var newTiers: [Int] = []            // reputation tiers reached by this journey
    @Published var newWishes: [String] = []        // guests whose wish came true tonight (shown on the reward screen)
    @Published var level = 0                       // docs/15 #4: longer night level of this journey
    @Published var startRelics: [String] = []      // docs/15 #2: 3 candidates (2nd journey on)
    private(set) var joinedIds: Set<String> = []   // guests who joined this journey (for regulars, docs/15 #3)
    private(set) var fulfilled: Set<String> = []   // wishes already granted in this journey (each guest once)

    init() { reset() }

    /// Player gives up the run from the pause menu: same result as a defeat on this night (save cleared, meta recorded).
    func forfeit() {
        dropSave(); step = .ended; cleared = false; endKind = .forfeited; endNight = night
        recordMeta(won: max(0, night - 1))
        log.append("\(night)번째 밤에 여정을 포기했다")
    }

    func reset() {
        step = .prepare; night = 1; buffs = Buffs(); door = nil; doors = []; rewards = []; rewardOptions = []; rerolled = false; rerollsUsed = 0; appliedTx = []; visitors = []
        repGain = 0; newTiers = []; picking = nil; joining = nil; refused = []; cleared = false; endKind = .defeated; endNight = 1; log = []; visited = []; newWishes = []; fulfilled = []
        gold = 0; shopOpen = false; lastGain = 0; noShopStreak = 0; relics = []; ruleCards = []; stock = []; shelfOrder = []; eventId = nil; eventResult = nil
        // Start: the innkeeper alone. Three random first guests wait at the door; the player takes 1 or 2 of them.
        party = [PartyMember(id: "innkeeper", hpFrac: 1)]
        joinedIds = []
        let meta = MetaProgress.load()
        level = min(meta.level, meta.maxLevel)
        startRelics = meta.startChoiceN > 0 ? Array(ShopData.relics.shuffled().prefix(meta.startChoiceN + 1).map { $0.id }) : []
        visitors = Array((["hunter", "tailor"] + Self.guestPool).filter { $0 != "dragon" }.shuffled().prefix(3))
    }

    /// docs/15 #2: from the 2nd journey the player must take one of the offered small items before opening the door.
    func toggleStartRelic(_ id: String) { relics = relics.contains(id) ? [] : [id] }
    var startChoiceDone: Bool { startRelics.isEmpty || !relics.isEmpty }
    func setLevel(_ l: Int) {
        let meta = MetaProgress.load()
        level = max(0, min(l, meta.maxLevel))
        var m = meta; m.level = level
        if !sandbox { m.save() }
    }
    static let maxStartGuests = 2
    var startGuests: Int { party.count - 1 }

    /// Night 1 opening: tap a waiting guest to take (or tap again to send back). 1 or 2 guests, the innkeeper always stays.
    func toggleStart(_ id: String) {
        if let i = party.firstIndex(where: { $0.id == id }) { party.remove(at: i); return }
        guard startGuests < Self.maxStartGuests else { return }
        party.append(PartyMember(id: id, hpFrac: 1))
        joinedIds.insert(id)
        CodexRecord.meet(id)
        keepGiantFront()
    }

    var ids: [String] { party.map { $0.id } }
    var isLastNight: Bool { night == Self.totalNights }

    // MARK: wishes (docs/10). Each guest has one wish checked by BattleScene at the end of a night. Once per journey.
    static let wishText: [String: String] = [
        "clockmaker": "한 밤에 동료의 손놀림을 4번 빠르게 해 준다",
        "bard": "노래를 5중첩까지 쌓는다",
        "cook": "한 밤에 밥을 3번 먹인다",
        "swordsman": "사냥꾼보다 많이 쓰러뜨린다 (3마리 이상)",
        "librarian": "먹물 표식이 찍힌 적을 4마리 쓰러뜨린다",
        "potter": "방벽으로 피해 80 이상을 막아 낸다",
        "courier": "한 밤에 3마리를 쓰러뜨린다",
        "ferryman": "아무도 쓰러지지 않고 밤을 건넌다",
        "giant": "피해를 120 이상 받고도 서 있는다",
        "bathkeeper": "한 밤에 파티 체력 100을 회복시킨다",
        "guide": "앞열 두 명이 모두 서 있는 채로 밤을 건넌다",
        "rabbit": "회피를 3번 해낸다",
        "dragon": "불붙은 적을 5마리 쓰러뜨린다",
    ]

    // MARK: synergies (shown before the fight and in the maintenance screen)
    static func base(_ id: String) -> String { BattleScene.specs[id]?.base ?? id }
    /// Synergy identity: the three second faces count as their original; every other guest counts as itself.
    static func kin(_ id: String) -> String { id }

    struct Synergy { let name: String, needs: [String], text: String, live: Bool }
    /// `live` = the effect runs in BattleScene. The others are designed (docs/10_FUTURE_GUESTS.md) and wait for their code.
    static let synergyTable: [Synergy] = [
        Synergy(name: "불꽃 사냥", needs: ["hunter", "witch"], text: "사냥꾼의 3번째 화살이 불을 붙이고, 불붙은 적에게 마법이 닿으면 폭발합니다.", live: true),
        Synergy(name: "바늘 방벽", needs: ["tailor", "innkeeper"], text: "재단사의 방벽이 깨지면 바늘이 튀어 적 2명을 찌릅니다.", live: true),
        Synergy(name: "시간 왜곡", needs: ["clockmaker", "witch"], text: "마녀·용의 마법 간격 -25%.", live: true),
        Synergy(name: "후렴", needs: ["bard"], text: "연쇄(폭발·바늘·파편)가 터지면 전원 공격 +10% (6초, 최대 3중첩).", live: true),
        Synergy(name: "든든한 밥상", needs: ["cook", "tailor"], text: "방벽이 깨질 때 체력 8% 회복.", live: true),
        Synergy(name: "쌍검 사냥", needs: ["swordsman", "hunter"], text: "처치 시 사냥꾼이 추가 화살을 쏩니다.", live: true),
        Synergy(name: "금서", needs: ["librarian", "witch"], text: "불붙은 적 폭발 범위 +30%.", live: true),
        Synergy(name: "파편", needs: ["potter", "tailor"], text: "방벽이 깨지면 파편이 적 2명에게 피해.", live: true),
        Synergy(name: "속달", needs: ["courier", "hunter"], text: "첫 10초 공격 간격 -30%.", live: true),
        Synergy(name: "배웅", needs: ["ferryman"], text: "동료가 쓰러지면 힘이 남아 파티 공격 +8%, 생존자 체력 10% 회복.", live: true),
        Synergy(name: "철옹성", needs: ["giant", "potter"], text: "파도 시작 시 앞열 전원 방벽 +15, 거인이 맞으면 반격.", live: true),
        Synergy(name: "온기", needs: ["bathkeeper", "cook"], text: "정비 회복 +20%p, 전투 중 회복량 +25%.", live: true),
        Synergy(name: "길잡이", needs: ["guide", "ferryman"], text: "문이 하나 더 나타납니다.", live: true),
        Synergy(name: "달빛 질주", needs: ["rabbit", "courier"], text: "앞열이 파도마다 첫 공격을 피하고 반격합니다.", live: true),
        Synergy(name: "용의 숨결", needs: ["dragon", "witch"], text: "용의 공격이 불을 붙이고, 불붙은 적 처치 시 불씨가 주변을 태웁니다.", live: true),
        Synergy(name: "태엽 노래", needs: ["clockmaker", "bard"], text: "후렴이 연쇄마다 2중첩씩 쌓입니다(최대 4).", live: true),
        Synergy(name: "달의 온천", needs: ["bathkeeper", "rabbit"], text: "토끼가 15% 확률로 피하고, 회피 시 체력 5% 회복.", live: true),
    ]

    static func has(_ name: String, _ rawIds: [String]) -> Bool { synergies(for: rawIds).contains { $0.name == name } }

    static func synergies(for rawIds: [String]) -> [(name: String, text: String)] {
        let ids = Set(rawIds.map(kin))
        return synergyTable.filter { $0.needs.allSatisfy(ids.contains) }
            .map { ($0.name, $0.live ? $0.text : $0.text + " (효과 준비 중)") }
    }

    /// One chip on the synergy bar: lit (all needed guests present) or partial (some present, `have`/`need`).
    struct SynProgress: Identifiable {
        let name: String, text: String, have: Int, need: Int, missing: [String], hue: Double
        var id: String { name }
        var lit: Bool { have >= need }
    }

    /// Synergies with at least one needed guest in the party, lit ones first. Only on/off (no tiers): 2 guests light it.
    static func synergyProgress(for rawIds: [String]) -> [SynProgress] {
        let ids = Set(rawIds.map(kin))
        let all = synergyTable.enumerated().compactMap { i, s -> SynProgress? in
            let have = s.needs.filter(ids.contains).count
            guard have > 0 else { return nil }
            let missing = s.needs.filter { !ids.contains($0) }.map { BattleScene.specs[$0]?.name ?? $0 }
            return SynProgress(name: s.name, text: s.text, have: have, need: s.needs.count, missing: missing,
                               hue: (Double(i) * 0.61803398875).truncatingRemainder(dividingBy: 1))
        }
        return all.filter { $0.lit } + all.filter { !$0.lit }
    }

    /// One chip in the always-visible "active effects" strip (formation, recruit, battle share this).
    struct ActiveEffect: Identifiable {
        enum Kind { case synergy, bond }
        let kind: Kind, name: String, detail: String, members: [String]   // members = display names of the guests involved
        var id: String { (kind == .synergy ? "s:" : "b:") + name }
    }

    /// Single source for the on-screen chips: only effects that are active now (lit synergies, bonds of guests in the party).
    /// Bonds need the innkeeper alive-in-party (docs/24); every other guest in the party contributes its own bond.
    static func activeEffects(for rawIds: [String]) -> [ActiveEffect] {
        let ids = rawIds.map(kin)
        let name = { (k: String) in BattleScene.specs[k]?.name ?? k }
        let syn = synergyTable.filter { s in s.needs.allSatisfy(ids.contains) }
            .map { ActiveEffect(kind: .synergy, name: $0.name, detail: $0.text, members: $0.needs.map(name)) }
        guard ids.contains("innkeeper") else { return syn }
        let bonds = ids.filter { $0 != "innkeeper" }.compactMap { k in
            InnBond.table[k].map { ActiveEffect(kind: .bond, name: $0.name, detail: $0.text, members: [name(k)]) }
        }
        return syn + bonds
    }

    /// Replacement preview: synergies gained (▲) and lost (▼) if `id` joins and the member at `leaving` leaves.
    func previewReplace(_ id: String, leaving index: Int) -> (gain: [String], lose: [String]) {
        var next = ids; next.remove(at: index); next.append(id)
        let before = Set(Self.synergies(for: ids).map { $0.name }), after = Set(Self.synergies(for: next).map { $0.name })
        return (after.subtracting(before).sorted(), before.subtracting(after).sorted())
    }

    /// What a visitor would add to the party (preview used for the accept/refuse decision).
    func previewGain(_ id: String) -> [String] {
        let now = Set(Self.synergies(for: ids).map { $0.name })
        return Self.synergies(for: ids + [id]).filter { !now.contains($0.name) }.map { $0.name + ": " + $0.text }
    }

    // MARK: row order
    /// docs/23: the innkeeper's role follows her place. Front row = key (tank), back row = lantern (dealer).
    static func keeperAtk(row: Int) -> CGFloat { row == 0 ? 0.7 : 1.4 }
    static func keeperHp(row: Int) -> CGFloat { row == 0 ? 1.3 : 0.8 }
    static func keeperRole(slot: Int) -> String { slot < 2 ? "열쇠·탱커" : "랜턴·딜러" }

    /// The giant never stands in the back row (it is too big to hide behind anyone).
    private func keepGiantFront() {
        guard let g = party.firstIndex(where: { $0.id == "giant" }), g >= 2 else { return }
        let to = party[0].id == "innkeeper" ? 1 : 0
        party.swapAt(g, to)
    }

    func tapSlot(_ i: Int) {
        guard i < party.count else { return }
        guard let first = picking else { picking = i; return }
        if first != i { party.swapAt(first, i); keepGiantFront() }
        picking = nil
    }

    // MARK: encounters
    /// docs/14_BALANCE.md. Foes: HP +9.5% and ATK +3% per night (night 12: HP x2.05, ATK x1.33). Boss nights +5% HP more,
    /// and the boss unit has its own multipliers (`bossBoost`). Player rewards are additive (see `pick`/`buy`), so a pure-attack
    /// build tops out near x3.2 instead of x8. Numbers come from tools/balance/sim.py; confirm by playing.
    private static func scale(_ n: Int) -> (hp: CGFloat, atk: CGFloat) {
        (1 + 0.11 * CGFloat(n - 1) + (isBossNight(n) ? 0.05 : 0), 1 + 0.03 * CGFloat(n - 1))
    }
    private static func bossBoost(_ n: Int) -> (hp: CGFloat, atk: CGFloat) {
        switch n { case 8: return (1.15, 1.05); case 11: return (1.4, 1.1); case 12: return (1.9, 1.2); default: return (1, 1) }
    }
    static let hasteFloor: CGFloat = 0.5    // attack interval never goes below 50% of normal

    /// docs/15 #4: level multiplies enemy hp and attack on every night.
    static func encounter(night: Int, door: JourneyDoor?, level: Int) -> Encounter {
        var e = encounter(night: night, door: door)
        let k = MetaProgress.levelScale(level)
        e.foeHp *= k; e.foeAtk *= k
        return e
    }
    static func encounter(night: Int, door: JourneyDoor?) -> Encounter {
        if night == 1 {
            return Encounter(title: "첫 번째 밤",
                             waves: [["slime", "slime", "slime"],
                                     ["slime", "slime_mage", "slime_mage"],
                                     ["slime_king"]],
                             foeHp: 0.8, foeAtk: 0.75, intro: "슬라임이 몰려온다", area: "first")
        }
        let kind = door?.bossOf ?? door?.kind ?? .graveyard
        var waves: [[String]]
        var hp: CGFloat = 1, atk: CGFloat = 1
        var intro = "적이 몰려온다"
        switch kind {
        case .graveyard:
            waves = [["skeleton", "skeleton", "ghost"], ["skeleton", "zombie", "zombie", "ghost"]]
            intro = "묘비 사이에서 뼈가 일어선다"
        case .antNest:
            waves = [["ant", "ant", "ant", "ant_winged"], ["ant", "ant", "ant_soldier", "ant_winged"]]
            intro = "굴 안쪽에서 개미 떼가 쏟아진다"; hp = 0.9
        case .wolfDen:
            waves = [["wolf", "wolf_pup", "bat"], ["wolf", "wolf", "wolf_pup", "bat"]]
            intro = "어둠 속에서 눈이 빛난다"
        case .mushroom:
            waves = [["mushroom", "mushroom_toxic", "mushroom_vine"], ["mushroom", "mushroom_toxic", "mushroom_vine", "mushroom_vine"]]
            intro = "포자가 눈처럼 내려앉는다"
        case .plains:
            waves = [["orc", "orc_warrior", "orc_shaman"], ["orc", "orc_warrior", "orc_warrior", "orc_shaman"]]
            intro = "노을 속에서 거친 발소리가 몰려온다"
        case .mountain:
            waves = [["dragon_red", "dragon_red", "dragon_blue"], ["dragon_red", "dragon_black", "dragon_blue", "dragon_blue"]]
            intro = "붉은 암벽 위로 큰 그림자가 진다"
        case .dock:
            waves = [["nol", "nol_soldier", "nol_archer"], ["nol", "nol_soldier", "nol_soldier", "nol_archer"]]
            intro = "젖은 밧줄 끝에서 무언가 올라온다"
        case .clocktower:
            waves = [["gear", "gear_soldier", "gear_knight"], ["gear", "gear_soldier", "gear_soldier", "gear_knight"]]
            intro = "멎었던 초침이 한 칸 움직인다"
        case .abyss:
            waves = [["shade", "tentacle", "eyeball"], ["shade", "shade", "tentacle", "eyeball"]]
            intro = "아래에서 부는 바람이 등불을 흔든다"
        case .dawn:
            waves = [["gear_soldier", "shade", "nol_archer", "eyeball"], ["wolf", "skeleton", "mushroom_vine", "shade"]]
            intro = "문틈으로 희미한 빛이 새어 든다"
        case .rest, .guardian, .mystery:
            waves = []
        }
        let sc = scale(night)
        hp *= sc.hp; atk *= sc.atk
        if isBossNight(night) { waves.append([AreaData.bossId(for: kind)]) }   // room boss (docs/11): last picked room; night 12 = dawn guardian
        let title = night == totalNights ? "마지막 밤 · " + (door?.name ?? "") : (door?.name ?? "")
        let eliteId = isBossNight(night) || night == totalNights ? nil : door?.elite
        let bb = bossBoost(night)
        return Encounter(title: title, waves: waves, foeHp: hp, foeAtk: atk, intro: intro,
                         area: AreaData.id(for: kind), boss: isBossNight(night) || night == totalNights, bossHp: bb.hp, bossAtk: bb.atk, elite: eliteId)
    }

    // MARK: flow
    func startFight() { step = .fight }

    /// Called by the scene when the fight ends. `hp` holds each ally's remaining fraction.
    func fightEnded(win: Bool, hp: [String: CGFloat], wishes: Set<String> = []) {
        for i in party.indices { party[i].hpFrac = hp[party[i].id] ?? 0 }
        newWishes = []
        if win {
            for id in wishes where !fulfilled.contains(id) {
                fulfilled.insert(id); newWishes.append(id)
                if let i = party.firstIndex(where: { $0.id == id }) { party[i].grown = true }
                log.append("\(BattleScene.specs[id]?.name ?? id)의 소원이 이루어졌다")
            }
        }
        if !win { dropSave(); step = .ended; cleared = false; endKind = .defeated; endNight = night; recordMeta(won: night - 1); log.append("\(night)번째 밤에 여관의 불이 꺼졌다"); return }
        log.append("\(night)번째 밤을 넘겼다")
        lastGain = Self.goldGain(night: night, wishes: newWishes.count)
        if door?.elite != nil { lastGain = Int((Double(lastGain) * 1.5).rounded()) }   // red door: gold +50%
        if relics.contains("k_key") { lastGain = Int((Double(lastGain) * 1.15).rounded()) }
        if relics.contains("k_coin") { lastGain += 10 * newWishes.count }
        if ruleCards.contains("cc_purse") { lastGain = Int((Double(lastGain) * 0.9).rounded()) }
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
        let before = m.reputation
        newTiers = m.record(nightsWon: won, wishes: fulfilled.count, cleared: cleared, joined: Array(joinedIds))
        repGain = m.reputation - before
        if !sandbox { m.save() }
    }

    /// docs/12: win 8 + night x 2, wish +10 each, zone boss +40 (night 12 ends the journey before this is shown).
    static func goldGain(night: Int, wishes: Int) -> Int { 8 + night * 2 + wishes * 10 + (isBossNight(night) ? 40 : 0) }
    /// docs/12: boss night -> certain, otherwise 30%, certain after 2 maintenances without a shop.
    static func shopChance(afterNight n: Int, streak: Int) -> Double { n == 1 ? 0 : (isBossNight(n) || streak >= 2 ? 1 : 0.3) }   // night 1: the first guest always comes

    // MARK: night-end reward (3-pick). Night 1: three common cards. Later: one stat boost + a mix of cards, items, cursed cards.
    var rewardCount: Int {
        let extra = ((door?.extraChoice ?? false) ? 1 : 0) + newWishes.count + (relics.contains("k_guestbook") && party.count >= Self.maxParty && newWishes.count > 0 && fulfilled.count == newWishes.count ? 1 : 0) + (ids.contains("ferryman") ? 1 : 0) + (ruleCards.contains("gc_ferryman") ? 2 : 0) + (relics.contains("k_hourglass") ? 1 : 0)
        let base = min(5, 3 + extra)
        // x_gamble (외상 장부): the night after taking it offers one fewer choice (min 2)
        return appliedTx.contains("gamble.n\(night - 1)") ? max(2, base - 1) : base
    }
    /// Cards that may be offered right now (docs/18 section 4): live, guest/synergy condition met, rule cards not owned twice.
    private var offerableCards: [ShopCard] {
        let names = Set(Self.synergies(for: ids).map { $0.name })
        return ShopData.allCards.filter { ShopData.offerable($0, guests: ids, synergyNames: names, owned: ruleCards) && !($0.rule == "x_tight" && party.count > 3) }
    }
    private var offerableRelics: [ShopRelic] { ShopData.allRelics.filter { ShopData.offerable($0, owned: relics) } }
    func makeRewardOptions() -> [String] {
        let count = rewardCount
        let pool = offerableCards
        let commons = pool.filter { !$0.rare && !$0.cursed }.map { $0.id }
        if night == 1 { return Array(commons.shuffled().prefix(count)) }
        if door?.elite != nil, !Self.isBossNight(night) {          // elite win: three small items to pick from
            let fresh = offerableRelics.shuffled().map { $0.id }
            if fresh.count >= 3 { return Array(fresh.prefix(3)) }
        }
        var opts = ["s_" + [RewardKind.attack, .hp, .haste].randomElement()!.rawValue]
        var tries = 0
        while opts.count < count && tries < 80 {
            tries += 1
            let roll = Int.random(in: 0..<100)
            var id: String?
            if roll < 35 { id = commons.randomElement() }
            else if roll < 50 { id = weightedRare(pool.filter { $0.rare && !$0.cursed }, night: night) }
            else if roll < 60 { id = (night >= 3 ? pool.filter { $0.cursed } : []).randomElement()?.id }
            else if roll < 85 { id = offerableRelics.randomElement()?.id }
            else if roll < 93 { id = "s_" + RewardKind.heal.rawValue }
            else { id = "s_" + [RewardKind.attack, .hp, .haste].randomElement()!.rawValue }
            if let id, !opts.contains(id) { opts.append(id) }
        }
        return opts.shuffled()
    }
    /// Rare reward pick. Guest cards weigh +6 points per guest in the party, synergy cards +5 (docs/18 section 4); not before night 3.
    private func weightedRare(_ rares: [ShopCard], night: Int) -> String? {
        guard night >= 3, !rares.isEmpty else { return nil }
        let weights = rares.map { $0.needsGuest != nil ? 3.0 : ($0.needsSynergy != nil ? 2.5 : 1.0) }
        var r = Double.random(in: 0..<weights.reduce(0, +))
        for (c, w) in zip(rares, weights) { r -= w; if r < 0 { return c.id } }
        return rares.last?.id
    }
    /// Label, name, effect text of a reward option (card / relic / stat boost).
    static func rewardInfo(_ id: String) -> (tag: String, name: String, text: String) {
        if id.hasPrefix("s_"), let k = RewardKind(rawValue: String(id.dropFirst(2))) { return (k == .heal ? "회복" : "강화", k.title, k.effect) }
        if let c = ShopData.card(id) { return (c.cursed ? "저주" : (c.needsGuest != nil ? "손님 전용 · 파티와 맞음" : (c.needsSynergy != nil ? "시너지 · 파티와 맞음" : (c.rare ? "희귀" : "카드"))), c.name, c.text) }
        if let r = ShopData.relic(id) { return ("소품", r.name, r.text) }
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
        statDelta = parts.isEmpty ? "수치 변화 없음 (규칙 효과)" : parts.joined(separator: "   ")
        #endif
    }
    func pickReward(_ id: String) {
        guard rewardOptions.contains(id), appliedTx.insert("n\(night).reward").inserted else { return }
        let before = effectiveBuffs; defer { noteDelta(before) }
        if id.hasPrefix("s_"), let k = RewardKind(rawValue: String(id.dropFirst(2))) {
            switch k {
            case .attack: buffs.attack += 0.20          // additive on the base (1 + sum), so stacking one stat does not snowball
            case .hp: buffs.hp += 0.20
            case .haste: buffs.haste = max(Self.hasteFloor, buffs.haste - 0.12)
            case .heal: healAll(0.4)
            }
            log.append("보상: " + k.effect)
        } else if let c = ShopData.card(id) { applyCard(c); log.append("보상 카드: \(c.name)") }
        else if let r = ShopData.relic(id) { relics.append(id); log.append("보상 소품: \(r.name)") }
        rewardOptions = []
        enterMaintenance()
    }
    var skipGold: Int { relics.contains("k_purse") ? ShopData.skipGoldPurse : ShopData.skipGold }
    func skipReward() {
        guard appliedTx.insert("n\(night).reward").inserted else { return }
        gold += skipGold; log.append("보상을 넘기고 \(skipGold)골드를 챙겼다")
        rewardOptions = []
        enterMaintenance()
    }
    /// One reroll per reward screen. Costs 20 gold, +10 for every paid reroll earlier in the journey. The dice item makes it free.
    var rerollFree: Bool { relics.contains("k_dice") || (relics.contains("k_pot") && rerollsUsed == 0 && Self.synergies(for: ids).count >= 2) }
    var rerollCost: Int { rerollFree ? 0 : ShopData.rerollBase + ShopData.rerollStep * rerollsUsed }
    var canReroll: Bool { !rerolled && gold >= rerollCost }
    func rerollReward() {
        guard canReroll else { return }
        gold -= rerollCost
        if !rerollFree { rerollsUsed += 1 }
        rerolled = true
        rewardOptions = makeRewardOptions()
        autosaveNow()
    }
    private func applyCard(_ c: ShopCard) {
        if let r = c.rule, !ruleCards.contains(r) { ruleCards.append(r) }
        if c.rule == "x_gamble" { gold += 80; appliedTx.insert("gamble.n\(night)") }
        buffs.attack = max(0.5, buffs.attack + c.attack - 1); buffs.hp = max(0.5, buffs.hp + c.hp - 1)
        buffs.haste = max(Self.hasteFloor, buffs.haste + c.haste - 1)
        if c.heal != 0 { healAll(c.heal) }
    }

    /// What the scene fights with: card/stat buffs + passive items. Synergy items scale with S (active synergies) and Q (guests inside one).
    var effectiveBuffs: Buffs {
        var b = buffs
        // docs/21: relics no longer add raw stats; their rules live in BattleScene. cc_ cards carry small stat costs here.
        if ruleCards.contains("cc_opener") { b.haste += 0.03 }
        if ruleCards.contains("cc_relay") { b.haste += 0.03 }
        b.haste = max(Self.hasteFloor, b.haste)
        return b
    }

    func enterMaintenance() {   // internal so Tests/JourneyCheck.swift can drive it
        var heal = 0.6 + (door?.healBonus ?? 0) + (Self.has("온기", ids) ? 0.2 : 0) + (ids.contains("bathkeeper") && !ruleCards.contains("gc_bathkeeper") ? 0.1 : 0)   // was 0.4: HP carried over nights and the last night became unwinnable
        if ruleCards.contains("cc_grit") { heal -= 0.10 }
        if ruleCards.contains("cc_aftercare") { heal *= 0.9 }
        let worst = party.indices.filter { party[$0].hpFrac > 0 }.min { party[$0].hpFrac < party[$1].hpFrac }
        for i in party.indices {
            var h = heal
            if relics.contains("k_cushion") { h *= (i == worst ? 2 : 0.5) }     // 낡은 방석
            party[i].hpFrac = min(1, party[i].hpFrac + h)
        }
        if ruleCards.contains("cc_purse"), let w = party.indices.filter({ party[$0].hpFrac > 0 }).min(by: { party[$0].hpFrac < party[$1].hpFrac }) { party[w].hpFrac = min(1, party[w].hpFrac + 0.12) }
        // 여관주인은 필수 고정 멤버: 손님 후보에는 나오지 않는다.
        var candidates = Self.guestPool.filter { !ids.contains($0) && !refused.contains($0) }
        candidates.shuffle()
        visitors = Array(candidates.prefix(ids.contains("guide") ? 3 : 2))
        picking = nil; joining = nil
        shopOpen = Double.random(in: 0..<1) < Self.shopChance(afterNight: night, streak: noShopStreak)
        noShopStreak = shopOpen ? 0 : noShopStreak + 1
        if shopOpen { visitors = []; stock = makeStock(); shelfOrder = stock }          // shop and guests are exclusive (docs/12)
        step = .maintenance
    }
    private var refused: Set<String> = []
    private var visited: [DoorKind] = []     // areas already met in this journey (no repeats while others remain)

    /// Free place: joins at once. Full party: waits for `replace` (any guest may be replaced; the innkeeper never).
    func accept(_ id: String) {
        guard visitors.contains(id) else { return }
        if party.count < partyCap {
            party.append(PartyMember(id: id, hpFrac: 1)); joinedIds.insert(id)
            CodexRecord.meet(id)
            keepGiantFront()
            visitors.removeAll { $0 == id }
            log.append("\(BattleScene.specs[id]?.name ?? id)이(가) 파티에 합류했다")
        } else { joining = id; picking = nil }
    }

    func replace(at i: Int) {
        guard let id = joining, i < party.count, party[i].id != "innkeeper" else { return }   // the innkeeper is mandatory and can never leave
        let gone = BattleScene.specs[party[i].id]?.name ?? party[i].id
        refused.insert(party[i].id)      // a guest who left never returns this run
        party[i] = PartyMember(id: id, hpFrac: 1); joinedIds.insert(id)
        CodexRecord.meet(id)
        keepGiantFront()
        visitors.removeAll { $0 == id }
        joining = nil
        log.append("\(BattleScene.specs[id]?.name ?? id)이(가) \(gone) 대신 합류했다")
    }

    func cancelJoin() { joining = nil }

    func refuse(_ id: String) {
        refused.insert(id)
        visitors.removeAll { $0 == id }
        if joining == id { joining = nil }
    }

    /// 안내인: the first wave of a door is revealed (names of the foes).
    func foePreview(_ d: JourneyDoor) -> String? {
        guard ids.contains("guide") else { return nil }
        let enc = Self.encounter(night: night + 1, door: d)
        let names = (enc.waves.first ?? []).compactMap { BattleScene.specs[$0]?.name }
        return names.isEmpty ? nil : "안내인: " + Array(Set(names)).sorted().joined(separator: ", ")
    }

    func openDoors() {
        doors = drawDoors(night: night + 1, extra: Self.has("길잡이", ids) ? 1 : 0)
        step = .doors
    }

    func choose(_ d: JourneyDoor) {
        night += 1
        door = d
        if d.isFight, d.kind != .rest { visited.append(d.bossOf ?? d.kind) }
        picking = nil
        if d.kind == .mystery {
            eventId = EventData.events.randomElement()?.id; eventResult = nil
            log.append("\(night - 1)번째 밤은 수상한 문 너머에서 보냈다")
            step = .event
        } else if d.isFight { step = .fight }
        else {
            // resting room: no fight, big heal, then straight to the next doors
            for i in party.indices { party[i].hpFrac = min(1, party[i].hpFrac + 0.7) }
            log.append("\(night - 1)번째 밤은 촛불 켜진 방에서 쉬어 갔다")
            openDoors()
        }
    }

    // MARK: doors (areas). The name and hint only hint at the monster; they never name it.
    // To open a new area: add its monsters to BattleScene.variant, its waves to `encounter`, then set `open: true`.
    static let doorTable: [DoorKind: JourneyDoor] = [
        .graveyard: JourneyDoor(kind: .graveyard, name: "묘지", hint: "비뚤어진 묘비와 마른 바람. 어딘가에서 뼈 부딪히는 소리가 난다.",
                                reward: "소원 보상 3택1", isFight: true, healBonus: 0, extraChoice: true, zones: 1...1),
        .antNest: JourneyDoor(kind: .antNest, name: "개미굴", hint: "흙 냄새가 짙다. 땅 아래에서 작은 발소리가 끝없이 들린다.",
                              reward: "쉬는 시간 체력 회복 +25%", isFight: true, healBonus: 0.25, extraChoice: false, zones: 1...1),
        .wolfDen: JourneyDoor(kind: .wolfDen, name: "늑대의 방", hint: "짐승 냄새와 낮은 울음소리. 바닥에 깊은 발톱 자국.",
                              reward: "소원 보상 3택1 + 회복 +10%", isFight: true, healBonus: 0.1, extraChoice: true, zones: 1...2),
        .mushroom: JourneyDoor(kind: .mushroom, name: "버섯 숲", hint: "달콤하고 눅눅한 냄새. 발밑에서 포자가 폴폴 피어오른다.",
                               reward: "소원 보상 3택1", isFight: true, healBonus: 0, extraChoice: true, zones: 1...1),
        .plains: JourneyDoor(kind: .plains, name: "거친 평야", hint: "노을빛 흙먼지. 멀리서 북소리와 거친 발소리가 다가온다.",
                             reward: "소원 보상 3택1", isFight: true, healBonus: 0, extraChoice: true, zones: 2...2),
        .mountain: JourneyDoor(kind: .mountain, name: "거친 산", hint: "붉은 바위벽에서 열기가 오른다. 하늘에서 큰 날갯짓 소리가 난다.",
                               reward: "소원 보상 3택1 + 회복 +10%", isFight: true, healBonus: 0.1, extraChoice: true, zones: 3...3),
        .dock: JourneyDoor(kind: .dock, name: "물 빠진 선착장", hint: "젖은 밧줄 소리. 말라붙은 바닥에 물 자국이 길게 이어진다.",
                           reward: "쉬는 시간 체력 회복 +25%", isFight: true, healBonus: 0.25, extraChoice: false, zones: 2...3),
        .clocktower: JourneyDoor(kind: .clocktower, name: "시계탑", hint: "멎은 초침 소리가 어딘가에서 한 번 울린다.",
                                 reward: "소원 보상 3택1", isFight: true, healBonus: 0, extraChoice: true, zones: 2...3),
        .abyss: JourneyDoor(kind: .abyss, name: "심연 입구", hint: "발아래에서 차가운 바람이 분다. 바닥이 보이지 않는다.",
                            reward: "소원 보상 3택1 + 회복 +10%", isFight: true, healBonus: 0.1, extraChoice: true, zones: 3...3),
        .dawn: JourneyDoor(kind: .dawn, name: "새벽 문", hint: "문틈으로 희미한 빛이 스며든다. 이 문 너머가 마지막이다.",
                           reward: "여관에 아침이 온다", isFight: true, healBonus: 0, extraChoice: false, zones: 3...3),
        .mystery: JourneyDoor(kind: .mystery, name: "수상한 문", hint: "손잡이가 따뜻하다. 안에서 누군가 웃는 소리가 난다.",
                              reward: "싸움 없음 · 도박·거래·휴식 중 하나", isFight: false, healBonus: 0, extraChoice: false, zones: 1...3),
        .rest: JourneyDoor(kind: .rest, name: "촛불 켜진 방", hint: "싸움 없이 쉴 수 있는 방. 이번 밤은 지나간다.",
                           reward: "체력 +70% 회복, 보상 없음", isFight: false, healBonus: 0, extraChoice: false, zones: 1...3),
    ]

    /// Nights 4, 8 and 11: one guardian door for the area just fought. Night 12: the dawn door. Other nights: up to 3 doors of the next night's zone
    /// (rest room only on the 2nd and 3rd night of a zone; areas already met are skipped while enough others remain).
    static let eliteNights: Set<Int> = [2, 3, 6, 7, 10]
    static let eliteAbilities: [(id: String, name: String)] = [("barrier", "방벽"), ("charge", "돌진"), ("summon", "소환"), ("rage", "격노")]

    func drawDoors(night next: Int, extra: Int = 0) -> [JourneyDoor] {
        if next == Self.totalNights { return [Self.doorTable[.dawn]!] }
        if Self.roomBossNights.contains(next) {
            let area = visited.last ?? .graveyard
            let name = Self.doorTable[area]?.name ?? ""
            return [JourneyDoor(kind: .guardian, name: "\(name)의 문지기", hint: "이 구역의 마지막 문. 지금까지 만난 것들의 주인이 기다린다.",
                                reward: "소원 보상 3택1", isFight: true, healBonus: 0.1, extraChoice: true, zones: 1...3, bossOf: area)]
        }
        let zone = Self.zone(of: next)
        let pos = (next - 1) % 4          // 0 = first night of the zone
        var pool = DoorKind.allCases.compactMap { Self.doorTable[$0] }
            .filter { $0.open && $0.kind != .guardian && $0.kind != .dawn && $0.kind != .mystery && $0.zones.contains(zone) && ($0.kind != .rest || pos >= 1) }
        let fresh = pool.filter { !visited.contains($0.kind) }
        if fresh.filter({ $0.kind != .rest }).count >= 2 { pool = fresh }
        var drawn = Array(pool.shuffled().prefix(3 + extra))
        // 붉은 문 (docs/16 #1): elite nights only, at most one of the doors, shown in advance. Takes priority over the mystery door.
        var hasElite = false
        if Self.eliteNights.contains(next), Double.random(in: 0..<1) < 0.7,
           let i = drawn.indices.filter({ drawn[$0].kind != .rest }).randomElement() {
            let ability = Self.eliteAbilities.randomElement()!
            drawn[i].elite = ability.id
            drawn[i].name = "붉은 문 · " + drawn[i].name
            drawn[i].reward = "정예 · \(ability.name) · 소품 3택1 · 골드 +50%"
            hasElite = true
        }
        // 수상한 문: 35% of ordinary nights, takes the last slot so the number of doors stays the same
        if !hasElite, Double.random(in: 0..<1) < 0.35, let m = Self.doorTable[.mystery] {
            if drawn.count >= 3 { drawn[drawn.count - 1] = m } else { drawn.append(m) }
        }
        return drawn
    }

    // MARK: save / resume (docs/13). Saved at every stop except the title card of night 1; a fight in progress restarts from its beginning.
    private struct Save: Codable {
        var step: Step, night: Int, party: [PartyMember], buffs: Buffs, door: JourneyDoor?, doors: [JourneyDoor], rewards: [RewardKind]
        var visitors: [String], refused: [String], visited: [DoorKind], fulfilled: [String], newWishes: [String], log: [String]
        var rewardOpts: [String]?, rerolled: Bool?, rerolls: Int?, gold: Int?, noShopStreak: Int?, shopOpen: Bool?, relics: [String]?, ruleCards: [String]?, stock: [String]?, shelfOrder: [String]?, level: Int?, joined: [String]?, eventId: String?, eventResult: String?, schemaVersion: Int?, appliedTx: [String]?   // optional: older saves still load
    }
    static let schemaVersion = 2          // 1 = no version field (older saves). Unknown newer versions are not loaded.
    private static let saveKey = "journeySave.v1"
    static var hasSave: Bool { UserDefaults.standard.data(forKey: saveKey) != nil }
    static func clearSave() { UserDefaults.standard.removeObject(forKey: saveKey) }
    private func dropSave() { if !sandbox { Self.clearSave() } }
    private var restoring = false

    private func autosave() {
        guard !sandbox, !restoring, step != .prepare, step != .ended else { return }
        let s = Save(step: step, night: night, party: party, buffs: buffs, door: door, doors: doors, rewards: [], visitors: visitors,
                     refused: Array(refused), visited: visited, fulfilled: Array(fulfilled), newWishes: newWishes, log: log,
                     rewardOpts: rewardOptions, rerolled: rerolled, rerolls: rerollsUsed, gold: gold, noShopStreak: noShopStreak, shopOpen: shopOpen, relics: relics, ruleCards: ruleCards, stock: stock, shelfOrder: shelfOrder, level: level, joined: Array(joinedIds), eventId: eventId, eventResult: eventResult, schemaVersion: Self.schemaVersion, appliedTx: Array(appliedTx))
        if let data = try? JSONEncoder().encode(s) { UserDefaults.standard.set(data, forKey: Self.saveKey) }
    }

    /// Returns false when there is no readable save (the journey then stays as it is).
    @discardableResult
    func resume() -> Bool {
        guard let data = UserDefaults.standard.data(forKey: Self.saveKey), let s = try? JSONDecoder().decode(Save.self, from: data),
              (s.schemaVersion ?? 1) <= Self.schemaVersion, !s.party.isEmpty, s.party.allSatisfy({ BattleScene.specs[$0.id] != nil }) else { Self.clearSave(); return false }
        restoring = true
        night = s.night; party = s.party; buffs = s.buffs; door = s.door; doors = s.doors; rewards = s.rewards
        visitors = s.visitors; refused = Set(s.refused); visited = s.visited; fulfilled = Set(s.fulfilled); newWishes = s.newWishes; log = s.log
        rewardOptions = s.rewardOpts ?? []; rerollsUsed = s.rerolls ?? 0; rerolled = s.rerolled ?? false; gold = s.gold ?? 0; noShopStreak = s.noShopStreak ?? 0; shopOpen = s.shopOpen ?? false; relics = s.relics ?? []; ruleCards = s.ruleCards ?? []; stock = s.stock ?? []; shelfOrder = s.shelfOrder ?? (s.stock ?? []); level = s.level ?? 0; joinedIds = Set(s.joined ?? []); eventId = s.eventId; eventResult = s.eventResult; appliedTx = Set(s.appliedTx ?? [])
        picking = nil; joining = nil; cleared = false
        restoring = false
        if s.step == .reward && rewardOptions.isEmpty { rewardOptions = makeRewardOptions() }
        step = (s.step == .event && s.eventId == nil) ? .doors : s.step          // .fight restarts the night from its beginning (BattleScreen reacts to the change)
        return true
    }

    // MARK: shop (docs/12)
    var zone: Int { night <= 4 ? 1 : (night <= 8 ? 2 : 3) }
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
    /// 4 slot types (docs/12): cards (2 common + 1 rare), 1 relic (not owned), heal (small and big), 1 guest introduction.
    private func makeStock() -> [String] {
        let pool = offerableCards
        let common = pool.filter { !$0.rare && !$0.cursed }.shuffled().prefix(relics.contains("k_scale") ? 3 : 2).map { $0.id }
        let rare = weightedRare(pool.filter { $0.rare && !$0.cursed }, night: 3)
        let relic = offerableRelics.randomElement()?.id
        let guest = Self.guestPool.filter { !ids.contains($0) }.randomElement().map { "g_" + $0 }
        return common + [rare, relic].compactMap { $0 } + ["heal", "heal_big"] + [guest].compactMap { $0 }
    }
    func buy(_ id: String) {
        let before = effectiveBuffs; defer { noteDelta(before) }
        guard let i = stock.firstIndex(of: id), gold >= price(id), !appliedTx.contains("z\(zone).buy.\(id)") else { return }
        if id.hasPrefix("g_") && party.count >= partyCap { return }     // a full inn cannot take an introduced guest
        appliedTx.insert("z\(zone).buy.\(id)")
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
    private func healAll(_ f: CGFloat) { for i in party.indices where party[i].hpFrac > 0 { party[i].hpFrac = f < 0 ? max(0.1, party[i].hpFrac + f) : min(1, party[i].hpFrac + f) } }
    // MARK: 수상한 문 events (EventData.swift)
    func eventEnabled(_ o: EventOption) -> Bool {
        guard let id = eventId, eventResult == nil, gold >= o.cost else { return false }
        if id == "lost" && o.id == 0 { return party.count < partyCap && !Self.guestPool.filter({ !ids.contains($0) }).isEmpty }
        if id == "peddler" && o.id == 0 { return !ShopData.relics.filter({ !relics.contains($0.id) }).isEmpty }
        return true
    }
    func chooseEvent(_ o: EventOption) {
        guard let id = eventId, eventEnabled(o), appliedTx.insert("n\(night).event").inserted else { return }
        gold -= o.cost
        var r = ""
        switch (id, o.id) {
        case ("roulette", 0):
            if Bool.random() { gold += 60; r = "구슬이 금빛 칸에 멈췄다. 60골드를 땄다." } else { r = "구슬이 빈 칸에 멈췄다. 20골드를 잃었다." }
        case ("peddler", 0):
            if let rel = ShopData.relics.filter({ !relics.contains($0.id) }).randomElement() {
                relics.append(rel.id); healAll(-0.25); r = "소품 '\(rel.name)'을(를) 받았다. 전원 체력이 25% 줄었다."
            }
        case ("peddler", 1): gold += 35; r = "35골드를 받았다."
        case ("bed", 0): healAll(0.5); r = "푹 잤다. 전원 체력 50% 회복."
        case ("bed", 1): buffs.attack += 0.06; r = "눈을 붙이지 않고 칼을 갈았다. 공격 +6%."
        case ("well", 0):
            if Bool.random() { buffs.hp += 0.10; r = "우물이 따뜻해졌다. 체력 +10%." } else { healAll(-0.2); r = "차가운 손이 발목을 잡았다. 전원 체력이 20% 줄었다." }
        case ("cards", 0):
            if let c = ShopData.cards.filter({ !$0.rare && !$0.cursed }).randomElement() { applyCard(c); r = "카드 '\(c.name)' · \(c.text)" }
        case ("cards", 1):
            if let c = ShopData.cards.filter({ $0.rare }).randomElement() { applyCard(c); r = "희귀 카드 '\(c.name)' · \(c.text)" }
        case ("lost", 0):
            if let g = Self.guestPool.filter({ !ids.contains($0) }).randomElement() {
                visitors = [g]; accept(g); visitors = []; r = "\(BattleScene.specs[g]?.name ?? g)이(가) 파티에 합류했다."
            }
        case ("lost", 1): gold += 20; r = "손님은 감사 인사와 함께 20골드를 두고 갔다."
        case ("mirror", 0):
            if let c = ShopData.cards.filter({ $0.cursed }).randomElement() { applyCard(c); r = "저주 카드 '\(c.name)' · \(c.text)" }
        case ("mirror", 1): gold += 40; healAll(-0.15); r = "거울을 깼다. 40골드가 쏟아졌고 전원 체력이 15% 줄었다."
        case ("campfire", 0): healAll(0.3); gold += 20; r = "이야기를 들으며 쉬었다. 체력 30% 회복, 20골드."
        case ("campfire", 1): buffs.haste = max(Self.hasteFloor, buffs.haste - 0.04); r = "불씨를 얻었다. 공격 간격 -4%."
        default: r = "아무 일도 일어나지 않았다."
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
        case .firstRelic, .firstRoom:
            reset()
            for id in Array(visitors.prefix(Self.maxStartGuests)) { toggleStart(id) }
            startRelics = Array(ShopData.relics.shuffled().prefix(3).map { $0.id })
            if stage == .firstRoom { relics = Array(startRelics.prefix(1)) }
        case .firstNight:
            testParty(3)
            step = .fight
        case .fight(let kind):
            testNight((Self.firstZone(kind) - 1) * 4 + 2)
            door = Self.doorTable[kind]
            visited = [kind]
            step = .fight
        case .elite(let ability):
            testNight(3)
            door = Self.redDoor(.wolfDen, ability: ability)
            visited = [.wolfDen]
            step = .fight
        case .boss(let kind):
            testNight(kind == .dawn ? Self.totalNights : [4, 8, 11][Self.firstZone(kind) - 1])
            visited = [kind]
            door = drawDoors(night: night).first
            step = .fight
        case .rewardThree:
            testReward(["s_" + RewardKind.attack.rawValue, testCard { !$0.rare && !$0.cursed && $0.needsGuest == nil && $0.needsSynergy == nil }, testRelics(1).first])
        case .rewardFive:
            testReward([testCard { !$0.rare && !$0.cursed && $0.needsGuest == nil && $0.needsSynergy == nil },
                        testCard { $0.rare && !$0.cursed && $0.needsGuest == nil && $0.needsSynergy == nil },
                        testCard { $0.needsGuest != nil }, testCard { $0.cursed }, testRelics(1).first])
        case .rewardRelics:
            testReward(testRelics(3))
        case .recruitFree, .recruitFull:
            testNight(2)
            if stage == .recruitFree { testParty(3) }
            visitors = Array(Self.guestPool.filter { !ids.contains($0) }.shuffled().prefix(3))
            step = .maintenance
        case .lineup:
            testNight(2)
            step = .maintenance
        case .shop, .shopPoor:
            testNight(4)
            if stage == .shop { testParty(3) } else { gold = 10 }
            for i in party.indices { party[i].hpFrac = 0.5 }
            shopOpen = true
            stock = makeStock(); shelfOrder = stock
            step = .maintenance
        case .doors:
            testNight(2)
            doors = [Self.doorTable[.graveyard], Self.redDoor(.wolfDen, ability: "barrier"), Self.doorTable[.rest]].compactMap { $0 }
            step = .doors
        case .doorsFour:
            testNight(2)
            doors = [Self.doorTable[.antNest], Self.doorTable[.mushroom], Self.redDoor(.wolfDen, ability: "rage"), Self.doorTable[.mystery]].compactMap { $0 }
            step = .doors
        case .doorBoss:
            testNight(3)
            visited = [.graveyard]
            doors = drawDoors(night: 4)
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
        repGain = MetaProgress.score(nightsWon: kind == .cleared ? n : n - 1, wishes: 0, cleared: cleared)
        step = .ended
    }
}
