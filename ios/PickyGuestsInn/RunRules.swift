import Foundation

// Roguelite run rules. Pure Swift (Foundation only) so `ios/verify-rules.sh` can test it.
// Design source of truth: docs/PARTY_BATTLE_V1.md (night battle) and docs/ROGUELITE_RUN_V1.md (run flow).

// MARK: - Guest catalog

enum GuestTag: String {
    case fire, frost, light, sound, nature, hunt, blade, magic, craft, water, kitchen, time
}

enum GuestAbility: Equatable {
    /// Hits the front enemy and chills it (enemy attacks slow down).
    case strike(damage: Int, cooldown: Double, reach: Int, chill: Double)
    /// Hits the first `hits` enemies.
    case breath(damage: Int, cooldown: Double, reach: Int, hits: Int)
    /// Hits one enemy anywhere: revealed hidden ones first, otherwise the weakest.
    case bolt(damage: Int, cooldown: Double, reach: Int)
    /// While standing, hidden enemies are revealed and every enemy takes `bonus` times damage.
    case lantern(bonus: Double)
    /// Neighbours in the line attack faster.
    case tempo(factor: Double)
    /// Heals the most hurt guest; repairs the lantern after a won night.
    case herbs(heal: Int, cooldown: Double, repair: Int)
    /// Hits the front enemy; while standing in front, takes `block` times damage.
    case parry(damage: Int, cooldown: Double, reach: Int, block: Double)
    /// Hits every visible enemy.
    case hex(damage: Int, cooldown: Double, reach: Int)
    /// At night start, both neighbours gain `bonus` max HP.
    case fitting(bonus: Int)
    /// Hits the front enemy and pushes it to the back of the enemy line.
    case shove(damage: Int, cooldown: Double, reach: Int)
    /// While standing, the front guest takes `armor` less damage per hit.
    case clay(armor: Int)
    /// Neighbours reach `reach` positions further.
    case lore(reach: Int)
    /// Heals every hurt guest.
    case spring(heal: Int, cooldown: Double)
    /// In the party: soup heals `soup` more, one more soup, bigger wave-break meal.
    case kitchen(soup: Int)
    /// Chills every visible enemy for `freeze` seconds.
    case stopwatch(cooldown: Double, freeze: Double)

    var attacks: Bool {
        switch self {
        case .strike, .breath, .bolt, .parry, .hex, .shove: return true
        default: return false
        }
    }

    /// Acts on a timer (shows a ready pose before acting).
    var timed: Bool {
        switch self {
        case .herbs, .spring, .stopwatch: return true
        default: return attacks
        }
    }

    var isLantern: Bool {
        if case .lantern = self { return true }
        return false
    }
}

enum Wish: Equatable {
    case quietNight
    case chill(Int)
    case kills(Int)
    case reveal(Int)
    case beside(Guest)
    case repair
    case front
    case unhurt
    case shoves(Int)
    case healed(Int)
    case soup

    var text: String {
        switch self {
        case .quietNight: return "방해받지 않고 조용한 밤 보내기"
        case .chill(let n): return "한 밤에 \(n)번 얼리기"
        case .kills(let n): return "한 밤에 \(n)마리 처치"
        case .reveal(let n): return "숨은 적 \(n)마리 드러내기"
        case .beside(let guest): return "\(guest.name) 옆에서 밤 보내기"
        case .repair: return "아침에 등불 고치기"
        case .front: return "앞줄에서 밤 끝까지 버티기"
        case .unhurt: return "아무도 쓰러지지 않은 밤"
        case .shoves(let n): return "한 밤에 \(n)번 밀어내기"
        case .healed(let n): return "한 밤에 체력 \(n) 회복시키기"
        case .soup: return "밤에 수프 대접하기"
        }
    }
}

enum Relic: String, CaseIterable, Identifiable {
    case scale, ice, fletching, wick, score, pouch
    case sheath, ink, cloth, rope, letter, jug, bookmark, towel, ladle, key
    var id: Self { self }

    var name: String {
        switch self {
        case .scale: return "작은 비늘"
        case .ice: return "녹지 않는 얼음"
        case .fletching: return "깃털 화살"
        case .wick: return "등불 심지"
        case .score: return "낡은 악보"
        case .pouch: return "약초 주머니"
        case .sheath: return "닳은 칼집"
        case .ink: return "자두빛 잉크"
        case .cloth: return "산호색 천"
        case .rope: return "젖은 노끈"
        case .letter: return "봉인 편지"
        case .jug: return "흙 물병"
        case .bookmark: return "낡은 책갈피"
        case .towel: return "따뜻한 수건"
        case .ladle: return "구리 국자"
        case .key: return "태엽 열쇠"
        }
    }

