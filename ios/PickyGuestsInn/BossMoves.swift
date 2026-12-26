import CoreGraphics
import Foundation

/// Moves of the bosses and the red-door elites (docs/game/08 §4). Data only: BattleScene shows the warning, waits `lead` seconds of battle time and then lands it.
/// Three moves in turn, one every 5 s (docs/game/27). Same numbers as tools/balance/sim.js (`--moves=skills`).
struct BossMove {
    /// Whom it is for. Chosen once, when the warning starts: whoever is marked is whoever is hit.
    /// `line`: one guest of the front row and whoever stands behind. `back`: one guest of the back row. `backRow`: all of it. `own`: the boss itself.
    enum Aim { case front, firstFront, line, back, backRow, weakest, anyone, two, everyone, sealable, pack, own, places(Int) }
    /// Shape of the warning on the floor.
    enum Mark { case hit, stop, spawn, shout }
    /// What is left behind when the move has landed. One per boss, so that each of them is remembered for something else.
    enum After { case none, melt, venom, burn, grip, frost, drink, smoke, gust, shield, rewind, rage }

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

    /// 슬라임킹 has no timer: every fourth attack is one of these three, in turn.
    static let slam = BossMove(name: "내려치기", lead: normal, aim: .front, mark: .hit, pose: "slam", mult: 0.9, runs: true)
    static let leap = BossMove(name: "깔아뭉개기", lead: normal, aim: .back, mark: .hit, pose: "leap", mult: 1, runs: true, leaps: true)
    static let spatter = BossMove(name: "점액 튀기기", lead: normal, aim: .two, mark: .hit, pose: "slam", mult: 0.3)
    static let eliteCharge = BossMove(name: "돌진", lead: normal, aim: .firstFront, mark: .hit, pose: "attack", mult: 1.5, runs: true)
    static func eliteCall(_ id: String) -> BossMove { call("졸개 소환", id, 1, pose: "attack") }

    /// Plain blow of a boss (docs/game/27 §2). The target takes all of it (`double`: its share, twice); the share goes to the others.
    /// `sweep`: everyone else in the row. `pierce`: the nearest guest of the other row. `splash`: one more, whoever.
    enum Blow { case single, sweep(CGFloat), pierce(CGFloat), splash(CGFloat), double(CGFloat) }
    static func blow(_ boss: String) -> Blow {
        let t: [String: Blow] = [
            "skeleton_captain": .sweep(0.6), "ant_queen": .splash(0.6), "mushroom_lord": .splash(0.6), "empty_butler": .double(0.6),
            "wolf_alpha": .double(0.6), "orc_chief": .sweep(0.7), "nol_captain": .splash(0.6), "puppet_master": .splash(0.6),
            "clock_keeper": .pierce(0.7), "dragon_king": .sweep(0.7), "abyss_being": .splash(0.7), "frost_stag": .pierce(0.7), "blank_archivist": .pierce(0.6),
            "dawn_guardian": .sweep(0.8)]
        return t[boss] ?? .single
    }
    /// Time between two plain blows, against the 1.8 s of 슬라임킹. Same table as TEMPO of tools/balance/journey.js.
    static func tempo(_ boss: String) -> CGFloat {
        ["skeleton_captain": 0.94, "wolf_alpha": 0.78, "mushroom_lord": 1.06, "orc_chief": 1.22, "nol_captain": 0.89, "clock_keeper": 0.89, "dragon_king": 1.17,
         "frost_stag": 1.06, "puppet_master": 0.94, "empty_butler": 0.83, "dawn_guardian": 0.83][boss] ?? 1
    }

    static let firstTurn: TimeInterval = 3      // seconds until the first move of a fight lands
    /// Seconds from one landing to the next. Nil = no timed move.
    static func every(_ boss: String, phase2: Bool, phase3: Bool = false) -> TimeInterval? {
        guard boss != "slime_king" else { return nil }
        return boss == "dawn_guardian" && phase2 && !phase3 ? 6.75 : (phase2 ? 4.5 : 5)
    }
    /// After so many turns the moves start over.
    static func cycle(_ boss: String) -> Int { boss == "dawn_guardian" ? 2 : 3 }

    /// Warning length of the first move of a turn: the turn starts that much before the timer runs out.
    static func lead(_ boss: String, phase2: Bool, phase3: Bool = false, n: Int = 1) -> TimeInterval { turn(boss, phase2: phase2, phase3: phase3, n: n).first?.lead ?? normal }

