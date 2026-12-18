import Foundation

enum Guest: String, CaseIterable, Identifiable {
    case hunt, guide, giant, bard, dragon, rabbit
    case swordsman, witch, tailor, ferryman, courier, potter, librarian, bathkeeper, cook, clockmaker
    var id: Self { self }

    var name: String {
        switch self {
        case .hunt: return "길숲 사냥꾼"
        case .guide: return "해골 안내원"
        case .giant: return "서리 거인"
        case .bard: return "유령 악사"
        case .dragon: return "잠꾸러기 아기용"
        case .rabbit: return "토끼 약초사"
        case .swordsman: return "잿빛 검사"
        case .witch: return "자두빛 마녀"
        case .tailor: return "여행 재단사"
        case .ferryman: return "나루 뱃사공"
        case .courier: return "바람길 집배원"
        case .potter: return "가마골 도공"
        case .librarian: return "은테 사서"
        case .bathkeeper: return "온천지기"
        case .cook: return "순례길 요리사"
        case .clockmaker: return "황동 시계공"
        }
    }

    var role: String {
        switch self {
        case .hunt: return "쇠뇌 · 원거리 공격"
        case .guide: return "등불 · 안개 탐지"
        case .giant: return "서리 · 범위 감속"
        case .bard: return "연주 · 이웃 지원"
        case .dragon: return "불숨결 · 범위 공격"
        case .rabbit: return "약초 · 여관 수리"
        case .swordsman: return "검 · 앞줄 막기"
        case .witch: return "주문 · 전체 공격"
        case .tailor: return "맞춤 옷 · 이웃 체력"
        case .ferryman: return "노 · 밀어내기"
        case .courier: return "편지 · 빠른 원거리"
        case .potter: return "흙 갑옷 · 앞줄 보호"
        case .librarian: return "고서 · 이웃 사거리"
        case .bathkeeper: return "온천물 · 전체 회복"
        case .cook: return "요리 · 수프 강화"
        case .clockmaker: return "태엽 · 전체 감속"
        }
    }

    var detail: String {
        switch self {
        case .hunt: return "안개 속 적이 등불에 드러나면 조준합니다."
        case .guide: return "숨은 적을 밝혀요. 아기용의 옆자리에서는 밝은 빛 때문에 불숨결이 멈춥니다."
        case .giant: return "서리 범위에 든 적을 늦춥니다. 불숨결의 사거리와 겹치면 서로 도울 수 있어요."
        case .bard: return "사냥꾼의 장전을 돕는 손님입니다. 용은 바로 옆의 연주를 달가워하지 않아요."
        case .dragon: return "사거리 안의 슬라임에게 불숨결을 뿜습니다. 편하게 쉬려면 고요한 자리가 필요해요."
        case .rabbit: return "아침에 약초 가방을 챙겨 여관을 돌봅니다."
        case .swordsman: return "앞줄에 서면 적의 공격을 칼로 받아 피해를 절반으로 줄여요."
        case .witch: return "보이는 모든 적에게 약한 주문을 걸어요. 시계 소리가 나면 주문이 흐트러져요."
        case .tailor: return "밤이 시작될 때 양옆 손님에게 맞춤 옷을 입혀 최대 체력을 늘려요."
        case .ferryman: return "앞의 적을 노로 쳐서 적 줄 맨 뒤로 밀어내요."
        case .courier: return "가볍고 빠른 편지 화살로 약한 적부터 맞혀요."
        case .potter: return "곁에 있으면 앞줄 손님이 받는 피해가 줄어요."
        case .librarian: return "책으로 거리를 재서 양옆 손님의 사거리를 늘려요. 책 옆의 불은 질색이에요."
        case .bathkeeper: return "온천물을 부어 다친 손님 모두를 조금씩 회복해요."
        case .cook: return "파티에 있으면 수프가 더 진하고 한 그릇 더 나와요. 숨 고르기 때도 든든히 먹여요."
        case .clockmaker: return "태엽을 감아 보이는 적 모두를 잠깐 느리게 해요. 악사의 연주는 시계를 망쳐요."
        }
    }

