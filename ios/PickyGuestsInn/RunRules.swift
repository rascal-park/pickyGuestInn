import Foundation

// Roguelite run rules. Pure Swift (Foundation only) so `ios/verify-rules.sh` can test it.
// Design source of truth: docs/ROGUELITE_RUN_V1.md

// MARK: - Guest catalog

enum GuestTag: String {
    case fire, frost, light, sound, nature, hunt
}

enum GuestAbility: Equatable {
    case breath(range: Double, cooldown: Double, damage: Int, splash: Double)
    case bolt(range: Double, cooldown: Double, damage: Int)
    case frost(range: Double, factor: Double)
    case lantern(range: Double)
    case tempo(factor: Double)
    case herbs(repair: Int)

    var attacks: Bool {
        switch self {
        case .breath, .bolt: return true
        default: return false
        }
    }
}

enum Wish: Equatable {
    case quietNight
    case slow(Int)
    case kills(Int)
    case reveal(Int)
    case beside(Guest)
    case repair

    var text: String {
        switch self {
        case .quietNight: return "방해받지 않고 조용한 밤 보내기"
        case .slow(let n): return "한 밤에 적 \(n)마리 늦추기"
        case .kills(let n): return "한 밤에 \(n)마리 처치"
        case .reveal(let n): return "숨은 적 \(n)마리 드러내기"
        case .beside(let guest): return "\(guest.name) 옆에서 밤 보내기"
        case .repair: return "아침에 등불 고치기"
        }
    }
}

enum Relic: String, CaseIterable, Identifiable {
    case scale, ice, fletching, wick, score, pouch
    var id: Self { self }

    var name: String {
        switch self {
        case .scale: return "작은 비늘"
        case .ice: return "녹지 않는 얼음"
        case .fletching: return "깃털 화살"
        case .wick: return "등불 심지"
        case .score: return "낡은 악보"
        case .pouch: return "약초 주머니"
        }
    }

    var detail: String {
        switch self {
        case .scale: return "모든 공격 피해 +25%"
        case .ice: return "서리 감속이 더 강해져요"
        case .fletching: return "모든 공격 사거리 +15%"
        case .wick: return "방어선 근처의 숨은 적이 드러나요"
        case .score: return "모든 공격 재사용 15% 단축"
        case .pouch: return "등불 최대 내구도 +1"
        }
    }
}

struct GuestSpec {
    let tags: [GuestTag]
    let ability: GuestAbility
    /// Adjacent guests that stop this guest's ability for the night.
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
        case .dragon:
            return GuestSpec(tags: [.fire], ability: .breath(range: 174, cooldown: 0.88, damage: 21, splash: 53),
                             disturbedBy: [.bard, .guide], wish: .quietNight, relic: .scale)
        case .giant:
            return GuestSpec(tags: [.frost], ability: .frost(range: 168, factor: 0.53),
                             disturbedBy: [], wish: .slow(6), relic: .ice)
        case .hunt:
            return GuestSpec(tags: [.hunt], ability: .bolt(range: 253, cooldown: 1.11, damage: 24),
                             disturbedBy: [], wish: .kills(4), relic: .fletching)
        case .guide:
            return GuestSpec(tags: [.light], ability: .lantern(range: 145),
                             disturbedBy: [], wish: .reveal(2), relic: .wick)
        case .bard:
            return GuestSpec(tags: [.sound], ability: .tempo(factor: 0.7),
                             disturbedBy: [], wish: .beside(.hunt), relic: .score)
        case .rabbit:
            return GuestSpec(tags: [.nature], ability: .herbs(repair: 1),
                             disturbedBy: [], wish: .repair, relic: .pouch)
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
        case .slime: return "느리고 단단해요"
        case .imp: return "빠르게 몰려와요"
        case .moth: return "숨어 있어 빛으로 드러내야 해요"
        }
    }

    var hp: Int {
        switch self {
        case .slime: return 42
        case .imp: return 28
        case .moth: return 24
        }
    }

    var speed: Double {
        switch self {
        case .slime: return 96
        case .imp: return 150
        case .moth: return 117
        }
    }

    var warning: Double {
        switch self {
        case .slime: return 0.85
        case .imp: return 0.6
        case .moth: return 0.7
        }
    }

    /// Seconds until the next enemy appears after this one.
    var gap: Double {
        switch self {
        case .slime: return 1.18
        case .imp: return 0.8
        case .moth: return 1.0
        }
    }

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