    var detail: String {
        switch self {
        case .scale: return "모든 공격 피해 +25%"
        case .ice: return "얼림이 더 오래가요"
        case .fletching: return "모든 공격 사거리 +1"
        case .wick: return "앞 두 자리에 온 숨은 적이 드러나요"
        case .score: return "모든 공격·회복 재사용 15% 단축"
        case .pouch: return "등불 최대 내구도 +1"
        case .sheath: return "앞줄 손님이 받는 피해 −1"
        case .ink: return "적이 체력 15% 줄어든 채로 나타나요"
        case .cloth: return "모든 손님 최대 체력 +6"
        case .rope: return "숨 고르기 회복 25% → 40%"
        case .letter: return "이긴 밤마다 은화 +3"
        case .jug: return "수프 회복 +8"
        case .bookmark: return "방 열기 비용 −2"
        case .towel: return "숨 고르기 때 쓰러진 손님이 체력 30%로 일어나요"
        case .ladle: return "밤마다 수프 한 그릇 더"
        case .key: return "모든 적의 공격 간격 +10%"
        }
    }
}

struct GuestSpec {
    let hp: Int
    let tags: [GuestTag]
    let ability: GuestAbility
    /// Neighbours in the line that stop this guest's ability.
    let disturbedBy: [Guest]
    let wish: Wish
    let relic: Relic
}

extension Guest {
    var spec: GuestSpec { GuestCatalog.spec(self) }
}

/// Adding a guest: add a `Guest` case, its entry here (the switch is exhaustive), and its frames.
enum GuestCatalog {
    static func spec(_ guest: Guest) -> GuestSpec {
        switch guest {
        case .giant:
            return GuestSpec(hp: 70, tags: [.frost], ability: .strike(damage: 9, cooldown: 1.5, reach: 2, chill: 2.5),
                             disturbedBy: [], wish: .chill(6), relic: .ice)
        case .dragon:
            return GuestSpec(hp: 34, tags: [.fire], ability: .breath(damage: 13, cooldown: 2.2, reach: 3, hits: 2),
                             disturbedBy: [.bard, .guide], wish: .quietNight, relic: .scale)
        case .hunt:
            return GuestSpec(hp: 28, tags: [.hunt], ability: .bolt(damage: 10, cooldown: 1.15, reach: 5),
                             disturbedBy: [], wish: .kills(4), relic: .fletching)
        case .guide:
            return GuestSpec(hp: 30, tags: [.light], ability: .lantern(bonus: 1.3),
                             disturbedBy: [], wish: .reveal(2), relic: .wick)
        case .bard:
            return GuestSpec(hp: 26, tags: [.sound], ability: .tempo(factor: 0.7),
                             disturbedBy: [], wish: .beside(.hunt), relic: .score)
        case .rabbit:
            return GuestSpec(hp: 26, tags: [.nature], ability: .herbs(heal: 7, cooldown: 3.2, repair: 1),
                             disturbedBy: [], wish: .repair, relic: .pouch)
        case .swordsman:
            return GuestSpec(hp: 44, tags: [.blade], ability: .parry(damage: 8, cooldown: 1.1, reach: 1, block: 0.5),
                             disturbedBy: [], wish: .front, relic: .sheath)
        case .witch:
            return GuestSpec(hp: 26, tags: [.magic], ability: .hex(damage: 4, cooldown: 2.4, reach: 4),
                             disturbedBy: [.clockmaker], wish: .kills(4), relic: .ink)
        case .tailor:
            return GuestSpec(hp: 24, tags: [.craft], ability: .fitting(bonus: 12),
                             disturbedBy: [], wish: .unhurt, relic: .cloth)
        case .ferryman:
            return GuestSpec(hp: 48, tags: [.water], ability: .shove(damage: 7, cooldown: 2.6, reach: 2),
                             disturbedBy: [], wish: .shoves(4), relic: .rope)
        case .courier:
            return GuestSpec(hp: 26, tags: [.hunt], ability: .bolt(damage: 6, cooldown: 0.85, reach: 4),
                             disturbedBy: [], wish: .kills(3), relic: .letter)
        case .potter:
            return GuestSpec(hp: 40, tags: [.craft], ability: .clay(armor: 1),
                             disturbedBy: [], wish: .beside(.bathkeeper), relic: .jug)
        case .librarian:
            return GuestSpec(hp: 24, tags: [.magic], ability: .lore(reach: 1),
                             disturbedBy: [.dragon], wish: .beside(.guide), relic: .bookmark)
        case .bathkeeper:
            return GuestSpec(hp: 34, tags: [.water], ability: .spring(heal: 5, cooldown: 5.0),
                             disturbedBy: [], wish: .healed(40), relic: .towel)
        case .cook:
            return GuestSpec(hp: 32, tags: [.kitchen], ability: .kitchen(soup: 10),
                             disturbedBy: [], wish: .soup, relic: .ladle)
        case .clockmaker:
            return GuestSpec(hp: 26, tags: [.time], ability: .stopwatch(cooldown: 6.0, freeze: 1.5),
                             disturbedBy: [.bard], wish: .chill(8), relic: .key)
        }
    }
}