    /// Moves of one turn, one after the other. `n` counts the turns of the current phase from 1.
    static func turn(_ boss: String, phase2: Bool, phase3: Bool = false, n: Int) -> [BossMove] {
        let hit = { (name: String, aim: Aim, mult: CGFloat, pose: String, after: After, runs: Bool) in
            BossMove(name: name, lead: normal, aim: aim, mark: .hit, pose: pose, mult: mult, runs: runs, after: after)
        }
        let line = { (name: String, mult: CGFloat, pose: String) in BossMove(name: name, lead: heavy, aim: .line, mark: .hit, pose: pose, mult: mult, runs: true, splash: 0.6) }
        let step = (n - 1) % cycle(boss)
        switch boss {
        case "skeleton_captain":
            if step == 1 { return [hit("처형 베기", .weakest, 1.3, "sweep", .none, true)] }
            if step == 2 { return [BossMove(name: "방패 세우기", lead: normal, aim: .own, mark: .shout, pose: "guard", after: .shield)] }
            return [hit("방패 베기", .front, 1, "sweep", .none, true)] + (phase2 ? [call("해골 병사", "skeleton", 0.4)] : [])
        case "ant_queen":
            if step == 1 { return [hit("산성 침", .anyone, 0.8, "spit", .melt, false)] }
            if step == 2 { return [hit("산성 안개", .everyone, 0.35, "spit", .venom, false)] }
            return [call("일개미 호출", "ant", 0.7, count: 2)]
        case "wolf_alpha":
            if step == 1 { return [hit("목덜미 물기", .weakest, 1.2, "bite", .drink, true)] }
            if step == 2 { return [BossMove(name: "그림자 습격", lead: normal, aim: .backRow, mark: .hit, pose: "bite", mult: 0.7, runs: true, leaps: true)] }
            return [call("새끼 늑대", "wolf_pup", 0.8, pose: "howl")]
        case "mushroom_lord":
            if step == 1 { return [hit("버섯 망치", .front, 0.9, "attack", .none, true)] }
            if step == 2 { return [hit("균사 묶기", .anyone, 0.7, "spore", .grip, false)] }
            return [hit("포자", phase2 ? .everyone : .two, 0.3, "spore", .venom, false)]
        case "orc_chief":
            if step == 1 { return [hit("땅 가르기", .front, 1, "attack", .none, true)] }
            if step == 2 { return [BossMove(name: "전투 함성", lead: normal, aim: .own, mark: .shout, pose: "attack", after: .rage)] }
            return [line("돌격", 1.2, "charge")]
        case "nol_captain":
            if step == 1 { return phase2 ? [BossMove(name: "전원 돌격", lead: normal, aim: .pack, mark: .shout, pose: "call")] : [call("지원 사격", "nol_archer", 0.7, pose: "call")] }
            if step == 2 { return [hit("연막탄", .two, 0.3, "throw", .smoke, false)] }
            return [hit("폭탄 투척", .two, 0.8, "throw", .none, false)]
        case "clock_keeper":
            if step == 1 { return [line("시곗바늘 찌르기", 0.7, "attack")] }
            if step == 2 {
                return phase2 ? [BossMove(name: "태엽 되감기", lead: heavy, aim: .own, mark: .shout, pose: "wind", after: .rewind)] : [hit("자정의 종", .everyone, 0.35, "wind", .none, false)]
            }
            return [BossMove(name: "시간 정지", lead: normal, aim: .anyone, mark: .stop, pose: "seal")]
        case "dragon_king":
            if step == 1 { return [hit("날갯짓", .everyone, 0.3, "wing", .gust, false)] }
            if step == 2 { return [hit("꼬리 휩쓸기", .front, 0.9, "attack", .none, true)] }
            return [BossMove(name: "브레스", lead: heavy, aim: phase2 ? .everyone : .front, mark: .hit, pose: "breath", mult: 1.15, after: .burn)]
        case "abyss_being":
            if step == 1 { return [hit("어둠의 파도", .everyone, 0.5, "darkness", .none, false)] }
            if step == 2 { return [call("눈알", "eyeball", 0.7, pose: "darkness")] }
            return [BossMove(name: "촉수", lead: heavy, aim: .anyone, mark: .hit, pose: "tentacle", mult: 1.1, after: .grip)]
        case "frost_stag":
            if step == 1 { return [hit("눈보라", phase2 ? .everyone : .two, 0.35, "storm", .gust, false)] }
            if step == 2 { return [hit("얼음 가시", .two, 0.7, "storm", .frost, false)] }
            return [line("뿔 들이받기", 1.1, "charge")]
        case "puppet_master":
            if step == 1 { return [hit("막 내리기", .front, 0.9, "curtain", .none, false)] }
            if step == 2 { return [hit("줄 튕기기", .backRow, 0.7, "bind", .none, false)] }
            let bind = BossMove(name: "실 묶기", lead: heavy, aim: .anyone, mark: .hit, pose: "bind", mult: 1, after: .grip)
            return phase2 ? [bind, call("줄 인형", "puppet", 0.5, pose: "bind")] : [bind]
        case "blank_archivist":
            if step == 1 { return [hit("책장 넘기기", .two, 0.3, "turn", .smoke, false)] }
            if step == 2 { return [hit("붉은 줄 긋기", .weakest, 1.2, "erase", .none, false)] }
            return [hit("이름 지우기", phase2 ? .everyone : .front, phase2 ? 0.75 : 1, "erase", .none, false)]
        case "empty_butler":
            if step == 1 { return [hit("이불 덮기", .two, 0.6, "sheet", .grip, false)] }
            if step == 2 { return [hit("은쟁반 휘두르기", .front, 0.9, "attack", .none, true)] }
            return [call("퇴실 거부", "walking_bag", 0.7, count: phase2 ? 2 : 1, pose: "bell")]
        case "dawn_guardian":
            let slam = hit("문짝 치기", .front, 0.75, "attack", .none, true)
            if phase3 { return [step == 0 ? BossMove(name: "닫히는 문", lead: heavy, aim: .everyone, mark: .hit, pose: "close", mult: 0.5) : slam] }
            if phase2 { return [step == 0 ? BossMove(name: "봉인", lead: heavy, aim: .sealable, mark: .stop, pose: "seal") : hit("새벽 종", .everyone, 0.35, "seal", .none, false)] }
            return [step == 0 ? slam : call("문 수호 졸개", "skeleton", 0.7)]
        default: return []
        }
    }