// MARK: - One night of battle

struct NightBattle {
    enum State: Equatable { case fighting, won, lost }

    struct Foe: Identifiable {
        let id: Int
        let kind: EnemyKind
        var hp: Int
        var progress = 0.0
        var warning: Double?
        var slowed = false
        var revealed = false
        var countedSlow = false
        var countedReveal = false
        var flash = 0.0
        var point: InnPoint { InnBoard.point(at: progress) }
        var targetable: Bool { hp > 0 && (!kind.hidden || revealed) }
    }

    struct Shot: Identifiable {
        let id: Int
        let guest: Guest
        let origin: InnPoint
        let target: Int
        let damage: Int
        let splash: Double
        let travel: Double
        var destination: InnPoint
        var remaining: Double
        var progress: Double { 1 - remaining / travel }
    }

    struct Spark: Identifiable {
        enum Kind { case frost, hit, lantern, reveal }
        let id: Int
        let kind: Kind
        let point: InnPoint
        var remaining = 0.34
    }

    struct Caster {
        var cooldown = 0.0
        var cast = 0.0
        var recoil = 0.0
        var target: Int?
        var facing = 1.0
    }

    struct Tally: Equatable {
        var kills = 0
        var slowed = 0
        var revealed = 0
    }

    static let wickRange = 170.0
    static let iceFactor = 0.40

    let placement: [Guest: InnSlot]
    let relics: Set<Relic>
    let wave: [EnemyKind]
    let disturbed: Set<Guest>
    private(set) var state = State.fighting
    private(set) var elapsed = 0.0
    private(set) var spawned = 0
    private(set) var killed = 0
    private(set) var leaked = 0
    private(set) var health: Int
    private(set) var foes: [Foe] = []
    private(set) var shots: [Shot] = []
    private(set) var sparks: [Spark] = []
    private(set) var casters: [Guest: Caster] = [:]
    private(set) var tally: [Guest: Tally] = [:]
    private var nextSpawn = 0.35
    private var effectID = 0

    init(placement: [Guest: InnSlot], wave: [EnemyKind], relics: Set<Relic>, health: Int) {
        self.placement = placement
        self.wave = wave
        self.relics = relics
        self.health = health
        disturbed = NightBattle.disturbedGuests(in: placement)
        for guest in placement.keys {
            tally[guest] = Tally()
            if guest.spec.ability.attacks { casters[guest] = Caster() }
        }
        if wave.isEmpty || health <= 0 { state = health <= 0 ? .lost : .won }
    }

    static func disturbedGuests(in placement: [Guest: InnSlot]) -> Set<Guest> {
        var result = Set<Guest>()
        for (guest, slot) in placement {
            for other in guest.spec.disturbedBy {
                if let near = placement[other], near.isAdjacent(to: slot) { result.insert(guest) }
            }
        }
        return result
    }

    // MARK: Derived stats (shared with the scene for range circles)

    static func range(of guest: Guest, relics: Set<Relic>) -> Double? {
        let boost = relics.contains(.fletching) ? 1.15 : 1
        switch guest.spec.ability {
        case let .breath(range, _, _, _): return range * boost
        case let .bolt(range, _, _): return range * boost
        case let .frost(range, _): return range
        case let .lantern(range): return range
        case .tempo, .herbs: return nil
        }
    }

    private func cooldown(of guest: Guest, base: Double) -> Double {
        var value = base
        if relics.contains(.score) { value *= 0.85 }
        guard let slot = placement[guest] else { return value }
        for (other, near) in placement where other != guest && near.isAdjacent(to: slot) && !disturbed.contains(other) {
            if case let .tempo(factor) = other.spec.ability { value *= factor }
        }
        return value
    }

    private func damage(_ base: Int) -> Int {
        relics.contains(.scale) ? Int((Double(base) * 1.25).rounded()) : base
    }

    // MARK: Simulation

    private mutating func newID() -> Int { effectID += 1; return effectID }