// MARK: - Enemies

enum EnemyKind: String, CaseIterable {
    case slime, imp, moth

    var name: String {
        switch self {
        case .slime: return "이끼 슬라임"
        case .imp: return "버섯 도깨비"
        case .moth: return "달빛 나방"
        }
    }

    var hint: String {
        switch self {
        case .slime: return "앞줄을 들이받아요"
        case .imp: return "뒷줄을 노려요"
        case .moth: return "숨어 있어 빛이 필요해요"
        }
    }

    var hp: Int {
        switch self {
        case .slime: return 30
        case .imp: return 20
        case .moth: return 18
        }
    }

    var damage: Int {
        switch self {
        case .slime: return 4
        case .imp: return 4
        case .moth: return 5
        }
    }

    var cooldown: Double {
        switch self {
        case .slime: return 2.0
        case .imp: return 1.2
        case .moth: return 1.5
        }
    }

    /// How far back in the enemy line it can still attack from.
    var reach: Int {
        switch self {
        case .slime: return 2
        case .imp: return 3
        case .moth: return 4
        }
    }

    var targetsBack: Bool { self == .imp }
    var hidden: Bool { self == .moth }
    var flying: Bool { self == .moth }
}

// MARK: - Random

struct RunRandom {
    private var state: UInt64
    init(seed: UInt64) { state = seed }

    mutating func next() -> UInt64 {
        state &+= 0x9E37_79B9_7F4A_7C15
        var z = state
        z = (z ^ (z >> 30)) &* 0xBF58_476D_1CE4_E5B9
        z = (z ^ (z >> 27)) &* 0x94D0_49BB_1331_11EB
        return z ^ (z >> 31)
    }

    mutating func below(_ n: Int) -> Int {
        n <= 1 ? 0 : Int(next() % UInt64(n))
    }

    mutating func shuffled<T>(_ items: [T]) -> [T] {
        var result = items
        guard result.count > 1 else { return result }
        for i in stride(from: result.count - 1, to: 0, by: -1) {
            result.swapAt(i, below(i + 1))
        }
        return result
    }
}

// MARK: - One night: party (left) against waves of monsters (right)

struct PartyBattle {
    enum State: Equatable { case fighting, between, won, lost }

    struct Member {
        let guest: Guest
        let maxHP: Int
        var hp: Int
        var cooldown = 0.3
        var lunge = 0.0
        var alive: Bool { hp > 0 }
    }

    struct Foe: Identifiable {
        let id: Int
        let kind: EnemyKind
        var hp: Int
        var cooldown: Double
        var chill = 0.0
        var revealed = false
        var flash = 0.0
        var lunge = 0.0
        var hurt = 0.0
        var visible: Bool { !kind.hidden || revealed || flash > 0 }
    }

    struct Effect: Identifiable {
        enum Kind { case slash, fire, bolt, heal, bite, soup, hex, shove, frost }
        let id: Int
        let kind: Kind
        let guest: Guest?
        let foe: Int?
        let amount: Int
        var remaining = 0.7
    }

    struct Tally: Equatable {
        var kills = 0
        var chills = 0
        var revealed = 0
        var shoves = 0
        var healed = 0
    }

    static let breather = 0.25
    static let soupHeal = 12
    static let kitchenBreather = 0.15
    static let iceBoost = 1.6
    static let wickReach = 2

    let waves: [[EnemyKind]]
    let relics: Set<Relic>
    private(set) var lineup: [Guest]
    private(set) var members: [Guest: Member] = [:]
    private(set) var foes: [Foe] = []
    private(set) var wave = 0
    private(set) var state = State.fighting
    private(set) var disturbed: Set<Guest> = []
    private(set) var everDisturbed: Set<Guest> = []
    private(set) var tally: [Guest: Tally] = [:]
    private(set) var kills = 0
    /// Soups left tonight.
    private(set) var soupLeft = 1
    private(set) var soupServed = 0
    /// How much one soup heals tonight.
    let soupAmount: Int
    private(set) var effects: [Effect] = []
    private(set) var elapsed = 0.0
    private var nextID = 0

