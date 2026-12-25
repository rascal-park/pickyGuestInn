import CoreGraphics
import Foundation

/// Moves of the bosses and the red-door elites (docs/game/08 §4). Data only: BattleScene shows the warning, waits `lead` seconds of battle time and then lands it.
/// Same numbers as tools/balance/sim.js (`--moves=plan`).
struct BossMove {
    /// Whom it is for. Chosen once, when the warning starts: whoever is marked is whoever is hit.
    /// `line`: one guest of the front row and whoever stands behind. `back`: the back row. `own`: the boss itself.
    enum Aim { case front, firstFront, line, back, weakest, anyone, two, everyone, sealable, pack, own, places(Int) }
    /// Shape of the warning on the floor.
    enum Mark { case hit, stop, spawn, shout }
    /// What is left behind when the move has landed. One per boss, so that each of them is remembered for something else.
    enum After { case none, melt, venom, burn, grip, drink, smoke, gust, shield, rewind }

    let name: String, lead: TimeInterval, aim: Aim, mark: Mark
    let pose: String                    // move sheet: cut 0-1 wind up, cut 2 lands, cut 3 recovers
    var mult: CGFloat = 0               // damage, times the boss's attack
    var runs = false                    // steps up to the target so that contact falls on the landing
    var splash: CGFloat = 1             // share of the damage for everyone after the first target
    var after = After.none
    var leaps = false                   // high arc on the way to the target
    var minion = "", share: CGFloat = 1 // who is called, and its share of the usual HP

    static let normal: TimeInterval = 1.0, heavy: TimeInterval = 1.4
    var isHeavy: Bool { lead > Self.normal }
    /// One guest takes the damage: a taunting guest stands in. 시간 정지 and 봉인 are not damage and go past.
    var canBeTaunted: Bool {
        guard mult > 0 else { return false }
        switch aim { case .firstFront, .line, .back, .weakest, .anyone: return true; default: return false }
    }

    private static func call(_ name: String, _ minion: String, _ share: CGFloat, count: Int = 1, pose: String = "summon") -> BossMove {
        BossMove(name: name, lead: normal, aim: .places(count), mark: .spawn, pose: pose, minion: minion, share: share)
    }

    /// 슬라임킹 has no timer: every fourth attack is one of these two, in turn.
    static let slam = BossMove(name: "내려치기", lead: normal, aim: .front, mark: .hit, pose: "slam", mult: 0.9, runs: true)
    static let leap = BossMove(name: "깔아뭉개기", lead: normal, aim: .back, mark: .hit, pose: "leap", mult: 1, runs: true, leaps: true)
    static let eliteCharge = BossMove(name: "돌진", lead: normal, aim: .firstFront, mark: .hit, pose: "attack", mult: 1.5, runs: true)
    static func eliteCall(_ id: String) -> BossMove { call("졸개 소환", id, 1, pose: "attack") }

    /// Seconds from one landing to the next. Nil = no timed move.
    static func every(_ boss: String, phase2: Bool, phase3: Bool = false) -> TimeInterval? {
        if phase3, boss == "dawn_guardian" { return 10 }
        let t: [String: (TimeInterval, TimeInterval)] = [
            "skeleton_captain": (9, 9), "ant_queen": (15, 10), "wolf_alpha": (8, 7), "mushroom_lord": (8, 7), "orc_chief": (10, 10),
            "nol_captain": (8, 7), "clock_keeper": (10, 8), "dragon_king": (14, 11), "abyss_being": (8, 8),
            "frost_stag": (9, 8), "puppet_master": (9, 8), "blank_archivist": (9, 8), "empty_butler": (11, 9), "dawn_guardian": (10, 20)]
        return t[boss].map { phase2 ? $0.1 : $0.0 }
    }

    /// Warning length of the first move of a turn: the turn starts that much before the timer runs out.
    static func lead(_ boss: String, phase2: Bool, phase3: Bool = false, n: Int = 1) -> TimeInterval { turn(boss, phase2: phase2, phase3: phase3, n: n).first?.lead ?? normal }