    private mutating func emit(_ kind: Spark.Kind, at point: InnPoint) {
        let id = newID()
        sparks.append(Spark(id: id, kind: kind, point: point))
    }

    mutating func step(_ dt: Double) {
        guard state == .fighting, dt > 0 else { return }
        elapsed += dt
        for i in sparks.indices { sparks[i].remaining -= dt }
        sparks.removeAll { $0.remaining <= 0 }

        while spawned < wave.count && elapsed >= nextSpawn {
            let kind = wave[spawned]
            spawned += 1
            foes.append(Foe(id: spawned, kind: kind, hp: kind.hp))
            nextSpawn += kind.gap
        }

        moveFoes(dt)
        advanceShots(dt)
        for guest in placement.keys.sorted(by: { $0.rawValue < $1.rawValue }) where casters[guest] != nil {
            aim(guest, dt)
        }

        for i in foes.indices {
            guard foes[i].hp > 0, let warning = foes[i].warning, warning <= 0 else { continue }
            foes[i].hp = 0
            leaked += 1
            health -= 1
            emit(.lantern, at: InnBoard.destination)
            if health == 0 { break }
        }
        foes.removeAll { $0.hp == 0 }
        if health <= 0 { state = .lost }
        else if killed + leaked == wave.count { state = .won }
    }

    private mutating func moveFoes(_ dt: Double) {
        let frostFactor: Double? = relics.contains(.ice) ? Self.iceFactor : nil
        for i in foes.indices {
            let point = foes[i].point
            var slowFactor = 1.0
            var slower: Guest?
            var revealer: Guest?
            for (guest, slot) in placement where !disturbed.contains(guest) {
                switch guest.spec.ability {
                case let .frost(range, factor) where !foes[i].kind.flying && slot.point.distance(to: point) <= range:
                    slowFactor = min(slowFactor, frostFactor ?? factor)
                    slower = slower ?? guest
                case let .lantern(range) where foes[i].kind.hidden && slot.point.distance(to: point) <= range:
                    revealer = revealer ?? guest
                default: break
                }
            }
            let wick = relics.contains(.wick) && foes[i].kind.hidden && InnBoard.destination.distance(to: point) <= Self.wickRange
            // Once lit, a hidden enemy stays visible so shots in flight still land.
            let revealed = foes[i].revealed || revealer != nil || wick
            if revealed && !foes[i].countedReveal {
                foes[i].countedReveal = true
                emit(.reveal, at: point)
                if let revealer { tally[revealer]?.revealed += 1 }
            }
            foes[i].revealed = revealed
            let slowed = slowFactor < 1
            if slowed && !foes[i].slowed { emit(.frost, at: point) }
            if slowed && !foes[i].countedSlow, let slower {
                foes[i].countedSlow = true
                tally[slower]?.slowed += 1
            }
            foes[i].slowed = slowed
            foes[i].flash = max(0, foes[i].flash - dt)
            if let warning = foes[i].warning {
                foes[i].warning = warning - dt
            } else {
                foes[i].progress = min(InnBoard.length, foes[i].progress + dt * foes[i].kind.speed * slowFactor)
                if foes[i].progress == InnBoard.length { foes[i].warning = foes[i].kind.warning }
            }
        }
    }

    private mutating func advanceShots(_ dt: Double) {
        for i in shots.indices {
            shots[i].remaining -= dt
            if let target = foes.first(where: { $0.id == shots[i].target && $0.hp > 0 }) {
                shots[i].destination = target.point
            }
            guard shots[i].remaining <= 0 else { continue }
            let shot = shots[i]
            for j in foes.indices where foes[j].targetable {
                let point = foes[j].point
                let direct = foes[j].id == shot.target
                guard direct || (shot.splash > 0 && point.distance(to: shot.destination) <= shot.splash) else { continue }
                foes[j].hp = max(0, foes[j].hp - shot.damage)
                foes[j].flash = 0.14
                emit(.hit, at: point)
                if foes[j].hp == 0 {
                    killed += 1
                    tally[shot.guest]?.kills += 1
                }
            }
        }
        shots.removeAll { $0.remaining <= 0 }
    }