    init(lineup: [Guest], waves: [[EnemyKind]], relics: Set<Relic>) {
        self.lineup = lineup
        self.waves = waves
        self.relics = relics
        var kitchen = 0
        for guest in lineup {
            if case let .kitchen(extra) = guest.spec.ability { kitchen = max(kitchen, extra) }
        }
        soupAmount = Self.soupHeal + kitchen + (relics.contains(.jug) ? 8 : 0)
        soupLeft = 1 + (kitchen > 0 ? 1 : 0) + (relics.contains(.ladle) ? 1 : 0)
        for guest in lineup {
            let hp = guest.spec.hp + (relics.contains(.cloth) ? 6 : 0)
            members[guest] = Member(guest: guest, maxHP: hp, hp: hp)
            tally[guest] = Tally()
        }
        disturbed = PartyBattle.disturbedGuests(in: lineup)
        everDisturbed = disturbed
        for (i, guest) in lineup.enumerated() {
            guard case let .fitting(bonus) = guest.spec.ability, !disturbed.contains(guest) else { continue }
            for j in [i - 1, i + 1] where lineup.indices.contains(j) {
                guard let member = members[lineup[j]] else { continue }
                members[lineup[j]] = Member(guest: member.guest, maxHP: member.maxHP + bonus, hp: member.hp + bonus)
            }
        }
        if lineup.isEmpty {
            state = .lost
        } else if waves.isEmpty {
            state = .won
        } else {
            spawn()
        }
    }

    static func disturbedGuests(in lineup: [Guest]) -> Set<Guest> {
        var result = Set<Guest>()
        for (i, guest) in lineup.enumerated() {
            for j in [i - 1, i + 1] where lineup.indices.contains(j) {
                if guest.spec.disturbedBy.contains(lineup[j]) { result.insert(guest) }
            }
        }
        return result
    }

    var living: [Guest] { lineup.filter { members[$0]?.alive == true } }
    var soupUsed: Bool { soupLeft == 0 }
    private var hasKitchen: Bool { lineup.contains { if case .kitchen = $0.spec.ability { return true } else { return false } } }
    var fallen: Int { lineup.count - living.count }

    var lit: Bool {
        for guest in lineup where guest.spec.ability.isLantern {
            if members[guest]?.alive == true && !disturbed.contains(guest) { return true }
        }
        return false
    }

    // MARK: Commands

    /// Between waves the line can be rearranged (same guests, new order).
    mutating func reorder(_ newLineup: [Guest]) {
        guard state == .between, newLineup.count == lineup.count, Set(newLineup) == Set(lineup) else { return }
        lineup = newLineup
        disturbed = PartyBattle.disturbedGuests(in: lineup)
        everDisturbed.formUnion(disturbed)
    }

    mutating func continueWave() {
        guard state == .between else { return }
        state = .fighting
        spawn()
    }

    mutating func serveSoup() {
        guard soupLeft > 0, state == .fighting || state == .between else { return }
        soupLeft -= 1
        soupServed += 1
        for guest in living {
            guard var member = members[guest] else { continue }
            member.hp = min(member.maxHP, member.hp + soupAmount)
            members[guest] = member
            addEffect(.soup, guest: guest, foe: nil, amount: soupAmount)
        }
    }

    // MARK: Simulation

    private mutating func addEffect(_ kind: Effect.Kind, guest: Guest?, foe: Int?, amount: Int) {
        nextID += 1
        let id = nextID
        effects.append(Effect(id: id, kind: kind, guest: guest, foe: foe, amount: amount))
    }

    private mutating func spawn() {
        guard waves.indices.contains(wave) else { return }
        var made: [Foe] = []
        for (i, kind) in waves[wave].enumerated() {
            nextID += 1
            let hp = relics.contains(.ink) ? Int((Double(kind.hp) * 0.85).rounded()) : kind.hp
            made.append(Foe(id: nextID, kind: kind, hp: hp, cooldown: 0.6 + Double(i) * 0.25))
        }
        foes = made
    }

    private func tempo(_ guest: Guest) -> Double {
        var value = relics.contains(.score) ? 0.85 : 1
        guard let index = lineup.firstIndex(of: guest) else { return value }
        for j in [index - 1, index + 1] where lineup.indices.contains(j) {
            let other = lineup[j]
            guard members[other]?.alive == true, !disturbed.contains(other) else { continue }
            if case let .tempo(factor) = other.spec.ability { value *= factor }
        }
        return value
    }