    var logicalHeight: Double {
        switch self {
        case .hunt: return 40
        case .guide: return 42
        case .giant: return 53
        case .bard: return 41
        case .dragon: return 30
        case .rabbit: return 39
        case .swordsman: return 42
        case .witch: return 43
        case .tailor: return 37
        case .ferryman: return 43
        case .courier: return 45
        case .potter: return 42
        case .librarian: return 41
        case .bathkeeper: return 42
        case .cook: return 43
        case .clockmaker: return 41
        }
    }
}

struct InnPoint: Equatable {
    var x: Double
    var y: Double

    func distance(to other: Self) -> Double { hypot(x - other.x, y - other.y) }

    func toward(_ other: Self, _ fraction: Double) -> Self {
        Self(x: x + (other.x - x) * fraction, y: y + (other.y - y) * fraction)
    }
}

struct InnSlot: Hashable, Identifiable {
    let row: Int
    let column: Int
    var id: String { name }
    var name: String { ["A", "B", "C", "D"][column] + String(row + 1) }
    var point: InnPoint {
        InnPoint(x: 465 + Double(108 * column + 72 * row),
                 y: 450 + Double(-24 * column + 45 * row))
    }
    func isAdjacent(to other: InnSlot) -> Bool {
        abs(row - other.row) + abs(column - other.column) == 1
    }
}

enum InnBoard {
    static let width = 1344.0
    static let height = 756.0
    static let slots = (0..<3).flatMap { row in (0..<4).map { InnSlot(row: row, column: $0) } }
    static let path: [InnPoint] = [
        .init(x: 355, y: 623), .init(x: 495, y: 617), .init(x: 660, y: 630),
        .init(x: 850, y: 570), .init(x: 1060, y: 478), .init(x: 1130, y: 421),
        .init(x: 1050, y: 370), .init(x: 962, y: 379)
    ]
    static let destination = path[path.count - 1]
    static let segments = zip(path, path.dropFirst()).map { ($0, $1, $0.distance(to: $1)) }
    static let length = segments.reduce(0) { $0 + $1.2 }

    static func point(at progress: Double) -> InnPoint {
        var remaining = progress
        for (start, end, length) in segments {
            if remaining <= length { return start.toward(end, remaining / length) }
            remaining -= length
        }
        return destination
    }
}

struct NightRules {
    enum State: Equatable { case fighting, won, lost }

    struct Slime: Identifiable {
        let id: Int
        var progress = 0.0
        var hp = 42
        var warning: Double?
        var slowed = false
        var counted = false
        var flash = 0.0
        var point: InnPoint { InnBoard.point(at: progress) }
    }

    struct Shot: Identifiable {
        let id: Int
        let target: Int
        let direction: Double
        var destination: InnPoint
        var remaining = 0.29
    }

    struct Spark: Identifiable {
        enum Kind { case frost, hit, lantern }
        let id: Int
        let kind: Kind
        let point: InnPoint
        var remaining = 0.34
    }

    static let wave = 7
    static let fullHealth = 4
    static let dragonRange = 174.0
    static let giantRange = 168.0

    let dragon: InnSlot
    let giant: InnSlot
    private(set) var state = State.fighting
    private(set) var elapsed = 0.0
    private(set) var spawned = 0
    private(set) var killed = 0
    private(set) var leaked = 0
    private(set) var slowed = 0
    private(set) var health = fullHealth
    private(set) var slimes: [Slime] = []
    private(set) var shots: [Shot] = []
    private(set) var sparks: [Spark] = []
    private(set) var facing = 1.0
    private(set) var cast = 0.0
    private(set) var recoil = 0.0
    private var target: Int?
    private var cooldown = 0.0
    private var nextSpawn = 0.35
    private var effectID = 0