    private mutating func aim(_ guest: Guest, _ dt: Double) {
        guard var caster = casters[guest], let slot = placement[guest] else { return }
        defer { casters[guest] = caster }
        caster.cooldown = max(0, caster.cooldown - dt)
        caster.recoil = max(0, caster.recoil - dt)
        guard !disturbed.contains(guest) else { return }

        let profile: (cooldown: Double, damage: Int, splash: Double, travel: Double, windup: Double)
        switch guest.spec.ability {
        case let .breath(_, cd, dmg, sp): profile = (cd, dmg, sp, 0.29, 0.26)
        case let .bolt(_, cd, dmg): profile = (cd, dmg, 0, 0.25, 0.18)
        default: return
        }
        let range = Self.range(of: guest, relics: relics) ?? 0

        if let target = caster.target {
            caster.cast = max(0, caster.cast - dt)
            guard caster.cast == 0 else { return }
            if let foe = foes.first(where: { $0.id == target && $0.targetable }) {
                let id = newID()
                let shot = Shot(id: id, guest: guest, origin: slot.point, target: target,
                                damage: damage(profile.damage), splash: profile.splash, travel: profile.travel,
                                destination: foe.point, remaining: profile.travel)
                shots.append(shot)
                caster.recoil = 0.4
            } else {
                caster.cooldown = 0
            }
            caster.target = nil
            return
        }
        let preferHidden: Bool
        if case .bolt = guest.spec.ability { preferHidden = true } else { preferHidden = false }
        let candidates = foes.filter { $0.targetable && $0.point.distance(to: slot.point) <= range }
        guard caster.cooldown == 0, let foe = candidates.max(by: { a, b in
            if preferHidden && a.kind.hidden != b.kind.hidden { return !a.kind.hidden }
            return a.progress < b.progress
        }) else { return }
        caster.facing = foe.point.x < slot.point.x ? -1 : 1
        caster.cast = profile.windup
        caster.cooldown = cooldown(of: guest, base: profile.cooldown)
        caster.target = foe.id
    }
}

// MARK: - The run

struct NightReport: Equatable {
    var night = 0
    var won = false
    var killed = 0
    var leaked = 0
    var repaired = 0
    var silver = 0
    var wishes: [Guest] = []
}

struct RunState {
    enum Phase: Equatable { case day, night, morning, cleared, failed }

    static let nights = 3
    static let baseHealth = 5
    static let startingGuests: [Guest] = [.dragon, .giant]
    static let startingRooms: Set<InnSlot> = [
        InnSlot(row: 1, column: 1), InnSlot(row: 1, column: 2), InnSlot(row: 1, column: 3),
        InnSlot(row: 2, column: 1), InnSlot(row: 2, column: 2), InnSlot(row: 2, column: 3)
    ]
    static let skipSilver = 2
    static let cleanNightSilver = 2

    let seed: UInt64
    private(set) var night = 1
    private(set) var phase = Phase.day
    private(set) var guests: [Guest] = RunState.startingGuests
    private(set) var placement: [Guest: InnSlot] = [:]
    private(set) var rooms: Set<InnSlot> = RunState.startingRooms
    private(set) var relics: [Relic] = []
    private(set) var departed: [Guest] = []
    private(set) var wishesMet: Set<Guest> = []
    private(set) var health = RunState.baseHealth
    private(set) var silver = 0
    private(set) var offer: [Guest] = []
    private(set) var schedule: [[EnemyKind]] = []
    private(set) var report: NightReport?
    private var roomsBought = 0
    private var random: RunRandom

    init(seed: UInt64) {
        self.seed = seed
        random = RunRandom(seed: seed)
        schedule = makeSchedule()
    }

    var maxHealth: Int { Self.baseHealth + (relics.contains(.pouch) ? 1 : 0) }
    var tonight: [EnemyKind] { schedule.indices.contains(night - 1) ? schedule[night - 1] : [] }
    var roomCost: Int { 3 + roomsBought * 2 }
    var relicSet: Set<Relic> { Set(relics) }
    var unplaced: [Guest] { guests.filter { placement[$0] == nil } }
    var canBegin: Bool { phase == .day && offer.isEmpty && !guests.isEmpty && unplaced.isEmpty }
    var farewells: [Guest] { guests.filter { wishesMet.contains($0) } }
    /// Passing on the draft is only allowed while someone is left to defend the inn.
    var canSkipOffer: Bool { phase == .day && !offer.isEmpty && !guests.isEmpty }