    /// Extra reach from a librarian standing next to this guest.
    private func lore(_ guest: Guest) -> Int {
        var value = 0
        guard let index = lineup.firstIndex(of: guest) else { return value }
        for j in [index - 1, index + 1] where lineup.indices.contains(j) {
            let other = lineup[j]
            guard members[other]?.alive == true, !disturbed.contains(other) else { continue }
            if case let .lore(extra) = other.spec.ability { value += extra }
        }
        return value
    }

    private var lanternBonus: Double? {
        for guest in lineup {
            if case let .lantern(bonus) = guest.spec.ability { return bonus }
        }
        return nil
    }

    private func damage(_ base: Int, lit: Bool) -> Int {
        let scaled = relics.contains(.scale) ? Int((Double(base) * 1.25).rounded()) : base
        guard lit, let bonus = lanternBonus else { return scaled }
        return Int((Double(scaled) * bonus).rounded())
    }

    mutating func step(_ dt: Double) {
        guard state == .fighting, dt > 0 else { return }
        elapsed += dt
        for i in effects.indices { effects[i].remaining -= dt }
        effects.removeAll { $0.remaining <= 0 }
        for guest in lineup {
            if var member = members[guest] {
                member.lunge = max(0, member.lunge - dt)
                members[guest] = member
            }
        }
        for i in foes.indices {
            foes[i].lunge = max(0, foes[i].lunge - dt)
            foes[i].hurt = max(0, foes[i].hurt - dt)
        }

        // Light.
        let lightOn = lit
        let lantern = living.first(where: { $0.spec.ability.isLantern })
        for i in foes.indices {
            foes[i].flash = max(0, foes[i].flash - dt)
            let wick = relics.contains(.wick) && i < Self.wickReach
            if foes[i].kind.hidden && !foes[i].revealed && (lightOn || wick) {
                foes[i].revealed = true
                if lightOn, let lantern { tally[lantern]?.revealed += 1 }
            }
        }

        // Guests, front to back.
        for guest in lineup {
            guard var member = members[guest], member.alive, !disturbed.contains(guest) else { continue }
            let position = living.firstIndex(of: guest) ?? 0
            switch guest.spec.ability {
            case let .herbs(heal, cooldown, _), let .spring(heal, cooldown):
                member.cooldown -= dt
                if member.cooldown <= 0 {
                    var targets: [Guest] = []
                    var lowest = 2.0
                    for other in living {
                        guard let m = members[other], m.hp < m.maxHP else { continue }
                        if case .spring = guest.spec.ability {
                            targets.append(other)
                            continue
                        }
                        let ratio = Double(m.hp) / Double(m.maxHP)
                        if ratio < lowest {
                            lowest = ratio
                            targets = [other]
                        }
                    }
                    if targets.isEmpty {
                        member.cooldown = 0.3
                    } else {
                        for target in targets {
                            // The healer's own copy is written back below, so heal it there.
                            let current: Member? = target == guest ? member : members[target]
                            guard var other = current else { continue }
                            let before = other.hp
                            other.hp = min(other.maxHP, other.hp + heal)
                            if target == guest { member = other } else { members[target] = other }
                            tally[guest]?.healed += other.hp - before
                            addEffect(.heal, guest: target, foe: nil, amount: other.hp - before)
                        }
                        member.cooldown = cooldown * (relics.contains(.score) ? 0.85 : 1)
                        member.lunge = 0.3
                    }
                }
            case let .stopwatch(cooldown, freeze):
                member.cooldown -= dt
                if member.cooldown <= 0 {
                    let targets = foes.indices.filter { foes[$0].hp > 0 && foes[$0].visible }
                    if targets.isEmpty {
                        member.cooldown = 0.2
                    } else {
                        for index in targets {
                            if foes[index].chill == 0 { tally[guest]?.chills += 1 }
                            foes[index].chill = freeze * (relics.contains(.ice) ? Self.iceBoost : 1)
                            addEffect(.frost, guest: guest, foe: foes[index].id, amount: 0)
                        }
                        member.cooldown = cooldown * tempo(guest)
                        member.lunge = 0.35
                    }
                }
            case .strike, .breath, .bolt, .parry, .hex, .shove:
                member.cooldown -= dt
                if member.cooldown <= 0 {
                    attack(with: guest, member: &member, position: position, lightOn: lightOn)
                }
            case .lantern, .tempo, .fitting, .clay, .lore, .kitchen:
                break
            }
            members[guest] = member
        }
        foes.removeAll { $0.hp == 0 }

        // Monsters, front to back.
        for i in foes.indices {
            foes[i].chill = max(0, foes[i].chill - dt)
            foes[i].cooldown -= dt * (foes[i].chill > 0 ? 0.6 : 1)
            guard foes[i].cooldown <= 0 else { continue }
            let kind = foes[i].kind
            guard i < kind.reach else {
                foes[i].cooldown = 0.2
                continue
            }
            let line = living
            guard let target = kind.targetsBack ? line.last : line.first, var member = members[target] else { continue }
            let hit = incoming(kind.damage, to: target, front: target == line.first)
            member.hp = max(0, member.hp - hit)
            members[target] = member
            foes[i].cooldown = kind.cooldown * (relics.contains(.key) ? 1.1 : 1)
            foes[i].lunge = 0.35
            if kind.hidden { foes[i].flash = 0.8 }
            addEffect(.bite, guest: target, foe: foes[i].id, amount: hit)
        }

        if living.isEmpty {
            state = .lost
        } else if foes.isEmpty {
            wave += 1
            if wave >= waves.count {
                state = .won
            } else {
                let rest = (relics.contains(.rope) ? 0.4 : Self.breather) + (hasKitchen ? Self.kitchenBreather : 0)
                for guest in lineup {
                    guard var member = members[guest] else { continue }
                    if member.alive {
                        member.hp = min(member.maxHP, member.hp + Int((Double(member.maxHP) * rest).rounded()))
                    } else if relics.contains(.towel) {
                        member.hp = Int((Double(member.maxHP) * 0.3).rounded())
                    }
                    members[guest] = member
                }
                state = .between
            }
        }
    }