    init?(dragon: InnSlot, giant: InnSlot) {
        guard dragon != giant, InnBoard.slots.contains(dragon), InnBoard.slots.contains(giant) else { return nil }
        self.dragon = dragon
        self.giant = giant
    }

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

        while spawned < Self.wave && elapsed >= nextSpawn {
            spawned += 1
            slimes.append(Slime(id: spawned))
            nextSpawn += 1.18
        }

        for i in slimes.indices {
            let inside = giant.point.distance(to: slimes[i].point) <= Self.giantRange
            if inside && !slimes[i].slowed {
                let point = slimes[i].point
                emit(.frost, at: point)
                if !slimes[i].counted {
                    slowed += 1
                    slimes[i].counted = true
                }
            }
            slimes[i].slowed = inside
            slimes[i].flash = max(0, slimes[i].flash - dt)
            if let warning = slimes[i].warning {
                slimes[i].warning = warning - dt
            } else {
                slimes[i].progress = min(InnBoard.length, slimes[i].progress + dt * 96 * (inside ? 0.53 : 1))
                if slimes[i].progress == InnBoard.length { slimes[i].warning = 0.85 }
            }
        }

        advanceShots(dt)
        aimDragon(dt)

        for i in slimes.indices {
            guard slimes[i].hp > 0, let warning = slimes[i].warning, warning <= 0 else { continue }
            slimes[i].hp = 0
            leaked += 1
            health -= 1
            emit(.lantern, at: InnBoard.destination)
            if health == 0 { break }
        }
        slimes.removeAll { $0.hp == 0 }
        if health == 0 { state = .lost }
        else if killed + leaked == Self.wave { state = .won }
    }

    private mutating func advanceShots(_ dt: Double) {
        for i in shots.indices {
            shots[i].remaining -= dt
            if let target = slimes.first(where: { $0.id == shots[i].target && $0.hp > 0 }) {
                shots[i].destination = target.point
            }
            guard shots[i].remaining <= 0 else { continue }
            let shot = shots[i]
            for j in slimes.indices where slimes[j].hp > 0 {
                let point = slimes[j].point
                guard slimes[j].id == shot.target || point.distance(to: shot.destination) <= 53 else { continue }
                slimes[j].hp = max(0, slimes[j].hp - 21)
                slimes[j].flash = 0.14
                emit(.hit, at: point)
                if slimes[j].hp == 0 { killed += 1 }
            }
        }
        shots.removeAll { $0.remaining <= 0 }
    }

    private mutating func aimDragon(_ dt: Double) {
        cooldown = max(0, cooldown - dt)
        recoil = max(0, recoil - dt)
        if let target {
            cast = max(0, cast - dt)
            guard cast == 0 else { return }
            if let slime = slimes.first(where: { $0.id == target && $0.hp > 0 }) {
                let id = newID()
                shots.append(Shot(id: id, target: target, direction: facing, destination: slime.point))
                recoil = 0.4
            } else {
                cooldown = 0
            }
            self.target = nil
            return
        }
        guard cooldown == 0,
              let slime = slimes.filter({ $0.hp > 0 && $0.point.distance(to: dragon.point) <= Self.dragonRange })
                .max(by: { $0.progress < $1.progress }) else { return }
        facing = slime.point.x < dragon.point.x ? -1 : 1
        cast = 0.26
        cooldown = 0.88
        target = slime.id
    }
}

struct TrainingPlan {
    let guide: InnSlot
    let dragon: InnSlot
    let hunter: InnSlot
    var disruptsDragon: Bool { guide.isAdjacent(to: dragon) }

    static func arrangement(besideDragon: Bool) -> Self {
        Self(guide: besideDragon ? InnSlot(row: 2, column: 1) : InnSlot(row: 1, column: 3),
             dragon: InnSlot(row: 2, column: 2), hunter: InnSlot(row: 1, column: 2))
    }
}