    // MARK: Day

    mutating func place(_ guest: Guest, in slot: InnSlot) {
        guard phase == .day, guests.contains(guest), rooms.contains(slot) else { return }
        if let occupant = placement.first(where: { $0.value == slot })?.key, occupant != guest {
            placement[occupant] = placement[guest]
        }
        placement[guest] = slot
    }

    mutating func unplace(_ guest: Guest) {
        guard phase == .day else { return }
        placement[guest] = nil
    }

    @discardableResult
    mutating func openRoom(_ slot: InnSlot) -> Bool {
        guard phase == .day, InnBoard.slots.contains(slot), !rooms.contains(slot), silver >= roomCost else { return false }
        silver -= roomCost
        roomsBought += 1
        rooms.insert(slot)
        return true
    }

    mutating func welcome(_ guest: Guest) {
        guard phase == .day, offer.contains(guest) else { return }
        guests.append(guest)
        offer = []
    }

    mutating func skipOffer() {
        guard canSkipOffer else { return }
        offer = []
        silver += Self.skipSilver
    }

    func battle() -> NightBattle? {
        guard canBegin else { return nil }
        return NightBattle(placement: placement, wave: tonight, relics: relicSet, health: health)
    }

    mutating func beginNight() {
        guard canBegin else { return }
        phase = .night
    }

    // MARK: Morning

    mutating func finish(_ battle: NightBattle) {
        guard phase == .night, battle.state != .fighting else { return }
        var result = NightReport(night: night, won: battle.state == .won, killed: battle.killed, leaked: battle.leaked)
        health = max(0, battle.health)
        silver += battle.killed
        result.silver = battle.killed
        guard result.won else {
            report = result
            phase = .failed
            return
        }
        if battle.leaked == 0 {
            silver += Self.cleanNightSilver
            result.silver += Self.cleanNightSilver
        }
        for guest in guests {
            if case let .herbs(amount) = guest.spec.ability, placement[guest] != nil {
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

    private func wishMet(_ guest: Guest, in battle: NightBattle) -> Bool {
        guard let slot = placement[guest] else { return false }
        let tally = battle.tally[guest] ?? NightBattle.Tally()
        switch guest.spec.wish {
        case .quietNight: return !battle.disturbed.contains(guest)
        case .slow(let n): return tally.slowed >= n
        case .kills(let n): return tally.kills >= n
        case .reveal(let n): return tally.revealed >= n
        case .beside(let other): return placement[other].map { $0.isAdjacent(to: slot) } ?? false
        case .repair: return false // granted when the repair happens
        }
    }

    mutating func farewell(_ guest: Guest) {
        guard phase == .morning, wishesMet.contains(guest), let index = guests.firstIndex(of: guest) else { return }
        guests.remove(at: index)
        placement[guest] = nil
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

    private mutating func makeSchedule() -> [[EnemyKind]] {
        let specials = random.shuffled([EnemyKind.imp, .moth])
        let a = specials[0], b = specials[1]
        let nights: [[EnemyKind]] = [
            Array(repeating: .slime, count: 7),
            Array(repeating: .slime, count: 6) + Array(repeating: a, count: 4),
            Array(repeating: .slime, count: 5) + Array(repeating: a, count: 3) + Array(repeating: b, count: 4)
        ]
        var result: [[EnemyKind]] = []
        for wave in nights {
            let rest = Array(wave.dropFirst())
            result.append([.slime] + random.shuffled(rest))
        }
        return result
    }

    private mutating func makeOffer() -> [Guest] {
        let pool = Guest.allCases.filter { !guests.contains($0) && !departed.contains($0) }
        var picks = Array(random.shuffled(pool).prefix(3))
        let needsLight = tonight.contains(where: { $0.hidden })
            && !guests.contains(.guide) && !relics.contains(.wick)
        if needsLight, pool.contains(.guide), !picks.contains(.guide) {
            if picks.count == 3 { picks[random.below(3)] = .guide } else { picks.append(.guide) }
        }
        return picks
    }
}