    private mutating func attack(with guest: Guest, member: inout Member, position: Int, lightOn: Bool) {
        let profile: (reach: Int, base: Int, cooldown: Double)
        switch guest.spec.ability {
        case let .strike(d, cd, r, _): profile = (r, d, cd)
        case let .breath(d, cd, r, _): profile = (r, d, cd)
        case let .bolt(d, cd, r): profile = (r, d, cd)
        case let .parry(d, cd, r, _): profile = (r, d, cd)
        case let .hex(d, cd, r): profile = (r, d, cd)
        case let .shove(d, cd, r): profile = (r, d, cd)
        default: return
        }
        let reach = profile.reach + (relics.contains(.fletching) ? 1 : 0) + lore(guest)
        guard position < reach else {
            member.cooldown = 0.2
            return
        }
        let targets = foes.indices.filter { foes[$0].hp > 0 && foes[$0].visible }
        guard let front = targets.first else {
            member.cooldown = 0.2
            return
        }
        let hits: [Int]
        let kind: Effect.Kind
        switch guest.spec.ability {
        case let .breath(_, _, _, count):
            hits = Array(targets.prefix(count))
            kind = .fire
        case .bolt:
            let hiddenOnes = targets.filter { foes[$0].kind.hidden }
            let pool = hiddenOnes.isEmpty ? targets : hiddenOnes
            var weakest = pool[0]
            for index in pool where foes[index].hp < foes[weakest].hp { weakest = index }
            hits = [weakest]
            kind = .bolt
        case .hex:
            hits = targets
            kind = .hex
        case .shove:
            hits = [front]
            kind = .shove
        default:
            hits = [front]
            kind = .slash
        }
        let amount = damage(profile.base, lit: lightOn)
        for index in hits {
            foes[index].hp = max(0, foes[index].hp - amount)
            foes[index].hurt = 0.15
            if case let .strike(_, _, _, chill) = guest.spec.ability {
                if foes[index].chill == 0 { tally[guest]?.chills += 1 }
                foes[index].chill = chill * (relics.contains(.ice) ? Self.iceBoost : 1)
            }
            addEffect(kind, guest: guest, foe: foes[index].id, amount: amount)
            if foes[index].hp == 0 {
                kills += 1
                tally[guest]?.kills += 1
            }
        }
        if case .shove = guest.spec.ability, foes[front].hp > 0, foes.filter({ $0.hp > 0 }).count > 1 {
            let pushed = foes.remove(at: front)
            foes.append(pushed)
            tally[guest]?.shoves += 1
        }
        member.cooldown = profile.cooldown * tempo(guest)
        member.lunge = 0.35
    }

    /// Damage a guest takes from one monster hit after guards and armour.
    private func incoming(_ base: Int, to guest: Guest, front: Bool) -> Int {
        var value = base
        guard front else { return value }
        if case let .parry(_, _, _, block) = guest.spec.ability, !disturbed.contains(guest) {
            value = Int((Double(value) * block).rounded())
        }
        if relics.contains(.sheath) { value -= 1 }
        let clay = living.contains { other in
            if case .clay = other.spec.ability { return !disturbed.contains(other) }
            return false
        }
        if clay { value -= 1 }
        return max(1, value)
    }
}