    /// The newest bosses have no effects of their own yet: they borrow those of a boss that fights alike.
    static func look(_ boss: String) -> String {
        ["frost_stag": "orc_chief", "puppet_master": "skeleton_captain", "blank_archivist": "abyss_being", "empty_butler": "nol_captain"][boss] ?? boss
    }

    /// What changes in the second phase: one line under the boss bar.
    static func phaseNote(_ boss: String) -> String {
        ["slime_king": "작은 슬라임으로 갈라졌다", "skeleton_captain": "해골 병사를 부른다", "ant_queen": "공격이 빨라졌다", "wolf_alpha": "공격이 빨라졌다",
         "mushroom_lord": "포자가 전원에게 퍼진다", "orc_chief": "공격이 빨라졌다", "nol_captain": "졸개들을 돌격시킨다", "clock_keeper": "태엽을 되감아 회복한다",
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
    /// 문지기 who serve the old owner and know the lie for what it is (docs/game/24 §9). Their words replace `gateLines`; every other boss was deceived.
    static let loyalLines: [String: [String: [(who: String, text: String)]]] = [
        "empty_butler": ["open": [("문 너머 목소리", "오늘도 방을 잘 지켜 주세요. 손님이 나가지 못하게요."), ("@boss", "분부대로 하겠습니다. 손님, 방으로 돌아가시지요.")],
            "fall": [("@boss", "거짓말인 줄 알았습니다. 그래도 그분을 혼자 둘 수는 없었습니다."), ("루미에", "알면서 우리를 막은 거예요? 그분이 대체 누군데요?")]],
        "puppet_master": ["open": [("문 너머 목소리", "막이 내리면 모두 떠나요. 공연을 끝내지 말아 주세요."), ("@boss", "알고말고. 내 줄을 쥔 건 당신뿐이니까.")],
            "fall": [("@boss", "속은 게 아니야. 그분이 울지 않게, 알면서 막은 거지."), ("루미에", "예전 주인이 시킨 거군요. 그분은 정말 여기 있었어요.")]],
        "clock_keeper": ["open": [("문 너머 목소리", "초침은 그대로 두세요. 새벽이 오면 모두 떠나 버려요."), ("@boss", "약속대로 시계는 멈춰 두었습니다. 아무도 못 지나갑니다.")],
            "fall": [("@boss", "거짓말인 줄 알고도 시계를 멈췄습니다. 그분 부탁이었으니까요."), ("루미에", "시계를 멈춘 게 당신이었군요. 이제 다시 가게 해 주세요.")]],
        "blank_archivist": ["open": [("문 너머 목소리", "떠난 분들 이름은 지워 주세요. 보면 슬퍼지니까요."), ("@boss", "그렇게 하겠습니다. 당신들 이름도 지워 드리지요.")],
            "fall": [("@boss", "손님은 사라지지 않습니다. 알면서도 그분을 위해 이름을 지웠습니다."), ("루미에", "그럼 모두 무사히 돌아간 거네요. 이름은 제가 다시 적을게요.")]],
        "abyss_being": ["open": [("문 너머 목소리", "저 등불을 꺼 주세요. 어두우면 아무도 문을 못 찾아요."), ("@boss", "다른 문지기들은 속았지. 나는 처음부터 다 알고 막는다.")],
            "fall": [("@boss", "거짓말인 건 알았다. 그래도 나는 끝까지 그분 편이다."), ("루미에", "알면서 우리를 가둔 거네요. 그분이 아침을 막고 있군요.")]],
    ]
}