    /// Moves of one turn, one after the other. `n` counts the turns of the current phase from 1.
    static func turn(_ boss: String, phase2: Bool, phase3: Bool = false, n: Int) -> [BossMove] {
        let odd = n % 2 == 1
        switch boss {
        case "skeleton_captain":
            let sweep = BossMove(name: "방패 베기", lead: normal, aim: .front, mark: .hit, pose: "sweep", mult: 1, runs: true)
            if !odd { return [BossMove(name: "방패 세우기", lead: normal, aim: .own, mark: .shout, pose: "guard", after: .shield)] }
            return phase2 ? [sweep, call("해골 병사", "skeleton", 0.4)] : [sweep]
        case "ant_queen":
            let ants = call("일개미 호출", "ant", 0.7, count: 2)
            return phase2 ? [ants, BossMove(name: "산성 침", lead: normal, aim: .anyone, mark: .hit, pose: "spit", mult: 0.7, after: .melt)] : [ants]
        case "wolf_alpha":
            let bite = BossMove(name: "목덜미 물기", lead: normal, aim: .weakest, mark: .hit, pose: "bite", mult: 1.2, runs: true, after: .drink)
            return odd ? [call("새끼 늑대", "wolf_pup", 0.8, pose: "howl")] : [bite]
        case "mushroom_lord": return [BossMove(name: "포자", lead: normal, aim: phase2 ? .everyone : .two, mark: .hit, pose: "spore", mult: 0.25, after: .venom)]
        case "orc_chief": return [BossMove(name: "돌격", lead: heavy, aim: .line, mark: .hit, pose: "charge", mult: 1.4, runs: true, splash: 0.6)]
        case "nol_captain":
            if !odd { return [BossMove(name: "연막탄", lead: normal, aim: .two, mark: .stop, pose: "throw", after: .smoke)] }
            return phase2 ? [BossMove(name: "전원 돌격", lead: normal, aim: .pack, mark: .shout, pose: "call")] : [call("지원 사격", "nol_archer", 0.7, pose: "call")]
        case "clock_keeper":
            if phase2, !odd { return [BossMove(name: "태엽 되감기", lead: heavy, aim: .own, mark: .shout, pose: "wind", after: .rewind)] }
            return [BossMove(name: "시간 정지", lead: normal, aim: .anyone, mark: .stop, pose: "seal")]
        case "dragon_king":
            if !odd { return [BossMove(name: "날갯짓", lead: normal, aim: .everyone, mark: .stop, pose: "wing", after: .gust)] }
            return [BossMove(name: "브레스", lead: heavy, aim: phase2 ? .everyone : .front, mark: .hit, pose: "breath", mult: 1.15, after: .burn)]
        case "abyss_being":
            let tentacle = BossMove(name: "촉수", lead: heavy, aim: .anyone, mark: .hit, pose: "tentacle", mult: 1.1, after: .grip)
            return n % 2 == 0 ? [tentacle, call("눈알", "eyeball", 0.7, pose: "darkness")] : [tentacle]
        case "frost_stag":
            if !odd { return [BossMove(name: "눈보라", lead: normal, aim: phase2 ? .everyone : .two, mark: .stop, pose: "storm", after: .gust)] }
            return [BossMove(name: "뿔 들이받기", lead: heavy, aim: .line, mark: .hit, pose: "charge", mult: 1.3, runs: true, splash: 0.6)]
        case "puppet_master":
            if !odd { return [BossMove(name: "막 내리기", lead: normal, aim: .front, mark: .hit, pose: "curtain", mult: 0.9)] }
            let bind = BossMove(name: "실 묶기", lead: heavy, aim: .anyone, mark: .hit, pose: "bind", mult: 1, after: .grip)
            return phase2 ? [bind, call("줄 인형", "puppet", 0.5, pose: "bind")] : [bind]
        case "blank_archivist":
            if !odd { return [BossMove(name: "책장 넘기기", lead: normal, aim: .two, mark: .stop, pose: "turn", after: .smoke)] }
            return [BossMove(name: "이름 지우기", lead: normal, aim: phase2 ? .everyone : .front, mark: .hit, pose: "erase", mult: phase2 ? 0.75 : 1)]
        case "empty_butler":
            if !odd { return [BossMove(name: "이불 덮기", lead: normal, aim: .two, mark: .hit, pose: "sheet", mult: 0.6, after: .grip)] }
            return [call("퇴실 거부", "walking_bag", 0.7, count: phase2 ? 2 : 1, pose: "bell")]
        case "dawn_guardian":
            if phase3, odd { return [BossMove(name: "닫히는 문", lead: heavy, aim: .everyone, mark: .hit, pose: "close", mult: 0.6)] }
            return phase2 ? [BossMove(name: "봉인", lead: heavy, aim: .sealable, mark: .stop, pose: "seal")] : [call("문 수호 졸개", "skeleton", 0.7)]
        default: return []
        }
    }

    /// The newest bosses have no effects of their own yet: they borrow those of a boss that fights alike.
    static func look(_ boss: String) -> String {
        ["frost_stag": "orc_chief", "puppet_master": "skeleton_captain", "blank_archivist": "abyss_being", "empty_butler": "nol_captain"][boss] ?? boss
    }