// MARK: - The run

struct NightReport: Equatable {
    var night = 0
    var won = false
    var killed = 0
    var fallen = 0
    var lanternLost = 0
    var repaired = 0
    var silver = 0
    var wishes: [Guest] = []
}

struct RunState {
    enum Phase: Equatable { case day, night, morning, cleared, failed }

    static let nights = 3
    static let baseHealth = 5
    /// The fixed party used by tests and practice; a real run picks its first guests from cards.
    static let startingGuests: [Guest] = [.giant, .dragon]
    static let startingPicks = 2
    static let startingCards = 4
    static let startingRooms = 3
    static let maxRooms = 5
    static let skipSilver = 2
    static let cleanNightSilver = 2
    static let lossPenalty = 2

    let seed: UInt64
    private(set) var night = 1
    private(set) var phase = Phase.day
    /// The party line, front first.
    private(set) var guests: [Guest] = []
    /// First guests still to choose before the first night.
    private(set) var startPicksLeft = 0
    private(set) var rooms = RunState.startingRooms
    private(set) var relics: [Relic] = []
    private(set) var departed: [Guest] = []
    private(set) var wishesMet: Set<Guest> = []
    private(set) var health = RunState.baseHealth
    private(set) var silver = 0
    private(set) var offer: [Guest] = []
    private(set) var schedule: [[[EnemyKind]]] = []
    private(set) var report: NightReport?
    private var roomsBought = 0
    private var random: RunRandom

    /// With a party the run starts with it; without one the player picks the first guests from cards.
    init(seed: UInt64, party: [Guest]? = nil) {
        self.seed = seed
        random = RunRandom(seed: seed)
        schedule = makeSchedule()
        if let party {
            guests = party
        } else {
            startPicksLeft = Self.startingPicks
            offer = makeStartingOffer()
        }
    }

    var choosingParty: Bool { startPicksLeft > 0 }

    /// While choosing the first party, the last pick must bring an attacker if there is none yet.
    func canWelcome(_ guest: Guest) -> Bool {
        guard phase == .day, offer.contains(guest), hasRoom else { return false }
        guard startPicksLeft == 1 else { return true }
        return guest.spec.ability.attacks || guests.contains(where: { $0.spec.ability.attacks })
    }

    var maxHealth: Int { Self.baseHealth + (relics.contains(.pouch) ? 1 : 0) }
    var tonight: [[EnemyKind]] { schedule.indices.contains(night - 1) ? schedule[night - 1] : [] }
    var roomCost: Int { max(1, 3 + roomsBought * 2 - (relics.contains(.bookmark) ? 2 : 0)) }
    var relicSet: Set<Relic> { Set(relics) }
    var hasRoom: Bool { guests.count < rooms }
    var canOpenRoom: Bool { phase == .day && rooms < Self.maxRooms && silver >= roomCost }
    var canBegin: Bool { phase == .day && offer.isEmpty && !guests.isEmpty && guests.count <= rooms }
    var farewells: [Guest] { guests.filter { wishesMet.contains($0) } }
    /// Passing on the draft is only allowed while someone is left to defend the inn.
    var canSkipOffer: Bool { phase == .day && !offer.isEmpty && !guests.isEmpty && !choosingParty }

    // MARK: Day

    mutating func move(_ guest: Guest, by offset: Int) {
        guard phase == .day, let index = guests.firstIndex(of: guest) else { return }
        let target = index + offset
        guard guests.indices.contains(target) else { return }
        guests.swapAt(index, target)
    }

    mutating func swap(_ a: Guest, _ b: Guest) {
        guard phase == .day, let i = guests.firstIndex(of: a), let j = guests.firstIndex(of: b) else { return }
        guests.swapAt(i, j)
    }

    @discardableResult
    mutating func openRoom() -> Bool {
        guard canOpenRoom else { return false }
        silver -= roomCost
        roomsBought += 1
        rooms += 1
        return true
    }

    mutating func welcome(_ guest: Guest) {
        guard canWelcome(guest) else { return }
        guests.append(guest)
        if startPicksLeft > 0 {
            startPicksLeft -= 1
            offer = startPicksLeft > 0 ? offer.filter { $0 != guest } : []
        } else {
            offer = []
        }
    }

    mutating func skipOffer() {
        guard canSkipOffer else { return }
        offer = []
        silver += Self.skipSilver
    }

    func battle() -> PartyBattle? {
        guard canBegin else { return nil }
        return PartyBattle(lineup: guests, waves: tonight, relics: relicSet)
    }

    mutating func beginNight() {
        guard canBegin else { return }
        phase = .night
    }

    // MARK: Morning

    mutating func finish(_ battle: PartyBattle) {
        guard phase == .night, battle.state == .won || battle.state == .lost else { return }
        if Set(battle.lineup) == Set(guests) { guests = battle.lineup }
        var result = NightReport(night: night, won: battle.state == .won, killed: battle.kills, fallen: battle.fallen)
        silver += battle.kills
        result.silver = battle.kills
        guard result.won else {
            health = max(0, health - Self.lossPenalty)
            result.lanternLost = Self.lossPenalty
            report = result
            phase = health == 0 || night >= Self.nights ? .failed : .morning
            return
        }
        if battle.fallen == 0 {
            silver += Self.cleanNightSilver
            result.silver += Self.cleanNightSilver
        }
        if relics.contains(.letter) {
            silver += 3
            result.silver += 3
        }
        for guest in guests {
            if case let .herbs(_, _, amount) = guest.spec.ability {
                let repaired = min(amount, maxHealth - health)
                if repaired > 0 {
                    health += repaired
                    result.repaired += repaired
                    if !wishesMet.contains(guest) { result.wishes.append(guest) }
                    wishesMet.insert(guest)
                }
            }
        }
        for guest in guests where !wishesMet.contains(guest) && wishMet(guest, in: battle) {
            wishesMet.insert(guest)
            result.wishes.append(guest)
        }
        report = result
        phase = night >= Self.nights ? .cleared : .morning
    }

    private func wishMet(_ guest: Guest, in battle: PartyBattle) -> Bool {
        let tally = battle.tally[guest] ?? PartyBattle.Tally()
        switch guest.spec.wish {
        case .quietNight: return !battle.everDisturbed.contains(guest)
        case .chill(let n): return tally.chills >= n
        case .kills(let n): return tally.kills >= n
        case .reveal(let n): return tally.revealed >= n
        case .beside(let other):
            guard let i = battle.lineup.firstIndex(of: guest), let j = battle.lineup.firstIndex(of: other) else { return false }
            return abs(i - j) == 1
        case .repair: return false // granted when the repair happens
        case .front: return battle.living.first == guest
        case .unhurt: return battle.fallen == 0
        case .shoves(let n): return tally.shoves >= n
        case .healed(let n): return tally.healed >= n
        case .soup: return battle.soupServed > 0
        }
    }

    mutating func farewell(_ guest: Guest) {
        guard phase == .morning, wishesMet.contains(guest), let index = guests.firstIndex(of: guest) else { return }
        guests.remove(at: index)
        departed.append(guest)
        let relic = guest.spec.relic
        if !relics.contains(relic) {
            relics.append(relic)
            if relic == .pouch { health = min(maxHealth, health + 1) }
        }
    }

    mutating func nextDay() {
        guard phase == .morning else { return }
        night += 1
        phase = .day
        report = nil
        offer = makeOffer()
    }

    // MARK: Generation

    private mutating func makeSchedule() -> [[[EnemyKind]]] {
        let specials = random.shuffled([EnemyKind.imp, .moth])
        let a = specials[0], b = specials[1]
        return [
            [[.slime, .slime], [.slime, .slime], [.slime, .slime, .slime]],
            [[.slime, .slime, a], [.slime, a, a], [.slime, .slime, a, a]],
            [[.slime, a, b], [.slime, a, a, b, b], [.slime, .slime, a, a, b, b]]
        ]
    }

    /// Four cards for the first party, at least two of them attackers so a fighting party is always possible.
    private mutating func makeStartingOffer() -> [Guest] {
        let fighters = random.shuffled(Guest.allCases.filter { $0.spec.ability.attacks })
        let rest = random.shuffled(Guest.allCases.filter { !fighters.prefix(2).contains($0) })
        return random.shuffled(Array(fighters.prefix(2)) + Array(rest.prefix(Self.startingCards - 2)))
    }

    private mutating func makeOffer() -> [Guest] {
        let pool = Guest.allCases.filter { !guests.contains($0) && !departed.contains($0) }
        var picks = Array(random.shuffled(pool).prefix(3))
        let needsLight = tonight.joined().contains(where: { $0.hidden })
            && !guests.contains(.guide) && !relics.contains(.wick)
        if needsLight, pool.contains(.guide), !picks.contains(.guide) {
            if picks.count == 3 { picks[random.below(3)] = .guide } else { picks.append(.guide) }
        }
        return picks
    }
}