    /// What changes in the second phase: one line under the boss bar.
    static func phaseNote(_ boss: String) -> String {
        ["slime_king": "작은 슬라임으로 갈라졌다", "skeleton_captain": "해골 병사를 부른다", "ant_queen": "산성 침을 뱉는다", "wolf_alpha": "새끼를 더 자주 부른다",
         "mushroom_lord": "포자가 전원에게 퍼진다", "orc_chief": "공격이 빨라졌다", "nol_captain": "졸개들을 돌격시킨다", "clock_keeper": "시간을 더 자주 멈춘다",
         "dragon_king": "브레스가 전원에게 닿는다", "abyss_being": "어둠 속이라 공격이 빗나간다",
         "frost_stag": "눈보라가 전원을 덮는다", "puppet_master": "줄 인형을 부른다", "blank_archivist": "이름 지우기가 전원에게 닿는다", "empty_butler": "종을 울릴 때마다 가방이 둘씩 온다", "dawn_guardian": "동료를 봉인한다"][boss] ?? "분노"
    }

    /// Gatekeeper door: what to prepare for, without the name.
    static func doorHint(_ boss: String) -> String {
        ["skeleton_captain": "방패에 쓸린 자국이 문 앞줄 바닥에 깊다", "ant_queen": "벽 안쪽에서 작은 발소리가 불어난다",
         "wolf_alpha": "긴 울음 뒤로 어린 울음이 따라온다", "mushroom_lord": "숨을 쉴 때마다 목이 간지럽다. 피할 곳이 없다",
         "orc_chief": "문 한가운데가 안쪽에서 밀려 불룩하다", "nol_captain": "뿔피리 소리에 발소리가 빨라진다",
         "clock_keeper": "문고리를 잡은 손이 잠깐 움직이지 않았다", "dragon_king": "문틈으로 나온 열기에 앞줄 마루가 그을렸다",
         "abyss_being": "등불이 한 번 꺼졌다 켜졌다",
         "frost_stag": "문틈에 고드름이 거꾸로 자랐다", "puppet_master": "문 위에서 가느다란 줄이 내려와 있다", "blank_archivist": "문패의 글씨가 읽는 동안 지워진다", "empty_butler": "안에서 종이 한 번 울리고 발소리가 정돈된다", "dawn_guardian": "문이 손님의 이름을 하나씩 부른다"][boss] ?? "이 구역의 마지막 문이다"
    }

    /// 새벽 문 수호자 (docs/game/13 §1-5, docs/game/24 §6): each line is said once per fight. The lie he was given: 새벽이 오면 손님이 사라진다.
    static let dawnLines: [String: [(who: String, text: String)]] = [
        "open": [("새벽 문 수호자", "멈추세요! 이 문을 열면 새벽이 와요. 새벽이 오면 손님들이 모두 사라져요."), ("루미에", "사라지는 게 아니에요. 소원을 이룬 분은 집으로 돌아가는 거예요.")],
        "summon": [("새벽 문 수호자", "문을 못 열게 막아야 해요. 모두 나와서 도와주세요!")],
        "seal": [("새벽 문 수호자", "이 손님은 제가 가둬 둘게요. 그래야 사라지지 않으니까요.")],
        "haste": [("새벽 문 수호자", "안 돼요, 문이 열리고 있어요! 빨리 막아야 해요!")],
        "fall": [("새벽 문 수호자", "새벽이 오면 다 사라진다고 들었어요. …그런데 왜 다들 그대로 있죠?"), ("루미에", "그 말은 거짓말이었어요. 누가 우리를 붙잡아 두려고 한 거예요.")],
    ]
    /// The three 문지기 (room bosses of nights 5, 10, 14), by zone (docs/game/13 §3, docs/game/24 §6). "open": a voice from behind the door
    /// (the old owner, never named or shown). "fall": the gatekeeper repeats the lie it was given, each zone less sure; 루미에 answers.
    /// "@boss" is replaced by the name of tonight's boss.
    static let gateLines: [Int: [String: [(who: String, text: String)]]] = [
        1: ["open": [("문 너머 목소리", "종은 아직 안 울렸어요. 그러니 조금만 더 쉬어 가세요.")],
            "fall": [("@boss", "새벽이 오면 손님이 사라진다고 했어. 그래서 막은 거야."), ("루미에", "누가 그런 말을 했어요? 우리 말고 누가 이 여관에 있어요.")]],
        2: ["open": [("문 너머 목소리", "돌아오겠다고 약속했지요. 빈방은 그때까지 제가 돌볼게요.")],
            "fall": [("@boss", "새벽이 오면 사라진다고… 그런데 떠난 손님은 웃고 있었어."), ("루미에", "예전 주인이 그렇게 말했군요. 그분은 정말 여기 있었어요.")]],
        3: ["open": [("문 너머 목소리", "오늘 밤만 그대로 두면 돼요. 열쇠는 제가 가지고 있으니까요.")],
            "fall": [("@boss", "그 말이 거짓이었다면… 나는 왜 이 문을 지킨 거지?"), ("루미에", "누가 아침을 막으려고 당신을 세운 거예요. 이제 쉬어요.")]],
    ]
}
