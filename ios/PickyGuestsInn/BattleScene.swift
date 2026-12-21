import Combine
import SpriteKit

/// Stage 1 battle (fixed): innkeeper + 3 guests vs. slimes, then the Slime King.
/// Black background and plain shapes on purpose; art slots are the cut PNGs from assets/characters and assets/monsters.
/// Fully automatic real-time combat. Synergies change behaviour; chains stop after 2 steps.
final class BattleScene: SKScene, ObservableObject {
    enum Phase { case ready, fight, won, lost }
    enum Side { case ally, foe }

    struct Spec {
        let id: String, name: String
        let hp: CGFloat, atk: CGFloat, cooldown: TimeInterval, range: CGFloat, speed: CGFloat
        let height: CGFloat          // on-screen height of the sprite in points
        let frame: CGSize, anchorY: CGFloat
        let counts: [String: Int]
        let ranged: Bool
        var base = ""                // art + behaviour id. Variants reuse another character's sprites with different numbers.
        var tint: UIColor?           // tints reused monster art so a skeleton does not look like a slime
        var body: CGFloat = 0        // visible height when the cut is larger than the creature (monster sheets are 512px squares)
        var top: CGFloat { body > 0 ? body : height }   // head line: bars, shadow, projectiles, popups
        var art = ""                 // sprite key when it differs from `base` (new guests have their own sheets but behave as themselves)
        /// 보스 판별 한 곳: 슬라임킹 + 방 보스 10종(= 모두 `of: slime_king`)과 id가 같을 때만 true. 소환 졸개·정예는 false.
        var isBoss: Bool { base == "slime_king" }
    }

    // MARK: data (docs/02_BATTLE_RULES.md)
    private static let coreSpecs: [String: Spec] = [
        "innkeeper": Spec(id: "innkeeper", name: "여관주인", hp: 120, atk: 8, cooldown: 1.2, range: 150, speed: 70, height: 96,
                          frame: CGSize(width: 293, height: 289), anchorY: 0.986, counts: ["idle": 2, "walk": 4, "attack": 4, "attack_key": 4, "attack_lantern": 4, "hit": 2, "down": 4], ranged: true),
        "hunter": Spec(id: "hunter", name: "사냥꾼", hp: 80, atk: 14, cooldown: 1.0, range: 280, speed: 70, height: 100,
                       frame: CGSize(width: 305, height: 292), anchorY: 0.983, counts: ["idle": 2, "walk": 4, "attack": 4, "hit": 2, "down": 4], ranged: true),
        "tailor": Spec(id: "tailor", name: "재단사", hp: 95, atk: 6, cooldown: 1.4, range: 60, speed: 80, height: 92,
                       frame: CGSize(width: 354, height: 284), anchorY: 0.986, counts: ["idle": 2, "walk": 4, "attack": 4, "hit": 2, "down": 4], ranged: false),
        "witch": Spec(id: "witch", name: "마녀", hp: 70, atk: 12, cooldown: 1.8, range: 230, speed: 60, height: 104,
                      frame: CGSize(width: 322, height: 301), anchorY: 0.987, counts: ["idle": 2, "walk": 4, "attack": 4, "hit": 2, "down": 4], ranged: true),
        "slime": Spec(id: "slime", name: "슬라임", hp: 40, atk: 6, cooldown: 1.3, range: 34, speed: 38, height: 62,
                      frame: CGSize(width: 276, height: 259), anchorY: 0.985, counts: ["idle": 2, "walk": 3, "attack": 4, "hit": 2, "down": 3], ranged: false),
        "slime_warrior": Spec(id: "slime_warrior", name: "슬라임전사", hp: 75, atk: 10, cooldown: 1.5, range: 38, speed: 34, height: 72,
                              frame: CGSize(width: 291, height: 259), anchorY: 0.985, counts: ["idle": 2, "walk": 3, "attack": 4, "hit": 2, "down": 3], ranged: false),
        "slime_mage": Spec(id: "slime_mage", name: "슬라임법사", hp: 45, atk: 9, cooldown: 1.9, range: 210, speed: 30, height: 66,
                           frame: CGSize(width: 280, height: 259), anchorY: 0.985, counts: ["idle": 2, "walk": 3, "attack": 4, "hit": 2, "down": 3], ranged: true),
        "slime_king": Spec(id: "slime_king", name: "슬라임킹", hp: 400, atk: 14, cooldown: 1.8, range: 80, speed: 22, height: 250,
                           frame: CGSize(width: 423, height: 568), anchorY: 0.993, counts: ["idle": 2, "walk": 3, "attack": 4, "hit": 2, "down": 3], ranged: false),
    ]

    /// Reused art, different numbers. `of` = the character/monster whose sprites and behaviour are used.
    /// Allies: more guests for a full party. Foes: area monsters before their own art exists (docs/09_AREAS.md).
    private static func variant(_ id: String, _ name: String, of base: String, hp: CGFloat = 1, atk: CGFloat = 1, cd: CGFloat = 1,
                                range: CGFloat = 1, speed: CGFloat = 1, height: CGFloat = 1, tint: UIColor? = nil) -> Spec {
        let s = coreSpecs[base]!
        return Spec(id: id, name: name, hp: (s.hp * hp).rounded(), atk: (s.atk * atk).rounded(), cooldown: s.cooldown * Double(cd),
                    range: s.range * range, speed: s.speed * speed, height: s.height * height, frame: s.frame, anchorY: s.anchorY,
                    counts: s.counts, ranged: s.ranged, base: base, tint: tint)
    }

    /// 시간 왜곡 speeds up the magic users: 마녀 (and her second face) and 용.
    static func timeWarped(_ s: Spec) -> Bool { s.base == "witch" || s.id == "dragon" }

    static let specs: [String: Spec] = {
        var d = coreSpecs
        for (k, v) in d { d[k]!.base = v.id }
        let add = { (s: Spec) in d[s.id] = s }
        // guests (second faces of existing characters; GPT adds real new characters later)
        // Rooms (docs/11): 3 ordinary monsters per room + 1 room boss. Placeholder art = slime sheets, tinted, until GPT delivers the real sheets.
        // `of` picks behaviour: slime_warrior = melee, slime_mage = ranged, slime = light melee, slime_king = boss.
        let bone = UIColor(red: 0.92, green: 0.9, blue: 0.8, alpha: 1)           // graveyard
        add(variant("skeleton", "해골 병사", of: "slime_warrior", hp: 0.95, atk: 1.1, cd: 0.95, tint: bone))
        add(variant("zombie", "좀비", of: "slime_warrior", hp: 1.3, atk: 0.95, cd: 1.2, speed: 0.7, tint: UIColor(red: 0.6, green: 0.75, blue: 0.6, alpha: 1)))
        add(variant("ghost", "유령", of: "slime_mage", hp: 0.8, atk: 1.2, cd: 0.9, range: 1.2, tint: UIColor(red: 0.75, green: 0.85, blue: 1, alpha: 1)))
        let rust = UIColor(red: 0.75, green: 0.3, blue: 0.2, alpha: 1)           // anthill
        add(variant("ant", "일개미", of: "slime", hp: 0.9, atk: 1.0, cd: 0.8, speed: 1.4, height: 0.9, tint: rust))
        add(variant("ant_soldier", "병정개미", of: "slime_warrior", hp: 1.1, atk: 1.05, cd: 1.0, speed: 1.2, tint: rust))
        add(variant("ant_winged", "날개개미", of: "slime_mage", hp: 0.9, atk: 1.1, cd: 0.9, range: 1.1, tint: rust))
        let ash = UIColor(red: 0.45, green: 0.5, blue: 0.65, alpha: 1)           // wolf den
        add(variant("wolf", "늑대", of: "slime_warrior", hp: 1.0, atk: 1.1, cd: 0.9, speed: 1.6, height: 1.05, tint: ash))
        add(variant("wolf_pup", "새끼 늑대", of: "slime", hp: 0.8, atk: 1.0, cd: 0.8, speed: 1.7, height: 0.85, tint: ash))
        add(variant("bat", "박쥐", of: "slime_mage", hp: 0.8, atk: 1.15, cd: 0.85, range: 1.1, tint: UIColor(red: 0.4, green: 0.35, blue: 0.55, alpha: 1)))
        let moss = UIColor(red: 0.35, green: 0.75, blue: 0.4, alpha: 1)          // mushroom forest
        add(variant("mushroom", "포자 버섯", of: "slime", hp: 1.3, atk: 1.0, cd: 1.1, height: 0.95, tint: moss))
        add(variant("mushroom_toxic", "독버섯", of: "slime_warrior", hp: 1.1, atk: 1.15, cd: 1.0, tint: UIColor(red: 0.7, green: 0.4, blue: 0.85, alpha: 1)))
        add(variant("mushroom_vine", "덩굴 버섯", of: "slime_mage", hp: 1.1, atk: 1.1, cd: 1.0, tint: moss))
        let clay = UIColor(red: 0.55, green: 0.7, blue: 0.3, alpha: 1)           // plains
        add(variant("orc", "오크", of: "slime", hp: 1.5, atk: 1.15, cd: 1.1, speed: 0.9, height: 1.1, tint: clay))
        add(variant("orc_warrior", "오크 전사", of: "slime_warrior", hp: 1.3, atk: 1.15, cd: 1.1, speed: 0.9, height: 1.1, tint: clay))
        add(variant("orc_shaman", "오크 샤먼", of: "slime_mage", hp: 1.1, atk: 1.25, cd: 1.0, range: 1.25, tint: clay))
        let tide = UIColor(red: 0.25, green: 0.7, blue: 0.7, alpha: 1)           // harbor
        add(variant("nol", "놀", of: "slime", hp: 1.4, atk: 1.2, cd: 1.0, speed: 1.1, tint: tide))
        add(variant("nol_soldier", "놀 병사", of: "slime_warrior", hp: 1.2, atk: 1.2, cd: 1.0, speed: 1.1, tint: tide))
        add(variant("nol_archer", "놀 궁수", of: "slime_mage", hp: 1.1, atk: 1.25, cd: 0.95, range: 1.2, tint: tide))
        let brass = UIColor(red: 0.9, green: 0.75, blue: 0.3, alpha: 1)          // clock tower
        add(variant("gear", "톱니 인형", of: "slime", hp: 1.6, atk: 1.2, cd: 1.1, speed: 0.9, tint: brass))
        add(variant("gear_soldier", "톱니 병정", of: "slime_warrior", hp: 1.4, atk: 1.2, cd: 1.1, speed: 0.9, height: 1.05, tint: brass))
        add(variant("gear_knight", "태엽 기사", of: "slime_mage", hp: 1.2, atk: 1.35, cd: 1.0, tint: brass))
        let ember = UIColor(red: 0.9, green: 0.45, blue: 0.25, alpha: 1)         // mountain: three dragons (one body, three colours)
        add(variant("dragon_blue", "푸른 용", of: "slime_mage", hp: 1.2, atk: 1.35, cd: 0.95, range: 1.3, tint: UIColor(red: 0.35, green: 0.6, blue: 0.95, alpha: 1)))
        add(variant("dragon_red", "붉은 용", of: "slime_warrior", hp: 1.45, atk: 1.3, cd: 1.0, height: 1.1, tint: ember))
        add(variant("dragon_black", "검은 용", of: "slime_warrior", hp: 1.6, atk: 1.4, cd: 1.1, height: 1.15, tint: UIColor(red: 0.35, green: 0.3, blue: 0.45, alpha: 1)))
        let void_ = UIColor(red: 0.5, green: 0.3, blue: 0.8, alpha: 1)           // abyss
        add(variant("shade", "그림자", of: "slime_warrior", hp: 1.45, atk: 1.4, cd: 0.8, speed: 1.4, tint: void_))
        add(variant("tentacle", "촉수", of: "slime", hp: 1.5, atk: 1.4, cd: 0.9, speed: 0.8, tint: void_))
        add(variant("eyeball", "눈알", of: "slime_mage", hp: 1.3, atk: 1.5, cd: 0.9, range: 1.2, tint: void_))
        // Room bosses (docs/11, docs/16). `of: slime_king` keeps the boss flag and the slam move; the numbers match the old placeholder
        // king so balance is unchanged until the boss combat code (docs/13 B) gives each one its own moves.
        let bosses: [(String, String, UIColor)] = [
            ("skeleton_captain", "해골 기사단장", bone), ("ant_queen", "여왕개미", rust), ("wolf_alpha", "우두머리 늑대", ash),
            ("mushroom_lord", "버섯 군주", moss), ("orc_chief", "오크 대장", clay), ("nol_captain", "놀 대장", tide),
            ("clock_keeper", "시계탑 관리자", brass), ("dragon_king", "용왕", ember), ("abyss_being", "심연의 존재", void_),
            ("dawn_guardian", "새벽 문 수호자", UIColor(red: 0.95, green: 0.85, blue: 0.6, alpha: 1))]
        for (id, name, tint) in bosses { add(variant(id, name, of: "slime_king", tint: tint)) }
        // guests (docs/10_FUTURE_GUESTS.md). Numbers = multipliers of `of`; art = the guest's own sheet (assets/characters/<id>/frames.json).
        // frame = cut size, idleKey = idle character height in px. Screen height = 96 * h so a frame of any sheet scale matches the others.
        let g = { (id: String, name: String, of: String, hp: CGFloat, atk: CGFloat, cd: CGFloat, h: CGFloat, w: CGFloat, fh: CGFloat, idleKey: CGFloat, anchor: CGFloat) in
            let s = coreSpecs[of]!
            add(Spec(id: id, name: name, hp: (s.hp * hp).rounded(), atk: (s.atk * atk).rounded(), cooldown: s.cooldown * Double(cd),
                     range: s.range, speed: s.speed, height: 96 * h * fh / idleKey, frame: CGSize(width: w, height: fh), anchorY: anchor,
                     counts: ["idle": 2, "walk": 4, "attack": 4, "hit": 2, "down": 4], ranged: s.ranged, base: id, tint: nil, art: id)) }
        g("clockmaker", "시계공", "witch", 0.9, 0.8, 1.0, 1, 425, 417, 396, 0.99)
        g("bard", "음유시인", "hunter", 0.85, 0.8, 1.0, 1, 455, 453, 438, 0.991)
        g("cook", "요리사", "tailor", 1.2, 0.9, 1.2, 1, 471, 420, 412, 0.99)
        g("swordsman", "검사", "tailor", 1.1, 1.2, 0.9, 1, 504, 461, 449, 0.991)
        g("librarian", "사서", "witch", 0.8, 1.2, 1.2, 1, 455, 428, 420, 0.991)
        g("potter", "도공", "tailor", 1.3, 0.9, 1.1, 1, 430, 416, 408, 0.99)
        g("courier", "배달부", "hunter", 0.8, 0.7, 0.7, 0.95, 439, 416, 408, 0.99)
        g("ferryman", "뱃사공", "hunter", 1.0, 0.9, 1.0, 1, 463, 478, 470, 0.992)
        g("giant", "거인", "tailor", 1.8, 1.2, 1.5, 1.2, 504, 492, 480, 0.992)
        g("bathkeeper", "목욕탕지기", "tailor", 1.1, 0.8, 1.1, 1, 460, 425, 410, 0.991)
        g("guide", "안내인", "hunter", 0.9, 0.7, 1.0, 1, 504, 431, 420, 0.991)
        g("rabbit", "토끼", "hunter", 0.7, 0.8, 0.8, 0.85, 388, 409, 401, 0.99)
        g("dragon", "용", "witch", 0.8, 1.6, 1.3, 1.05, 471, 465, 449, 0.991)
        // Monster sheets (assets/monsters, MonsterArt.table): own art replaces the tinted slime placeholders; behaviour stays `base`.
        for (id, e) in MonsterArt.table {
            guard let s = d[id] else { continue }
            var m = Spec(id: s.id, name: s.name, hp: s.hp, atk: s.atk, cooldown: s.cooldown, range: s.range, speed: s.speed,
                         height: e.frame, frame: CGSize(width: 512, height: 512), anchorY: e.feet, counts: e.counts,
                         ranged: s.ranged, base: s.base, tint: nil, art: id)
            m.body = e.body
            d[id] = m
        }
        return d
    }()

    final class Unit {
        let spec: Spec, side: Side, node = SKNode(), sprite = SKSpriteNode(), bar = SKSpriteNode(color: .green, size: .zero)
        let shieldBar = SKSpriteNode(color: .cyan, size: .zero)
        var hp: CGFloat, maxHp: CGFloat, shield: CGFloat = 0, burn: TimeInterval = 0, burnTick: TimeInterval = 0
        var cd: TimeInterval, home: CGPoint, row = 0, attacks = 0, busy: TimeInterval = 0, alive = true
        var pending: (target: Unit, at: TimeInterval)?
        var dodgeReady = false
        var elite: String?, eliteT: TimeInterval = 0       // red-door elite (docs/16 #1): ability id + its timer
        var restColor: UIColor { spec.tint ?? (elite != nil ? .red : .white) }
        var restBlend: CGFloat { spec.tint != nil ? 0.4 : (elite != nil ? 0.3 : 0) }
        var bossT: TimeInterval = 8, howlUntil: TimeInterval = 0   // room-boss move timer / howl (+30% attack speed)
        var phase3 = false, sealedBy: Unit?, lastSealed: Unit?   // 새벽 문 수호자 3페이즈(docs/16 §3)
        var phase2 = false, immuneUntil: TimeInterval = 0   // boss engine (docs/16): 50% HP → phase 2 with 1.5s invulnerability
        var hasteUntil: TimeInterval = 0     // 시계공: attack interval -20% until this time
        var markUntil: TimeInterval = 0      // 사서: marked foes take +25%
        var wrath = false
        var focusTarget: Unit?, focusN = 0                 // cc_focus
        var gritUsed = false, ticketUsed = false           // cc_grit / k_ticket: once per night
        var lunarUntil: TimeInterval = 0, tableAt: TimeInterval = 0   // sc_lunar / sc_table
        var guardUntil: TimeInterval = 0, revengeAt: TimeInterval = 0   // cc_aftercare / cc_revenge
        var relayReady = false, firstDone = false          // cc_relay / k_solo (foe's first attack)
        var kills = 0, taken: CGFloat = 0, soaked: CGFloat = 0, grown = false
        var shieldBrokeUntil: TimeInterval = 0   // HUD 상태 자리에 `방벽 파괴`를 잠깐 보이는 시각
        weak var bondFocus: Unit?            // 뱃사공 인연: 다음 공격은 루미에와 같은 적
        var bondBurnMul: CGFloat = 1         // docs/24: 인연 — next attack multiplier that only applies to a burning target
        var nextBonus: CGFloat = 1           // 검사: next attack +30% after a kill
        var pose = "", poseTime: TimeInterval = 0
        var special = false              // this attack plays the skill cut (tailor ward / dragon breath, frame 2)
        var embers: SKSpriteNode?        // dragon burn marker kept until the burn ends
        var shadow: SKShapeNode?
        var x: CGFloat { get { node.position.x } set { node.position.x = newValue } }
        init(_ spec: Spec, _ side: Side, x: CGFloat, y: CGFloat) {
            self.spec = spec; self.side = side; hp = spec.hp; maxHp = spec.hp; home = CGPoint(x: x, y: y)
            cd = TimeInterval.random(in: 0.2...0.8)
            node.position = CGPoint(x: x, y: y)
            sprite.anchorPoint = CGPoint(x: 0.5, y: 1 - spec.anchorY)
            let s = spec.height / spec.frame.height
            sprite.size = CGSize(width: spec.frame.width * s, height: spec.frame.height * s)
            sprite.xScale = side == .foe ? -1 : 1
            if let t = spec.tint { sprite.color = t; sprite.colorBlendFactor = 0.4 }
            let shadow = SKShapeNode(ellipseOf: CGSize(width: spec.top * 0.62, height: spec.top * 0.16))
            shadow.fillColor = UIColor(white: 0, alpha: 0.55); shadow.strokeColor = .clear; shadow.zPosition = -1
            node.addChild(shadow)
            self.shadow = shadow
            node.addChild(sprite)
            let w = max(34, spec.top * 0.5)
            let back = SKSpriteNode(color: UIColor(white: 0.15, alpha: 0.9), size: CGSize(width: w, height: 5))
            back.position = CGPoint(x: 0, y: spec.top + 10); node.addChild(back)
            bar.anchorPoint = CGPoint(x: 0, y: 0.5); bar.position = CGPoint(x: -w / 2, y: spec.top + 10)
            bar.size = CGSize(width: w, height: 5); bar.color = side == .ally ? UIColor(red: 0.45, green: 0.85, blue: 0.5, alpha: 1) : UIColor(red: 0.9, green: 0.35, blue: 0.4, alpha: 1)
            node.addChild(bar)
            shieldBar.anchorPoint = CGPoint(x: 0, y: 0.5); shieldBar.position = CGPoint(x: -w / 2, y: spec.top + 15)
            shieldBar.size = CGSize(width: 0, height: 3); node.addChild(shieldBar)
            barWidth = w
        }
        var barWidth: CGFloat = 34
        func refreshBars() {
            bar.size.width = barWidth * min(1, max(0, hp / maxHp))
            shieldBar.size.width = barWidth * min(1, shield / 30)
        }
    }

    // MARK: published state for SwiftUI
    @Published var phase = Phase.ready
    @Published var waveText = ""
    @Published var synergyText: [String] = []
    @Published var litSynergies: Set<String> = []      // names that just fired (HUD highlights them ~0.8s)
    @Published var chainText = ""
    @Published var bondCount = 0                       // docs/25: 0...3 shown as n/4 (4th attack fires and resets)
    @Published var bondHalted = false                  // innkeeper down → 인연 정지
    @Published var speedMultiplier: CGFloat = 1
    /// docs/battle-preview/HANDOFF.md 하단 4칸 파티 HUD. Same numbers as the sprite bars; refreshed from update().
    struct PartySlot: Equatable, Identifiable {
        let id: Int
        var name: String, row: Int, hp: Int, maxHp: Int, shield: Int, alive: Bool, sealed: Bool, broke: Bool = false
    }
    @Published var partyHUD: [PartySlot] = []
    @Published var keeperText = ""                     // 루미에 열쇠/랜턴 배율 한 줄 (상시)
    private func refreshHUD() {
        let slots = allies.enumerated().map { i, u in
            PartySlot(id: i, name: u.spec.name, row: u.row, hp: Int(u.hp.rounded(.up)), maxHp: Int(u.maxHp.rounded()),
                      shield: Int(u.shield.rounded(.up)), alive: u.alive, sealed: u.alive && u.sealedBy != nil, broke: u.alive && clock < u.shieldBrokeUntil)
        }
        if slots != partyHUD { partyHUD = slots }
        let k = allies.first { $0.spec.id == "innkeeper" }
        let t = k.map { $0.row == 0 ? "루미에 열쇠 · 앞열 · 공격 ×0.7 · 체력 ×1.3" : "루미에 랜턴 · 뒷열 · 공격 ×1.4 · 체력 ×0.8" } ?? ""
        if t != keeperText { keeperText = t }
        // 보스 HUD (docs/battle-preview/HANDOFF.md): 살아 있는 보스 1체의 이름·체력·방벽.
        let b = foes.first { $0.alive && $0.spec.isBoss }.map {
            BossSlot(name: $0.spec.name, hp: Int($0.hp.rounded(.up)), maxHp: Int($0.maxHp.rounded()), shield: Int($0.shield.rounded(.up)))
        }
        if b != bossHUD { bossHUD = b }
    }
    struct BossSlot: Equatable { var name: String, hp: Int, maxHp: Int, shield: Int }
    @Published var bossHUD: BossSlot?
    @Published var halted = false
    /// Called once when the fight is decided: (won, remaining hp fraction per ally id).
    var onFinish: ((Bool, [String: CGFloat], Set<String>) -> Void)?
    private var encounter = Encounter(title: "", waves: [])
    private var haste: CGFloat = 1
    private var rules: Set<String> = []          // docs/18 rule cards owned this run
    private(set) var curfewWon = false           // x_curfew: won within 60s (+25G, read by BattleScreen)
    private var cardCookT: TimeInterval = 20
    private var waveFirst = false, bellT: TimeInterval = 30, vanT: TimeInterval = 0   // docs/21: first attack of a wave / 놋쇠 종 / 앞줄 의지 cooldown
    private var sharing = false, lamping = false                                      // recursion guards for k_thread / k_lamp
    /// Synergy partners of a guest (other guests that share an active synergy with it).
    private func partners(of u: Unit) -> [Unit] {
        let k = JourneyState.kin(u.spec.id)
        let names = JourneyState.synergyTable.filter { act.contains($0.name) && $0.needs.contains(k) }
        let ids = Set(names.flatMap { $0.needs }).subtracting([k])
        return allies.filter { $0 !== u && ids.contains(JourneyState.kin($0.spec.id)) }
    }
    private func inSynergy(_ u: Unit) -> Bool { JourneyState.synergyTable.contains { act.contains($0.name) && $0.needs.contains(JourneyState.kin(u.spec.id)) } }
    private func ru(_ id: String, _ u: Unit) -> Bool { rules.contains("gc_" + id) && JourneyState.kin(u.spec.id) == id }
    private var warp: CGFloat { rules.contains("gc_clockmaker") ? 0.65 : 0.75 }

    private var allies: [Unit] = [], foes: [Unit] = []
    private var wave = 0, waveGap: TimeInterval = 0, clock: TimeInterval = 0, lastUpdate: TimeInterval = 0
    private var syn = (fire: false, needle: false)
    private var links: [(name: String, node: SKSpriteNode)] = []
    private static let fxName: [String: String] = [
        "needle": "바늘 방벽", "warp": "시간 왜곡", "chorus": "후렴", "chime": "태엽 노래", "meal": "든든한 밥상", "blades": "쌍검 사냥",
        "shard": "파편", "express": "속달", "farewell": "배웅", "bastion": "철옹성", "warmth": "온기", "beacon": "길잡이",
        "dash": "달빛 질주", "breath": "용의 숨결", "spring": "달의 온천"]
    private var act = Set<String>()           // active synergy names (JourneyState.synergyTable)
    private var chorus: [TimeInterval] = []   // expiry times of 후렴 stacks
    private var legacy: CGFloat = 1           // 배웅: attack bonus after an ally falls
    private var textures: [String: [SKTexture]] = [:]
    private let groundY: CGFloat = 92
    private let world = SKNode()
    private var damageBonus: CGFloat = 1
    // guest solo effects and wishes (docs/10 section 1). Counters reset every night; the wish is judged in finish().
    private var song: [TimeInterval] = []      // 음유시인: "노래" stacks (expiry times)
    private var songPeak = 0
    private var clockTimer: TimeInterval = 6, cookTimer: TimeInterval = 12
    private var clockCasts = 0, meals = 0, healedTotal: CGFloat = 0, dodges = 0, burnKills = 0, markedKills = 0, fallen = 0
    var wishesMet: Set<String> = []

    override init(size: CGSize) {
        super.init(size: size)
        scaleMode = .resizeFill; backgroundColor = .black
        addChild(world)
        drawGround()
    }
    required init?(coder: NSCoder) { fatalError() }

    /// Seven Knights style: two columns, staggered diagonally. Front column nearer the centre, back column farther.
    /// Foes mirror the allies. Lower on screen = closer to the camera = drawn larger and in front.
    private func slot(_ i: Int, _ side: Side) -> CGPoint {
        let pts: [CGPoint] = [CGPoint(x: 238, y: 175), CGPoint(x: 218, y: 100), CGPoint(x: 135, y: 205), CGPoint(x: 118, y: 128)]
        let p = pts[i % 4]
        return side == .ally ? p : CGPoint(x: size.width - p.x, y: p.y)
    }

    private func place(_ u: Unit) {
        u.node.setScale(1 - (u.home.y - 100) * 0.0009)
        u.node.zPosition = 300 - u.home.y     // must stay above the floor art (z < 0) and below effects (z >= 400)
    }

    private func dist(_ a: CGPoint, _ b: CGPoint) -> CGFloat { hypot(a.x - b.x, (a.y - b.y) * 1.6) }

    /// Front row is hit first; inside the row the nearest on screen.
    private func pickTarget(for u: Unit) -> Unit? {
        if u.side == .ally, let f = u.bondFocus, f.alive { return f }
        let list = (u.side == .ally ? foes : allies).filter { $0.alive }
        let front = list.filter { $0.row == 0 }
        return (front.isEmpty ? list : front).min { dist($0.node.position, u.node.position) < dist($1.node.position, u.node.position) }
    }

    override func didChangeSize(_ oldSize: CGSize) {
        guard world.parent != nil, oldSize != size else { return }
        world.children.filter { $0.zPosition < -5 }.forEach { $0.removeFromParent() }
        drawGround()
    }

    private var areaId = "first", bossNight = false

    /// Battle background of the current area. Real art (`battle_<id>.png`, aspect-fill, bottom aligned) when it exists,
    /// otherwise flat colours from AreaData. The floor band where the feet stand stays plain either way.
    private func drawGround() {
        let info = AreaData.info(areaId)
        let bg = SKNode(); bg.zPosition = -12; world.addChild(bg)
        if let art = InnArt.texture(info.art) {
            art.filteringMode = .nearest
            let k = max(size.width / art.size().width, size.height / art.size().height)
            let node = SKSpriteNode(texture: art, size: CGSize(width: art.size().width * k, height: art.size().height * k))
            node.position = CGPoint(x: size.width / 2, y: node.size.height / 2 + min(0, size.height - node.size.height) / 2)
            bg.addChild(node)
        } else {
            let sky = SKSpriteNode(color: info.sky, size: size)
            sky.anchorPoint = .zero; bg.addChild(sky)
            let floor = SKSpriteNode(color: info.ground, size: CGSize(width: size.width, height: 210))
            floor.anchorPoint = .zero; floor.position = CGPoint(x: 0, y: 55); bg.addChild(floor)
            let edge = SKSpriteNode(color: UIColor(white: 1, alpha: 0.18), size: CGSize(width: size.width, height: 1))
            edge.anchorPoint = .zero; edge.position = CGPoint(x: 0, y: 265); bg.addChild(edge)
        }
        if bossNight {                                    // boss fights reuse the same art, darkened (docs/11)
            let dim = SKSpriteNode(color: UIColor(red: 0.05, green: 0, blue: 0.1, alpha: 1), size: size)
            dim.alpha = 0.38; dim.anchorPoint = .zero; dim.zPosition = 1; bg.addChild(dim)
        }
    }

    private func setArea(_ id: String, boss: Bool) {
        areaId = id; bossNight = boss
        world.children.filter { $0.zPosition < -5 }.forEach { $0.removeFromParent() }
        drawGround()
    }

    // MARK: start
    func start(party: [PartyMember], buffs: Buffs, encounter: Encounter, rules: Set<String> = []) {
        self.rules = rules; curfewWon = false; cardCookT = 20; bellT = 30; vanT = 0; waveFirst = false; sharing = false; lamping = false
        world.children.filter { $0.zPosition > -5 }.forEach { $0.removeFromParent() }
        links = []; litSynergies = []; allies = []; foes = []; wave = 0; waveGap = 0; clock = 0; lastUpdate = 0; chainText = ""
        self.encounter = encounter
        InnSound.area = encounter.area
        setArea(encounter.area, boss: encounter.boss)
        prewarm(party.map { $0.id } + encounter.waves.flatMap { $0 })
        damageBonus = buffs.attack; haste = buffs.haste
        song = []; songPeak = 0; clockTimer = 6; cookTimer = 12
        clockCasts = 0; meals = 0; healedTotal = 0; dodges = 0; burnKills = 0; markedKills = 0; fallen = 0; wishesMet = []
        for (i, m) in party.enumerated() {
            let p = slot(i, .ally)
            let u = Unit(Self.specs[m.id]!, .ally, x: p.x, y: p.y)
            u.row = i < 2 ? 0 : 1
            u.grown = m.grown
            u.maxHp = u.spec.hp * buffs.hp * (m.grown ? 1.1 : 1) * (rules.contains("cc_vanguard") && u.row == 0 ? 0.95 : 1)
                * (rules.contains("x_lone") ? (party.count == 1 ? 1.35 : 0.9) : 1)      // 외톨이: alone +35%, else -10%
                * (m.id == "innkeeper" ? JourneyState.keeperHp(row: u.row) : 1)      // docs/23: front = key (tank), back = lantern (dealer)
            u.hp = u.maxHp * m.hpFrac
            u.alive = u.hp > 0
            u.cd = u.cd * haste
            place(u)
            allies.append(u); world.addChild(u.node)
            if u.alive { setPose(u, "idle") } else { setPose(u, "down"); u.node.zPosition = 0; u.bar.size.width = 0 }
        }
        let ids = party.map { JourneyState.kin($0.id) }
        syn.fire = ids.contains("hunter") && ids.contains("witch")
        syn.needle = ids.contains("tailor") && ids.contains("innkeeper")
        act = Set(JourneyState.synergies(for: party.map { $0.id }).map { $0.name })
        chorus = []; legacy = 1
        if act.contains("시간 왜곡") { for u in allies where Self.timeWarped(u.spec) { u.cd *= warp } }
        synergyText = JourneyState.synergies(for: party.map { $0.id }).map { $0.name + " · " + $0.text }
        bondCount = 0; bondHalted = false
        defer { refreshHUD() }
        for a in allies where a.alive && a.spec.id == "bathkeeper" {       // 목욕탕지기: everyone is warmed at the start of the night
            let anyHurt = allies.contains { $0.alive && $0.hp < $0.maxHp }
            for o in allies where o.alive {
                let hurtBefore = o.hp < o.maxHp
                restore(o, o.maxHp * (rules.contains("gc_bathkeeper") ? 0.15 : 0.1), from: a)
                if hurtBefore { footFx("fx_bathkeeper_steam", CGSize(width: 48, height: 48), on: o) }
            }
            if !anyHurt { bodyFx("fx_bathkeeper_steam", CGSize(width: 48, height: 48), on: a, yFrac: 0.9) }
            pop("따뜻한 물", at: a, .systemTeal); InnSound.skillSound("bathkeeper")
        }
        if act.contains("속달") {                                                  // 속달: show on the pair while the first 10s last
            for a in allies where a.alive && ["courier", "hunter"].contains(JourneyState.kin(a.spec.id)) { synFx("express", at: a) }
        }
        for s in JourneyState.synergyTable where s.needs.count == 2 && act.contains(s.name) {
            let pair = s.needs.compactMap { n in allies.first { $0.alive && JourneyState.kin($0.spec.id) == n } }
            if pair.count == 2 { linkFx(pair[0], pair[1], name: s.name) }
        }
        if rules.contains("k_dew"), let w = allies.filter({ $0.alive }).min(by: { $0.hp / $0.maxHp < $1.hp / $1.maxHp }) { w.shield += w.maxHp * 0.25; pop("이슬 방벽", at: w, .cyan) }   // 아침 이슬병
        if rules.contains("k_pin"), act.count >= 3 { for a in allies where a.alive { a.immuneUntil = 3 }; banner("금빛 핀: 3초 무적") }   // 금빛 핀
        waveText = encounter.title
        speedMultiplier = 1; halted = false; speed = 1
        phase = .fight
        spawnWave()
    }

    private func spawnWave() {
        guard wave < encounter.waves.count else { return }
        let ids = encounter.waves[wave]
        let boss = ids.first.flatMap { Self.specs[$0]?.isBoss } == true
        InnSound.music(boss ? .boss : .battle)
        let battles = encounter.waves.filter { Self.specs[$0.first ?? ""]?.isBoss != true }.count
        waveText = boss ? encounter.title + " · 보스 " + (Self.specs[ids.first ?? ""]?.name ?? "") : encounter.title + " · \(wave + 1)/\(battles) 파도"
        for a in allies where a.alive { a.wrath = false; if rules.contains("gc_potter"), a.row == 0 { a.shield += 25 } }
        waveFirst = true
        if rules.contains("cc_hush") { for a in allies where a.alive { a.cd += 1 } }
        for (i, id) in ids.enumerated() {
            let p = boss ? CGPoint(x: size.width - 170, y: 105) : slot(i, .foe)
            let u = Unit(Self.specs[id]!, .foe, x: p.x, y: p.y)
            u.maxHp = u.spec.hp * encounter.foeHp * (boss ? encounter.bossHp : 1)
            u.hp = u.maxHp
            CodexRecord.see(u.spec.id)
            u.row = boss || i < 2 ? 0 : 1
            if i == 0, !boss, let ab = encounter.elite, wave == battles - 1 { makeElite(u, ab) }
            place(u)
            u.node.position.x = size.width + 90 + CGFloat(i) * 30     // walks in from the right
            u.busy = 1.0
            let walk = SKAction.moveTo(x: p.x, duration: 0.9); walk.timingMode = .easeOut; u.node.run(walk)
            foes.append(u); world.addChild(u.node)
            setPose(u, "walk")
        }
        if wave > 0, act.contains("속달") {                                        // replay the always-on pair icons each wave
            for a in allies where a.alive && ["courier", "hunter"].contains(JourneyState.kin(a.spec.id)) { synFx("express", at: a) }
        }
        if act.contains("시간 왜곡"), let m = allies.first(where: { $0.alive && Self.timeWarped($0.spec) }) { synFx("warp", at: m) }
        for a in allies where a.alive {
            if a.spec.id == "potter" { a.shield = max(a.shield, 25); pop("방벽 25", at: a, .cyan); InnSound.skillSound("potter"); footFx("fx_potter_clay", CGSize(width: 56, height: 32), on: a) }
            if act.contains("철옹성") && a.row == 0 { a.shield += 15; synFx("bastion", at: a); pop("방벽 +15", at: a, .cyan) }
            a.dodgeReady = act.contains("달빛 질주") && a.row == 0
        }
        if rules.contains("cc_hush") { for f in foes where f.alive { f.cd += 2 } }   // 느린 발소리
        if boss { banner((Self.specs[ids.first ?? ""]?.name ?? "보스") + " 등장!") ; shake(6); InnSound.play("boss_roar"); InnHaptic.fire(.boss) }
        else if wave == 0 { banner(encounter.intro) }
    }

    /// Red-door elite: hp x2.5, attack x1.3 (in `strike`), 25% bigger, red tint, one ability (docs/16 #1).
    private func makeElite(_ u: Unit, _ ability: String) {
        u.elite = ability; u.maxHp *= 2.5; u.hp = u.maxHp
        u.sprite.size = CGSize(width: u.sprite.size.width * 1.25, height: u.sprite.size.height * 1.25)
        u.sprite.color = u.restColor; u.sprite.colorBlendFactor = u.restBlend
        u.eliteT = ability == "charge" ? 10 : 15
        if ability == "barrier" { u.shield = 40 }
        let names = ["barrier": "방벽", "charge": "돌진", "summon": "소환", "rage": "격노"]
        InnSound.play("elite"); InnHaptic.fire(.elite); banner("정예 " + u.spec.name + " · " + (names[ability] ?? ""))
        shake(4)
    }

    /// Adds one foe next to the boss (max 5 alive). Returns false when there is no room.
    @discardableResult
    private func spawnMinion(_ id: String, hpScale: CGFloat = 1, near u: Unit) -> Bool {
        let alive = foes.filter { $0.alive }.count
        guard alive < 5, let sp = Self.specs[id] else { return false }
        let p = slot(min(alive, 3), .foe)
        let m = Unit(sp, .foe, x: p.x, y: p.y)
        m.maxHp = sp.hp * encounter.foeHp * hpScale; m.hp = m.maxHp; m.row = alive < 2 ? 0 : 1
        place(m); foes.append(m); world.addChild(m.node); setPose(m, "idle")
        return true
    }

    /// Room-boss moves (docs/16 table). Phase 2 hooks live in `enterPhase2`.
    private func bossAbility(_ u: Unit, _ dt: TimeInterval) {
        guard u.alive, u.spec.isBoss, u.elite == nil, u.immuneUntil <= clock else { return }
        switch u.spec.id {
        case "wolf_alpha":      // 새끼 늑대 소환(12초), 2페이즈 8초
            u.bossT -= dt
            if u.bossT <= 0 { u.bossT = u.phase2 ? 8 : 12; playMove(u, "summon"); if spawnMinion("wolf_pup", hpScale: 0.8, near: u) { pop("새끼 늑대!", at: u, .systemPurple) } }
        case "orc_chief":       // 10초마다 맨 앞 동료 돌격
            u.bossT -= dt
            if u.bossT <= 0, let t = allies.first(where: { $0.alive && $0.row == 0 }) ?? allies.first(where: { $0.alive }) {
                u.bossT = 10; pop("돌격!", at: u, .red); playMove(u, "charge"); lunge(u, to: t); shake(4)
                hurt(t, u.spec.atk * encounter.foeAtk * encounter.bossAtk * 1.5, from: u, chain: 0, color: .red)
            }
        case "skeleton_captain":  // 방패 베기(앞줄) / 2페이즈 해골 병사 소환
            u.bossT -= dt
            if u.bossT <= 0 {
                u.bossT = 9; pop("방패 베기!", at: u, .red); playMove(u, "guard"); lunge(u, to: allies.first(where: { $0.alive }) ?? u)
                bossStrike(u, allies.filter { $0.alive && $0.row == 0 }, 1.0, .red)
                if u.phase2, spawnMinion("skeleton", hpScale: 0.8, near: u) { playMove(u, "summon"); pop("해골 병사!", at: u, .systemPurple) }
            }
        case "ant_queen":       // 일개미 2 소환(15초, 2페이즈 10초) + 2페이즈 산성 침
            u.bossT -= dt
            if u.bossT <= 0 {
                u.bossT = u.phase2 ? 10 : 15
                playMove(u, "summon")
                for _ in 0..<2 { spawnMinion("ant", hpScale: 0.7, near: u) }
                pop("일개미 호출!", at: u, .systemPurple)
                if u.phase2, let t = allies.filter({ $0.alive }).randomElement() { playMove(u, "spit"); pop("산성 침!", at: u, .green); bossStrike(u, [t], 0.8, .green) }
            }
        case "mushroom_lord":   // 포자: 2명(2페이즈 전원)
            u.bossT -= dt
            if u.bossT <= 0 {
                u.bossT = u.phase2 ? 6 : 7; playMove(u, "spore"); pop("포자!", at: u, .green)
                let all = allies.filter { $0.alive }
                bossStrike(u, u.phase2 ? all : Array(all.shuffled().prefix(2)), 0.4, .green)
            }
        case "nol_captain":     // 놀 궁수 지원 / 2페이즈 전원 돌격(공속 +30%)
            u.bossT -= dt
            if u.bossT <= 0 {
                u.bossT = u.phase2 ? 8 : 10
                if u.phase2 { for f in foes where f.alive && f !== u { f.howlUntil = clock + 5 }; playMove(u, "rally"); pop("전원 돌격!", at: u, .red) }
                else if spawnMinion("nol_archer", hpScale: 0.7, near: u) { playMove(u, "throw"); pop("지원 사격!", at: u, .systemPurple) }
            }
        case "clock_keeper":    // 시간 정지: 동료 1명 3초 멈춤(2페이즈 8초 간격)
            u.bossT -= dt
            if u.bossT <= 0, let t = allies.filter({ $0.alive }).randomElement() {
                u.bossT = u.phase2 ? 8 : 12; t.busy = max(t.busy, 3); t.pending = nil
                playMove(u, "seal"); pop("시간 정지!", at: u, .cyan); pop("멈춤", at: t, .cyan)
                t.sprite.run(.sequence([.colorize(with: .cyan, colorBlendFactor: 0.6, duration: 0.2), .wait(forDuration: 2.6), .colorize(with: t.restColor, colorBlendFactor: t.restBlend, duration: 0.3)]))
            }
        case "dawn_guardian":   // 1P 졸개 소환(10초) / 2P 동료 봉인(20초 간격, 최대 10초, 같은 동료 연속 금지) / 3P 새벽 재촉(공속 +33%)
            u.bossT -= dt
            if !u.phase2 {
                if u.bossT <= 0 { u.bossT = 10; if spawnMinion("skeleton", hpScale: 0.7, near: u) { playMove(u, "summon"); pop("문 수호 졸개!", at: u, .systemPurple) } }
            } else if u.bossT <= 0 {
                u.bossT = 20
                let live = allies.filter { $0.alive }
                if live.count >= 2, let t = (live.filter { $0 !== u.lastSealed && !(rules.contains("k_herb") && clock < 3) }).randomElement() {
                    u.lastSealed = t; t.busy = max(t.busy, 10); t.pending = nil; t.sealedBy = u
                    playMove(u, "seal"); pop("봉인!", at: u, .cyan); pop("봉인 10초", at: t, .cyan)
                    t.sprite.run(.sequence([.colorize(with: .cyan, colorBlendFactor: 0.7, duration: 0.2), .wait(forDuration: 9.5), .colorize(with: t.restColor, colorBlendFactor: t.restBlend, duration: 0.3)]))
                }
            }
        case "dragon_king":     // 브레스: 앞줄(2페이즈 전원)
            u.bossT -= dt
            if u.bossT <= 0 {
                u.bossT = 15; playMove(u, "breath"); pop("브레스!", at: u, .orange); shake(5)
                bossStrike(u, allies.filter { $0.alive && (u.phase2 || $0.row == 0) }, 1.2, .orange)
            }
        case "abyss_being":     // 촉수 일격 + 눈알 소환(2페이즈는 시야 암전: hurt에서 빗나감)
            u.bossT -= dt
            if u.bossT <= 0 {
                u.bossT = 8; pop("촉수!", at: u, .purple)
                if let t = allies.filter({ $0.alive }).randomElement() { bossStrike(u, [t], 1.3, .purple) }
                u.eliteT -= 1
                if u.eliteT <= 0 { u.eliteT = 2; playMove(u, "summon"); spawnMinion("eyeball", hpScale: 0.7, near: u) }
            }
        default: break
        }
    }

    /// Boss move damage to a list of allies (atk × foeAtk × bossAtk × mult).
    private func bossStrike(_ u: Unit, _ targets: [Unit], _ mult: CGFloat, _ color: UIColor) {
        for t in targets { hurt(t, u.spec.atk * encounter.foeAtk * encounter.bossAtk * mult, from: u, chain: 0, color: color) }
    }

    private func eliteAbility(_ u: Unit, _ dt: TimeInterval) {
        guard let ab = u.elite else { return }
        switch ab {
        case "charge":
            u.eliteT -= dt
            if u.eliteT <= 0, let t = allies.filter({ $0.alive && $0.row == 0 }).first ?? allies.first(where: { $0.alive }) {
                u.eliteT = 10; pop("돌진!", at: u, .red); lunge(u, to: t); shake(4)
                hurt(t, u.spec.atk * encounter.foeAtk * 1.3 * 1.5, from: u, chain: 0, color: .red)
            }
        case "summon":
            u.eliteT -= dt
            let alive = foes.filter { $0.alive }.count
            if u.eliteT <= 0, alive < 4, wave < encounter.waves.count {
                u.eliteT = 15
                let pool = encounter.waves[wave].dropFirst()
                if let id = pool.first, let sp = Self.specs[id] {
                    let p = slot(alive, .foe)
                    let m = Unit(sp, .foe, x: p.x, y: p.y)
                    m.maxHp = sp.hp * encounter.foeHp; m.hp = m.maxHp; m.row = alive < 2 ? 0 : 1
                    place(m); foes.append(m); world.addChild(m.node); setPose(m, "idle")
                    pop("졸개 소환", at: u, .systemPurple)
                }
            }
        case "rage":
            if !u.phase2, u.hp <= u.maxHp * 0.5 { u.phase2 = true; pop("격노!", at: u, .red); banner(u.spec.name + " 격노!"); shake(5) }
        default: break
        }
    }

    // MARK: loop
    override func update(_ currentTime: TimeInterval) {
        guard phase == .fight, !halted else { lastUpdate = currentTime; return }
        var dt = lastUpdate == 0 ? 0 : currentTime - lastUpdate
        lastUpdate = currentTime
        dt = min(dt, 0.05) * Double(speedMultiplier)
        clock += dt
        step(dt)
        refreshHUD()
    }

    private func step(_ dt: TimeInterval) {
        for u in allies + foes where u.alive {
            if u.burn > 0 {
                u.burn -= dt; u.burnTick -= dt
                if u.burnTick <= 0 { u.burnTick = 1; hurt(u, 3, from: nil, chain: 9, color: .orange) }
            }
            if u.burn <= 0, let e = u.embers { e.removeFromParent(); u.embers = nil }
            else if let e = u.embers { e.position = CGPoint(x: u.x, y: u.node.position.y) }
            u.poseTime += dt
            if u.side == .foe { eliteAbility(u, dt); bossAbility(u, dt) }
            if u.busy > 0 { u.busy -= dt }
            if let p = u.pending, clock >= p.at { u.pending = nil; strike(u, p.target) }
            guard u.alive, u.busy <= 0 else { animate(u); continue }
            u.cd -= dt
            guard var target = pickTarget(for: u) else { continue }
            if u.cd <= 0 {
                if u.side == .ally, waveFirst, rules.contains("k_candle"), let big = foes.filter({ $0.alive }).max(by: { $0.hp < $1.hp }) { target = big }   // 은촛대
                if u.side == .foe, !u.firstDone {
                    u.firstDone = true
                    if rules.contains("k_solo"), !inSynergy(target), let t2 = allies.filter({ $0.alive && inSynergy($0) }).min(by: { dist($0.node.position, u.node.position) < dist($1.node.position, u.node.position) }) { target = t2 }   // 홀로 핀 꽃
                }
                var cdm = u.side == .ally ? haste : 1
                if u.side == .ally {
                    if act.contains("속달") && clock < 10 { cdm *= 0.7 }
                    if clock < u.hasteUntil { cdm *= 0.8 }
                    if rules.contains("x_hush"), clock >= 10 { cdm *= 1.1 }   // 숨죽인 밤: slower after 10s
                    if clock < u.lunarUntil { cdm *= 0.9 }   // sc_lunar 달빛 걸음
                    if act.contains("시간 왜곡") && Self.timeWarped(u.spec) { cdm *= warp }
                    if ru("courier", u) { if clock >= 20 { cdm *= 1.05 } else if clock >= 10 && act.contains("속달") { cdm *= 0.7 } }
                    if ru("giant", u) { cdm *= 1.08 }
                    if ru("clockmaker", u) { cdm *= 1.2 }
                    if ru("swordsman", u) { cdm *= 1.06 }
                    if ru("witch", u) { cdm *= 1.15 }
                    if rules.contains("cc_duel"), foes.filter({ $0.alive }).count == 1 { cdm *= 0.8 }
                    if u.relayReady { u.relayReady = false; cdm *= 0.75 }
                }
                if u.side == .foe, !u.phase3, foes.contains(where: { $0.alive && $0.phase3 }) { cdm *= 0.75 }   // 새벽 재촉: 졸개도 빨라짐
                if u.phase3 { cdm *= 0.75 } else if u.phase2 { cdm *= u.elite == "rage" ? 0.77 : 0.85 }
                if u.spec.id == "orc_chief", u.phase2 { cdm *= 0.77 }            // 오크 대장 2페이즈: 공격 속도 +30%
                if u.side == .foe, clock < u.howlUntil { cdm *= 0.77 }            // 하울링
                if u.side == .foe, u.spec.id != "wolf_alpha", foes.contains(where: { $0.alive && $0.spec.id == "wolf_alpha" && clock < $0.howlUntil }) { cdm *= 0.77 }
                u.cd = u.spec.cooldown * cdm
                u.busy = u.spec.ranged ? 0.34 : 0.42
                u.special = u.side == .ally && ((u.spec.id == "tailor" || u.spec.id == "dragon") && (u.attacks + 1) % 3 == 0)
                setPose(u, Self.attackPose(u))
                if u.side == .ally, u.spec.id == "innkeeper" { keeperStartFx(u) }
                u.pending = (target, clock + (u.spec.ranged ? 0.17 : 0.2))
                if !u.spec.ranged { lunge(u, to: target) }
            } else if !u.pose.hasPrefix("attack"), Self.basicPoses.contains(u.pose) { setPose(u, "idle") }
            animate(u)
        }
        if rules.contains("k_bell") {                                           // 놋쇠 종: every 30s all foes stunned 1s
            bellT -= dt
            if bellT <= 0 { bellT = 30; for f in foes where f.alive { f.busy = max(f.busy, 1); f.pending = nil }; banner("놋쇠 종!"); InnSound.play("phase", volume: 0.3) }
        }
        soloTimers(dt)
        allies.forEach { $0.refreshBars() }; foes.forEach { $0.refreshBars() }
        // wave logic
        if foes.allSatisfy({ !$0.alive }) {
            waveGap += dt
            if waveGap > 1.0 {
                waveGap = 0; wave += 1
                if wave >= encounter.waves.count { finish(true) } else { spawnWave() }
            }
        }
        if allies.allSatisfy({ !$0.alive }) { finish(false) }
    }

    /// Melee: step up to the target, hit, step back.
    private func lunge(_ u: Unit, to t: Unit) {
        let dx = t.node.position.x - u.node.position.x, dy = t.node.position.y - u.node.position.y
        let len = max(1, hypot(dx, dy)), k = max(0, len - 64) / len
        u.sprite.removeAction(forKey: "lunge")
        let go = SKAction.move(to: CGPoint(x: dx * k, y: dy * k), duration: 0.12); go.timingMode = .easeOut
        let back = SKAction.move(to: .zero, duration: 0.18); back.timingMode = .easeIn
        u.sprite.run(.sequence([go, .wait(forDuration: 0.1), back]), withKey: "lunge")
        // the shadow follows the body on the ground (same path as the body)
        if let sh = u.shadow {
            sh.removeAction(forKey: "lunge")
            let sgo = SKAction.move(to: CGPoint(x: dx * k, y: dy * k), duration: 0.12); sgo.timingMode = .easeOut
            let sback = SKAction.move(to: .zero, duration: 0.18); sback.timingMode = .easeIn
            sh.run(.sequence([sgo, .wait(forDuration: 0.1), sback]), withKey: "lunge")
        }
    }

    /// Wish checks (JourneyState.wishText). Only guests still standing count; the night must be won.
    private func judgeWishes() {
        wishesMet = []
        let alive = { (id: String) in self.allies.contains { $0.spec.id == id && $0.alive } }
        let unit = { (id: String) in self.allies.first { $0.spec.id == id } }
        if alive("clockmaker"), clockCasts >= 4 { wishesMet.insert("clockmaker") }
        if alive("bard"), songPeak >= 5 { wishesMet.insert("bard") }
        if alive("cook"), meals >= 3 { wishesMet.insert("cook") }
        if let s = unit("swordsman"), s.alive, s.kills >= 3, s.kills >= (unit("hunter")?.kills ?? 0) { wishesMet.insert("swordsman") }
        if alive("librarian"), markedKills >= 4 { wishesMet.insert("librarian") }
        if let p = unit("potter"), p.alive, p.soaked >= 80 { wishesMet.insert("potter") }
        if let c = unit("courier"), c.alive, c.kills >= 3 { wishesMet.insert("courier") }
        if alive("ferryman"), fallen == 0 { wishesMet.insert("ferryman") }
        if let g = unit("giant"), g.alive, g.taken >= 120 { wishesMet.insert("giant") }
        if alive("bathkeeper"), healedTotal >= 100 { wishesMet.insert("bathkeeper") }
        if alive("guide"), allies.filter({ $0.row == 0 }).allSatisfy({ $0.alive }) { wishesMet.insert("guide") }
        if alive("rabbit"), dodges >= 3 { wishesMet.insert("rabbit") }
        if alive("dragon"), burnKills >= 5 { wishesMet.insert("dragon") }
    }

    // MARK: guest solo effects (docs/10)
    private func restore(_ u: Unit, _ amount: CGFloat, from: Unit?) {
        guard u.alive else { return }
        let before = u.hp
        u.hp = min(u.maxHp, u.hp + amount * (act.contains("온기") ? 1.25 : 1) * (rules.contains("cc_aftercare") ? 0.9 : 1))
        healedTotal += u.hp - before
        if rules.contains("cc_aftercare"), u.hp > before { u.guardUntil = clock + 3 }
        if rules.contains("k_lamp"), !lamping, u.hp > before, let mate = partners(of: u).first(where: { $0.alive }) { lamping = true; restore(mate, amount * 0.5, from: from); lamping = false }
        if u.hp > before { pop("+\(Int((u.hp - before).rounded()))", at: u, .green) }
    }

    private func soloTimers(_ dt: TimeInterval) {
        if let c = allies.first(where: { $0.spec.id == "clockmaker" && $0.alive }) {      // 시계공: every 8s an ally acts faster for 4s
            clockTimer -= dt
            if clockTimer <= 0, let t = allies.filter({ $0.alive && $0 !== c }).max(by: { $0.cd < $1.cd }) {
                clockTimer = 8; t.hasteUntil = clock + 4; clockCasts += 1; pop("째깍", at: t, .yellow); footFx("fx_clockmaker_gear", CGSize(width: 56, height: 32), on: t); InnSound.skillSound("clockmaker")
            } else if clockTimer <= 0 { clockTimer = 2 }
        }
        if rules.contains("gc_cook"), allies.contains(where: { $0.spec.id == "cook" && $0.alive }) {   // 큰 솥: every 20s all allies +6%
            cardCookT -= dt
            if cardCookT <= 0 { cardCookT = 20; for a in allies where a.alive { if a.hp < a.maxHp { bodyFx("fx_cook_meal", CGSize(width: 48, height: 48), on: a, yFrac: 0.9) }; restore(a, a.maxHp * 0.06, from: nil) }; InnSound.skillSound("cook") }
        }
        if let c = allies.first(where: { $0.spec.id == "cook" && $0.alive }) {             // 요리사: every 12s the weakest ally eats
            cookTimer -= dt
            if cookTimer <= 0 {
                cookTimer = 12
                if let t = allies.filter({ $0.alive && $0.hp < $0.maxHp }).min(by: { $0.hp / $0.maxHp < $1.hp / $1.maxHp }) {
                    restore(t, t.maxHp * 0.12, from: c); meals += 1; InnSound.skillSound("cook"); bodyFx("fx_cook_meal", CGSize(width: 48, height: 48), on: t, yFrac: 0.9)
                } else { cookTimer = 3 }
            }
        }
    }

    private func addSong() {        // 음유시인: each of her attacks adds a "노래" stack (+4% ally attack, max 5, 8s)
        song = song.filter { $0 > clock }
        let bardCard = rules.contains("gc_bard")
        if song.count < (bardCard ? 8 : 5) {
            song.append(clock + (bardCard ? 5 : 8))
            if let b = allies.first(where: { $0.spec.id == "bard" && $0.alive }) { bodyFx("fx_bard_note", CGSize(width: 48, height: 48), on: b, yFrac: 0.6) }
        }
        songPeak = max(songPeak, song.count)
    }
    private func songBonus() -> CGFloat { 1 + 0.04 * CGFloat(song.filter { $0 > clock }.count) }

    private func finish(_ win: Bool) {
        guard phase == .fight else { return }
        if win { judgeWishes(); curfewWon = rules.contains("x_curfew") && clock <= 60 }
        phase = win ? .won : .lost
        banner(win ? "밤이 한 번 지났다" : "여관의 불이 꺼졌다")
        InnSound.play(win ? "victory" : "defeat"); InnHaptic.fire(win ? .win : .lose)
        var left: [String: CGFloat] = [:]
        for a in allies { left[a.spec.id] = a.alive ? max(0.05, a.hp / a.maxHp) : 0 }
        onFinish?(win, left, wishesMet)
    }

    // MARK: combat
    private func strike(_ u: Unit, _ target: Unit) {
        guard u.alive else { return }
        var t = target
        if !t.alive, let n = (u.side == .ally ? foes : allies).first(where: { $0.alive }) { t = n }
        u.attacks += 1
        if u.side == .ally, u.spec.id == "innkeeper" { InnSound.play(u.row == 0 ? "atk_innkeeper_key" : "atk_innkeeper_lantern", volume: 0.7) }
        else { InnSound.strikeSound(u.spec.id, base: u.spec.base, ally: u.side == .ally) }
        let boost = u.side == .ally ? damageBonus : encounter.foeAtk * (u.spec.isBoss ? encounter.bossAtk : 1) * (u.elite != nil ? 1.3 : 1)
        var dmg = u.spec.atk * boost * (u.side == .ally ? chorusBonus() * legacy * songBonus() * (u.grown ? 1.1 : 1) * u.nextBonus : 1)
        let empowered = u.side == .ally && u.nextBonus > 1
        if u.side == .ally { u.nextBonus = 1; u.bondFocus = nil }
        if u.side == .ally, u.bondBurnMul > 1 { if t.burn > 0 { dmg *= u.bondBurnMul }; u.bondBurnMul = 1 }   // docs/24 사서·사냥꾼
        if u.side == .ally, rules.contains("x_lone") { dmg *= allies.count == 1 ? 1.35 : 0.9 }
        if u.side == .ally, rules.contains("x_hush"), clock < 10 { dmg *= 1.4 }   // 숨죽인 밤: first 10s +40%
        if u.side == .ally, u.spec.id == "innkeeper" { dmg *= JourneyState.keeperAtk(row: u.row) }   // same attack motion for key and lantern
        if u.side == .ally {
            let n = foes.filter { $0.alive }.count
            if waveFirst { waveFirst = false; if rules.contains("cc_opener") { dmg *= 1.8; pop("선수!", at: u, .yellow) } }
            if rules.contains("cc_finisher") { dmg *= t.hp <= t.maxHp * 0.3 ? 1.35 : 0.95 }
            if rules.contains("cc_focus") {
                if u.focusTarget === t { u.focusN = min(5, u.focusN + 1) } else { u.focusTarget = t; u.focusN = 0 }
                dmg *= 1 + 0.06 * CGFloat(u.focusN)
            }
            if rules.contains("cc_crowd") { dmg *= n >= 4 ? 1.12 : 0.92 }
            if rules.contains("cc_duel"), n >= 4 { dmg *= 0.95 }
        }
        if u.side == .ally {
            if ru("hunter", u) { dmg *= 0.85 }
            if ru("dragon", u) { dmg *= 0.9 }
            if ru("rabbit", u), u.hp <= u.maxHp * 0.5 { dmg *= 0.85 }
            if ru("librarian", u) { dmg *= t.burn > 0 ? 1.4 : 0.85 }
            if ru("potter", u), u.wrath { dmg *= 1.2 }
            if ru("giant", u), u.attacks % 4 == 0 { for f in foes where f.alive { f.busy = max(f.busy, 0.5) }; pop("쿵!", at: u, .yellow); shake(3); for f in foes where f.alive { footFx("fx_giant_stone", CGSize(width: 48, height: 40), on: f) } }
        }
        if u.side == .ally, u.spec.id == "bard" { addSong() }
        if u.spec.id == "librarian", t.alive { t.markUntil = clock + 4; pop("먹물", at: t, .systemIndigo); bodyFx("fx_librarian_bookmark", CGSize(width: 32, height: 40), on: t, yFrac: 0.95); InnSound.skillSound("librarian") }
        if u.spec.id == "dragon", u.attacks % 3 == 0 {      // 용: every 3rd attack is a wide flame
            blast(at: t.node.position, radius: 150, dmg: dmg * 1.2, by: u, chain: 0)
            for f in foes where f.alive && dist(f.node.position, t.node.position) <= 150 { f.burn = ru("dragon", u) ? 5 : 3; f.burnTick = 1; dragonEmbers(on: f) }
            dragonBreathFx(u)
            pop("불꽃!", at: u, .orange); dmg = 0; InnSound.skillSound("dragon")
        }
        if dmg == 0 { InnSound.play("tick", volume: 0.3); return }
        let from = CGPoint(x: u.x + (u.side == .ally ? 24 : -24), y: u.node.position.y + u.spec.top * 0.55 * u.node.xScale)
        let fly = { (color: UIColor, done: @escaping () -> Void) in
            let to = CGPoint(x: t.x + (t.side == .foe ? -14 : 14), y: t.node.position.y + t.spec.top * 0.5)
            let p: SKNode
            var start = from
            if u.side == .ally, u.spec.id == "innkeeper", u.row != 0, let b = self.lanternBolt() {
                start = self.keeperPoint(u, x: 251, y: 132)
                b.zRotation = atan2(to.y - start.y, to.x - start.x)
                p = b
            } else if u.side == .ally, u.spec.id == "hunter", let b = self.loopSprite("fx_hunter_arrow", size: CGSize(width: 48, height: 24), anchor: CGPoint(x: 46.0 / 48.0, y: 1 - 13.0 / 24.0)) {
                b.zRotation = atan2(to.y - start.y, to.x - start.x)
                p = b
            } else if u.side == .ally, u.spec.id == "witch", let b = self.loopSprite("fx_witch_rune", size: CGSize(width: 32, height: 32), anchor: CGPoint(x: 0.5, y: 0.5)) {
                p = b
            } else {
                let dot = SKShapeNode(circleOfRadius: u.spec.base == "witch" ? 6 : 4)
                dot.fillColor = color; dot.strokeColor = .clear
                p = dot
            }
            p.position = start; p.zPosition = 500
            self.world.addChild(p)
            let time = max(0.08, TimeInterval(hypot(to.x - start.x, to.y - start.y) / 520))
            p.run(.sequence([.move(to: to, duration: time), .removeFromParent()]), completion: done)
        }
        switch u.spec.base {
        case "hunter":
            let ignite = syn.fire && u.attacks % (ru("hunter", u) ? 2 : 3) == 0
            fly(ignite ? .orange : UIColor(red: 0.95, green: 0.9, blue: 0.7, alpha: 1)) { [weak self] in
                guard let self, t.alive else { return }
                self.hurt(t, dmg, from: u, chain: 0)
                if ignite { t.burn = 3; t.burnTick = 1; self.pop("불붙음", at: t, .orange); InnSound.skillSound("hunter"); self.footFx("fx_hunter_ignite", CGSize(width: 40, height: 40), on: t) }
            }
        case "witch":
            fly(UIColor(red: 0.7, green: 0.5, blue: 1, alpha: 1)) { [weak self] in
                guard let self else { return }
                if self.act.contains("용의 숨결") && u.spec.id == "dragon" && t.alive { t.burn = self.ru("dragon", u) ? 5 : 3; t.burnTick = 1; self.synFx("breath", at: t) }
                let burning = t.burn > 0
                let n = self.blast(at: t.node.position, radius: self.ru("witch", u) ? 119 : 95, dmg: dmg, by: u, chain: 0)
                if self.ru("witch", u), n >= 3 { u.cd = max(0, u.cd - 1) }
                if burning && self.syn.fire { self.explode(t, chain: 1) }
            }
        case "innkeeper":
            fly(UIColor(red: 1, green: 0.85, blue: 0.4, alpha: 1)) { [weak self] in
                guard let self, t.alive else { return }
                self.hurt(t, dmg, from: u, chain: 0)
                self.keeperHitFx(row: u.row, at: t)
            }
            bondCount = u.attacks % 4; bondHalted = false
            if u.attacks % 4 == 0 { fireBonds(keeper: u, target: t) }      // docs/24: every 4th innkeeper attack
            if u.attacks % (ru("innkeeper", u) ? 3 : 5) == 0 {
                let h: CGFloat = (act.contains("온기") ? 6 : 5) - (ru("innkeeper", u) ? 1 : 0)
                for a in allies where a.alive { a.hp = min(a.maxHp, a.hp + h); pop("+\(Int(h))", at: a, .green) }
                if act.contains("온기"), let a = allies.first(where: { $0.alive }) { synFx("warmth", at: a) }
                InnSound.skillSound("innkeeper")
            }
        case "tailor":
            hurt(t, dmg, from: u, chain: 0)
            if u.attacks % 3 == 0, let ally = allies.filter({ $0.alive }).min(by: { $0.hp / $0.maxHp < $1.hp / $1.maxHp }) {
                let two = ru("tailor", u)
                let targets = two ? Array(allies.filter { $0.alive }.sorted { $0.hp / $0.maxHp < $1.hp / $1.maxHp }.prefix(2)) : [ally]
                for a in targets { let v: CGFloat = two ? 11 : 18; a.shield += v; pop("방벽 +\(Int(v))", at: a, .cyan); tailorWardFx(from: u, to: a) }
                InnSound.skillSound("tailor")
            }
        case "slime_mage":
            fly(UIColor(red: 0.5, green: 0.9, blue: 0.6, alpha: 1)) { [weak self] in
                guard let self, t.alive else { return }
                self.hurt(t, dmg, from: u, chain: 0)
            }
        case "slime_king":
            let slam = u.attacks % 4 == 0
            if slam {
                shake(5)
                for a in allies where a.alive && a.row == 0 { hurt(a, dmg * 0.9, from: u, chain: 0) }
                pop("내려치기!", at: u, .yellow)
            } else { hurt(t, dmg, from: u, chain: 0) }
        default:
            hurt(t, dmg, from: u, chain: 0)
        }
        if empowered {
            if u.spec.id == "swordsman" { bodyFx("fx_swordsman_edge", CGSize(width: 56, height: 48), on: t) }
            if u.spec.id == "ferryman" { footFx("fx_ferryman_ripple", CGSize(width: 64, height: 32), on: t) }
        }
        InnSound.play("tick", volume: 0.3)
    }

    /// docs/24 여관 인연. Every living guest fires its own bond once per trigger. Values are first drafts (sim.py check pending).
    private func fireBonds(keeper k: Unit, target t: Unit) {
        guard k.alive else { return }
        let team = allies.filter { $0.alive }
        let guests = team.filter { $0.spec.id != "innkeeper" }
        func wall(_ a: Unit, _ pct: CGFloat) { a.shield += a.maxHp * pct; pop("방벽", at: a, .cyan) }
        func heal(_ a: Unit, _ pct: CGFloat) { a.hp = min(a.maxHp, a.hp + a.maxHp * pct) }
        for g in guests {
            switch g.spec.id {
            case "tailor":      wall(g, 0.08); wall(k, 0.08)
            case "giant":       wall(g, 0.08); wall(k, 0.08); if let f = foes.first(where: { $0.alive }) { f.busy = max(f.busy, 0.5) }
            case "potter":      let extra: CGFloat = g.shield > 0 ? 0.04 : 0; wall(g, 0.08 + extra); wall(k, 0.08)
            case "swordsman":   wall(g, 0.08); wall(k, 0.08); g.nextBonus *= 1.2
            case "bathkeeper":  wall(g, 0.08); wall(k, 0.08); if let w = team.min(by: { $0.hp / $0.maxHp < $1.hp / $1.maxHp }) { heal(w, 0.03) }
            case "hunter":      g.nextBonus *= 1.5; g.bondBurnMul = 1.2
            case "witch":       g.nextBonus *= 1.5
            case "librarian":   g.bondBurnMul = 1.5
            case "dragon":      g.nextBonus *= 1.5; for f in foes where f.alive && f.burn > 0 { f.burn += 1 }
            case "ferryman":    g.nextBonus *= 1.5; g.bondFocus = t
            case "cook":        for a in team { heal(a, 0.03) }; g.cd = max(0, g.cd - 0.3)
            case "bard":        for a in team { heal(a, 0.03) }; addSong()
            case "clockmaker": for a in team { heal(a, 0.03) }; for f in foes where f.alive { f.busy = max(f.busy, 0.3) }
            case "guide":       for a in team { heal(a, 0.03) }
            case "courier":     g.hasteUntil = max(g.hasteUntil, clock + 4); k.cd = max(0, k.cd - 0.2)
            case "rabbit":      if g.hp <= g.maxHp * 0.5 { g.dodgeReady = true } else { heal(g, 0.03) }
            default: break
            }
            pop("인연", at: g, .systemYellow); bondMotif(g)
        }
        if !guests.isEmpty { InnSound.skillSound("innkeeper") }
    }

    @discardableResult
    private func blast(at p: CGPoint, radius: CGFloat, dmg: CGFloat, by: Unit?, chain: Int) -> Int {
        let ring = SKShapeNode(circleOfRadius: radius)
        ring.strokeColor = UIColor(red: 0.7, green: 0.5, blue: 1, alpha: 1); ring.fillColor = .clear; ring.lineWidth = 2
        ring.position = CGPoint(x: p.x, y: p.y + 30); ring.zPosition = 400; world.addChild(ring)
        ring.run(.sequence([.group([.fadeOut(withDuration: 0.3), .scale(to: 1.3, duration: 0.3)]), .removeFromParent()]))
        var n = 0
        for f in foes where f.alive && dist(f.node.position, p) <= radius {
            n += 1
            if by?.spec.id == "witch" { footFx("fx_witch_rift", CGSize(width: 56, height: 56), on: f, duration: 0.32) }
            hurt(f, dmg, from: by, chain: chain)
        }
        return n
    }

    /// Chain step: an exploding burning enemy hurts and ignites neighbours. Stops after 2 steps.
    private func explode(_ source: Unit, chain: Int) {
        guard chain <= 2 else { return }
        chainText = "연쇄 ×\(chain)"; InnSound.skillSound("witch")
        addChorus()
        pop("폭발 ×\(chain)", at: source, .orange); synFx(act.contains("금서") ? "tome" : "blaze", at: source)
        let spark = SKShapeNode(circleOfRadius: 40)
        spark.fillColor = UIColor.orange.withAlphaComponent(0.35); spark.strokeColor = .clear
        spark.position = CGPoint(x: source.x, y: source.node.position.y + 30); spark.zPosition = 450; world.addChild(spark)
        spark.run(.sequence([.fadeOut(withDuration: 0.35), .removeFromParent()]))
        source.burn = 0
        for f in foes where f.alive && f !== source && dist(f.node.position, source.node.position) <= (act.contains("금서") ? 156 : 120) {
            hurt(f, 10, from: nil, chain: chain, color: .orange)
            if chain < 2 { f.burn = 3; f.burnTick = 1; explode(f, chain: chain + 1) }
        }
        if rules.contains("sc_fire"), let n = foes.filter({ $0.alive && $0 !== source && $0.burn <= 0 }).min(by: { dist($0.node.position, source.node.position) < dist($1.node.position, source.node.position) }) {
            n.burn = 3; n.burnTick = 1; pop("옮겨붙음", at: n, .orange)   // 옮겨붙는 불
        }
        run(.sequence([.wait(forDuration: 1.2), .run { [weak self] in self?.chainText = "" }]), withKey: "chainText")
    }

    private func hurt(_ u: Unit, _ amount: CGFloat, from: Unit?, chain: Int, color: UIColor = .white) {
        guard u.alive else { return }
        if u.immuneUntil > clock { pop("무적", at: u, .gray); return }
        if u.side == .foe, let a = from, a.side == .ally, foes.contains(where: { $0.alive && $0.phase2 && $0.spec.id == "abyss_being" }), Int.random(in: 0..<5) == 0 { pop("빗나감", at: u, .gray); return }   // 심연 2페이즈 암전
        if u.side == .ally, let atk = from, atk.side == .foe, tryDodge(u, attacker: atk) { return }
        var amount = amount
        if u.side == .ally {
            if rules.contains("cc_revenge") { amount *= 1.05; if clock >= u.revengeAt { u.revengeAt = clock + 2; u.nextBonus = min(1.6, u.nextBonus * 1.25) } }
            if u.guardUntil > clock { amount *= 0.85 }
            if rules.contains("x_curfew"), clock > 60 { amount *= 1.2 }   // 통금: past 60s damage taken +20%
            if rules.contains("cc_vanguard"), u.row == 0, clock >= vanT, from?.side == .foe, let b = allies.filter({ $0.alive && $0.row == 1 }).randomElement() { vanT = clock + 3; b.shield += 6; pop("방벽 +6", at: b, .cyan) }
            if rules.contains("k_thread"), !sharing, let mate = partners(of: u).first(where: { $0.alive }) {          // 엉킨 실타래
                let part = amount * 0.2; amount -= part; sharing = true; hurt(mate, part, from: nil, chain: 9); sharing = false
            }
        }
        if u.side == .foe, u.markUntil > clock { amount *= 1.25 }         // 사서: marked foes
        if u.side == .ally, u.spec.id == "giant" { amount *= 0.85; if gated("giant", 0.4) { bodyFx("fx_giant_stone", CGSize(width: 48, height: 40), on: u, yFrac: 0.4, duration: 0.2) } }       // 거인: takes 15% less
        var left = amount
        if u.shield > 0 {
            let soak = min(u.shield, left); u.shield -= soak; left -= soak; u.soaked += soak
            if u.shield <= 0 && u.side == .ally { shieldBroke(u) }
        }
        u.hp -= left; u.taken += left
        if u.side == .ally, u.hp <= 0 {
            if rules.contains("cc_grit"), !u.gritUsed { u.gritUsed = true; u.hp = 1; pop("버텼다", at: u, .white) }
            else if rules.contains("k_ticket"), u.grown, !u.ticketUsed { u.ticketUsed = true; u.hp = u.maxHp * 0.2; pop("쪽지", at: u, .white) }
        }
        if u.side == .ally, act.contains("철옹성"), u.spec.id == "giant", let atk = from, atk.alive, atk.side == .foe {
            pop("반격", at: u, .yellow); InnSound.skillSound("giant"); hurt(atk, 6, from: nil, chain: 9, color: .yellow)
            if rules.contains("sc_gate") {                              // 철벽 반격: 앞줄 적 전체에 거인 공격의 40%
                let live = foes.filter { $0.alive && $0 !== atk }
                for f in (live.filter { $0.row == 0 }) { hurt(f, u.spec.atk * 0.4, from: nil, chain: 9, color: .yellow) }
            }
        }
        pop("\(Int(amount.rounded()))", at: u, color)
        if u.side == .ally { InnSound.hurtSound(u.spec.id) } else { InnSound.play("hit_foe", volume: 0.2) }
        InnHaptic.fire(u.side == .ally ? .hitAlly : .hitFoe)
        u.sprite.run(.sequence([.colorize(with: .white, colorBlendFactor: 0.8, duration: 0.04), .colorize(with: u.restColor, colorBlendFactor: u.restBlend, duration: 0.1)]))
        if u.hp <= 0 { die(u, by: from) }
        else if u.side == .foe, u.spec.id == "dawn_guardian" {
            if !u.phase2, u.hp <= u.maxHp * 0.66 { enterPhase2(u) }
            else if u.phase2, !u.phase3, u.hp <= u.maxHp * 0.33 { enterPhase3(u) }
        }
        else if u.side == .foe, u.spec.isBoss, !u.phase2, u.hp <= u.maxHp * 0.5 { enterPhase2(u) }
        else if u.busy <= 0 { u.busy = 0.18; setPose(u, "hit") }
    }

    /// Boss phase change: 1.5s invulnerable, banner + shake, then faster attacks. Per-boss moves hook in here (docs/16).
    private func enterPhase2(_ u: Unit) {
        u.phase2 = true; u.immuneUntil = clock + 1.5; u.busy = 1.5; u.pending = nil
        if rules.contains("k_knob") { for a in allies where a.alive { a.shield += 10 } }
        banner(u.spec.name + " 분노!"); shake(8); InnSound.play("phase"); InnHaptic.fire(.phase)
        if u.spec.id != "abyss_being" { playMove(u, "phase2") }
        switch u.spec.id {
        case "slime_king":      // 분열: 작은 슬라임 2마리
            for _ in 0..<2 { spawnMinion("slime", hpScale: 0.6, near: u) }
            pop("분열!", at: u, .cyan)
        case "wolf_alpha":      // 하울링: 졸개 공격 속도 +30% (8초)
            u.howlUntil = clock + 8; playMove(u, "howl"); pop("하울링!", at: u, .systemPurple)
        case "orc_chief": u.bossT = min(u.bossT, 3)
        case "skeleton_captain": for _ in 0..<2 { spawnMinion("skeleton", hpScale: 0.8, near: u) }; pop("해골 병사!", at: u, .systemPurple)
        case "abyss_being": playMove(u, "darkness"); pop("시야 암전!", at: u, .purple)
        case "dawn_guardian": u.bossT = 3; pop("문이 흔들린다", at: u, .cyan)
        default: break
        }
        u.sprite.run(.sequence([.colorize(with: .red, colorBlendFactor: 0.6, duration: 0.2), .colorize(with: u.restColor, colorBlendFactor: u.restBlend, duration: 0.6)]))
    }

    /// 새벽 문 수호자 3페이즈: 새벽 재촉 — 모든 공격이 빨라진다(update의 cdm).
    private func enterPhase3(_ u: Unit) {
        u.phase3 = true; u.immuneUntil = clock + 1.5; u.busy = 1.5; u.pending = nil
        if rules.contains("k_knob") { for a in allies where a.alive { a.shield += 10 } }
        playMove(u, "phase3"); banner("새벽 재촉!"); shake(10); InnSound.play("phase"); InnHaptic.fire(.phase); pop("새벽 재촉!", at: u, .yellow)
        u.sprite.run(.sequence([.colorize(with: .yellow, colorBlendFactor: 0.6, duration: 0.2), .colorize(with: u.restColor, colorBlendFactor: u.restBlend, duration: 0.6)]))
    }

    private func needleBurst(from u: Unit, name: String = "바늘!", dmg: CGFloat = 9, color: UIColor = .cyan) {
        pop(name, at: u, color)
        addChorus()
        let wide = rules.contains("sc_needle") && name == "바늘!"   // 세 갈래 바늘: 3명, 피해 -25%
        let dmg = wide ? dmg * 0.75 : dmg
        for f in foes.filter({ $0.alive }).sorted(by: { dist($0.node.position, u.node.position) < dist($1.node.position, u.node.position) }).prefix(wide ? 3 : 2) {
            let n = SKShapeNode(rectOf: CGSize(width: 10, height: 2))
            n.fillColor = color; n.strokeColor = .clear; n.position = CGPoint(x: u.x, y: u.node.position.y + 40); n.zPosition = 500
            world.addChild(n)
            n.run(.sequence([.move(to: CGPoint(x: f.x, y: f.node.position.y + 30), duration: 0.18), .removeFromParent()])) { [weak self] in
                self?.hurt(f, dmg, from: nil, chain: 9, color: color)
            }
        }
    }

    // MARK: character skill fx (docs/battle-preview/CHARACTER_FX_HANDOFF.md: 6 equal cuts on one row)
    private var reduceMotion: Bool { UIAccessibility.isReduceMotionEnabled }

    private func sheetCuts(_ name: String) -> [SKTexture] {
        guard let sheet = InnArt.image(name)?.cgImage else { return [] }
        let w = sheet.width / 6
        return (0..<6).compactMap { InnArt.texture(name, crop: CGRect(x: $0 * w, y: 0, width: w, height: sheet.height)) }
    }

    /// One-shot sheet. "동작 줄이기": the 2nd cut is held and faded instead of animating.
    @discardableResult
    private func sheetFx(_ name: String, size: CGSize, at p: CGPoint, z: CGFloat, duration: TimeInterval, anchor: CGPoint = CGPoint(x: 0.5, y: 0.5), rotation: CGFloat = 0) -> SKSpriteNode? {
        let cuts = sheetCuts(name)
        guard cuts.count == 6 else { return nil }
        let s = SKSpriteNode(texture: cuts[reduceMotion ? 2 : 0], size: size)
        s.anchorPoint = anchor; s.position = p; s.zPosition = z; s.zRotation = rotation
        world.addChild(s)
        if reduceMotion { s.run(.sequence([.wait(forDuration: duration * 0.6), .fadeOut(withDuration: duration * 0.4), .removeFromParent()])) }
        else { s.run(.sequence([.animate(with: cuts, timePerFrame: duration / 6, resize: false, restore: false), .removeFromParent()])) }
        return s
    }

    /// Point on a unit's body from a cut pixel (origin top-left, foot anchor from the handoff table), scaled to the on-screen sprite.
    private func cutPoint(_ u: Unit, cutX: CGFloat, cutY: CGFloat, footX: CGFloat, footY: CGFloat) -> CGPoint {
        let s = u.spec.height / u.spec.frame.height
        return CGPoint(x: u.x + (cutX - footX) * s, y: u.node.position.y + (footY - cutY) * s)
    }
    private func keeperPoint(_ u: Unit, x: CGFloat, y: CGFloat) -> CGPoint { cutPoint(u, cutX: x, cutY: y, footX: 146.5, footY: 285) }

    /// Lumière: key sweep follows the upward swing, lantern gathers light at the wick.
    private func keeperStartFx(_ u: Unit) {
        if u.row == 0 {
            sheetFx("fx_keeper_key_sweep", size: CGSize(width: 96, height: 80), at: keeperPoint(u, x: 245, y: 90), z: u.node.zPosition + 0.5, duration: 0.18)
        } else {
            sheetFx("fx_keeper_lantern_charge", size: CGSize(width: 48, height: 48), at: keeperPoint(u, x: 72, y: 123), z: u.node.zPosition + 0.5, duration: 0.15)
        }
    }

    /// Looping projectile sheet; `anchor` is the head of the cell (reduce motion holds the 2nd cut).
    private func loopSprite(_ name: String, size: CGSize, anchor: CGPoint) -> SKSpriteNode? {
        let cuts = sheetCuts(name)
        guard cuts.count == 6 else { return nil }
        let s = SKSpriteNode(texture: cuts[reduceMotion ? 2 : 0], size: size)
        s.anchorPoint = anchor
        if !reduceMotion { s.run(.repeatForever(.animate(with: cuts, timePerFrame: 0.05, resize: false, restore: false))) }
        return s
    }

    /// Looping lantern bolt; the wick head (39,12) of the 48x24 cell sits on the flight path.
    private func lanternBolt() -> SKSpriteNode? {
        loopSprite("fx_keeper_lantern_bolt", size: CGSize(width: 48, height: 24), anchor: CGPoint(x: 39.0 / 48.0, y: 0.5))
    }

    /// Guest sheets (assets/fx 2–5차). Body marks sit at `yFrac` of the unit's height, foot marks use the cell's 70% line on the feet.
    private var fxGate: [String: TimeInterval] = [:]
    private func gated(_ key: String, _ every: TimeInterval) -> Bool {
        if let t = fxGate[key], clock < t { return false }
        fxGate[key] = clock + every; return true
    }
    private func bodyFx(_ name: String, _ size: CGSize, on u: Unit, yFrac: CGFloat = 0.5, duration: TimeInterval = 0.32) {
        sheetFx(name, size: size, at: CGPoint(x: u.x, y: u.node.position.y + u.spec.top * yFrac), z: u.node.zPosition + 0.5, duration: duration)
    }
    private func footFx(_ name: String, _ size: CGSize, on u: Unit, duration: TimeInterval = 0.32) {
        sheetFx(name, size: size, at: CGPoint(x: u.x, y: u.node.position.y), z: u.node.zPosition - 0.5, duration: duration, anchor: CGPoint(x: 0.5, y: 0.3))
    }

    /// docs/24 bond motif: the guest's own mark when its bond actually fired.
    private func bondMotif(_ g: Unit) {
        switch g.spec.id {
        case "tailor": footFx("fx_tailor_ward", CGSize(width: 80, height: 32), on: g, duration: 0.59)
        case "giant": bodyFx("fx_giant_stone", CGSize(width: 48, height: 40), on: g, yFrac: 0.4)
        case "potter": footFx("fx_potter_clay", CGSize(width: 56, height: 32), on: g)
        case "swordsman": bodyFx("fx_swordsman_edge", CGSize(width: 56, height: 48), on: g)
        case "bathkeeper": footFx("fx_bathkeeper_steam", CGSize(width: 48, height: 48), on: g)
        case "hunter": bodyFx("fx_hunter_ignite", CGSize(width: 40, height: 40), on: g, yFrac: 0.4)
        case "witch": bodyFx("fx_witch_rune", CGSize(width: 32, height: 32), on: g, yFrac: 0.6)
        case "librarian": bodyFx("fx_librarian_bookmark", CGSize(width: 32, height: 40), on: g, yFrac: 0.9)
        case "ferryman": footFx("fx_ferryman_ripple", CGSize(width: 64, height: 32), on: g)
        case "cook": bodyFx("fx_cook_meal", CGSize(width: 48, height: 48), on: g, yFrac: 0.9)
        case "bard": bodyFx("fx_bard_note", CGSize(width: 48, height: 48), on: g, yFrac: 0.6)
        case "clockmaker": footFx("fx_clockmaker_gear", CGSize(width: 56, height: 32), on: g)
        case "guide": footFx("fx_guide_waymark", CGSize(width: 48, height: 32), on: g)
        case "courier": bodyFx("fx_courier_seal", CGSize(width: 48, height: 32), on: g)
        case "rabbit": footFx("fx_rabbit_step", CGSize(width: 48, height: 40), on: g)
        default: break
        }
    }

    /// Lumière's key/lantern impact (0.35s).
    private func keeperHitFx(row: Int, at t: Unit) {
        let name = row == 0 ? "fx_keeper_key_hit" : "fx_keeper_lantern_hit"
        let size = row == 0 ? CGSize(width: 48, height: 48) : CGSize(width: 56, height: 56)
        sheetFx(name, size: size, at: CGPoint(x: t.x, y: t.node.position.y + t.spec.top * 0.45), z: t.node.zPosition + 0.5, duration: 0.35)
    }

    /// Tailor: thread from the needle tip to the ward receiver, then the stitched ring at its feet (0.14s / 0.59s).
    private func tailorWardFx(from u: Unit, to a: Unit) {
        let tip = cutPoint(u, cutX: 311, cutY: 100, footX: 177, footY: 280)
        let end = CGPoint(x: a.x, y: a.node.position.y + a.spec.top * 0.3)
        let len = max(24, hypot(end.x - tip.x, end.y - tip.y))
        sheetFx("fx_tailor_thread", size: CGSize(width: len, height: 32), at: tip, z: a.node.zPosition + 0.5, duration: 0.14,
                anchor: CGPoint(x: 0, y: 0.5), rotation: atan2(end.y - tip.y, end.x - tip.x))
        sheetFx("fx_tailor_ward", size: CGSize(width: 80, height: 32), at: CGPoint(x: a.x, y: a.node.position.y + 4), z: a.node.zPosition - 0.5, duration: 0.59)
    }

    /// Dragon: low flame from the mouth (0.35s) anchored at (0.03, 0.66) from the top.
    private func dragonBreathFx(_ u: Unit) {
        let mouth = cutPoint(u, cutX: 229, cutY: 145, footX: 235.5, footY: 461)
        sheetFx("fx_dragon_breath", size: CGSize(width: 160, height: 48), at: mouth, z: u.node.zPosition + 0.5, duration: 0.35, anchor: CGPoint(x: 0.03, y: 0.34))
    }

    /// Embers stay on a burning foe until the burn ends (2nd cut held under 동작 줄이기).
    private func dragonEmbers(on f: Unit) {
        f.embers?.removeFromParent(); f.embers = nil
        let cuts = sheetCuts("fx_dragon_embers")
        guard cuts.count == 6 else { return }
        let s = SKSpriteNode(texture: cuts[reduceMotion ? 2 : 0], size: CGSize(width: 48, height: 40))
        s.anchorPoint = CGPoint(x: 0.5, y: 0.22)
        s.position = CGPoint(x: f.x, y: f.node.position.y); s.zPosition = f.node.zPosition + 0.5
        world.addChild(s)
        if !reduceMotion { s.run(.repeatForever(.animate(with: cuts, timePerFrame: 0.27 / 6, resize: false, restore: false))) }
        f.embers = s
    }

    // MARK: synergy fx (assets/fx/synergy.md: 6 cuts of 128px, 75ms each, drawn behind HP bars)
    private func synFx(_ id: String, at u: Unit) {
        guard act.count > 0, let sheet = InnArt.image("fx_synergy_" + id)?.cgImage else { return }
        let n = max(1, sheet.width / 128)
        let cuts = (0..<n).compactMap { InnArt.texture("fx_synergy_" + id, crop: CGRect(x: $0 * 128, y: 0, width: 128, height: sheet.height)) }
        guard let first = cuts.first else { return }
        let s = SKSpriteNode(texture: first, size: CGSize(width: 144, height: 144))      // 1.5x for readability
        s.position = CGPoint(x: u.x, y: u.node.position.y + u.spec.top * 0.45)
        if let name = Self.fxName[id] { flash(name) }
        s.zPosition = u.node.zPosition - 0.5
        world.addChild(s)
        s.run(.sequence([.animate(with: cuts, timePerFrame: 0.075, resize: false, restore: false), .removeFromParent()]))
    }

    /// Link line between two allies' feet. Stays on for the whole fight at 25% and brightens when its synergy fires.
    private func linkFx(_ a: Unit, _ b: Unit, name: String) {
        guard let sheet = InnArt.image("fx_synergy_link")?.cgImage else { return }
        let n = max(1, sheet.width / 128)
        let cuts = (0..<n).compactMap { InnArt.texture("fx_synergy_link", crop: CGRect(x: $0 * 128 + 32, y: 0, width: 64, height: sheet.height)) }
        guard let first = cuts.first else { return }
        let p = a.node.position, q = b.node.position
        let len = max(8, hypot(q.x - p.x, q.y - p.y))
        let s = SKSpriteNode(texture: first, size: CGSize(width: len, height: 16))
        s.position = CGPoint(x: (p.x + q.x) / 2, y: (p.y + q.y) / 2 + 4)
        s.zRotation = atan2(q.y - p.y, q.x - p.x)
        s.zPosition = min(a.node.zPosition, b.node.zPosition) - 0.6
        s.alpha = 1                                                    // bright for the first 1.5s, then settles to 25%
        world.addChild(s)
        s.run(.repeatForever(.animate(with: cuts, timePerFrame: 0.1, resize: false, restore: false)))
        s.run(.sequence([.wait(forDuration: 1.5), .fadeAlpha(to: 0.25, duration: 0.5)]), withKey: "glow")
        links.append((name, s))
    }

    /// A synergy fired: light its HUD name and brighten its link line.
    private func flash(_ name: String) {
        litSynergies.insert(name)
        if rules.contains("k_chime"), let syn = JourneyState.synergyTable.first(where: { $0.name == name }) {
            for a in allies where a.alive && syn.needs.contains(JourneyState.kin(a.spec.id)) { a.cd = max(0, a.cd - 0.3) }
        }
        run(.sequence([.wait(forDuration: 0.8), .run { [weak self] in self?.litSynergies.remove(name) }]), withKey: "lit_" + name)
        for l in links where l.name == name {
            l.node.run(.sequence([.fadeAlpha(to: 1, duration: 0.1), .wait(forDuration: 0.5), .fadeAlpha(to: 0.25, duration: 0.4)]), withKey: "glow")
        }
    }

    // MARK: synergy helpers
    private func shieldBroke(_ u: Unit) {
        u.shieldBrokeUntil = clock + 1.2
        if u.spec.id == "tailor" || allies.contains(where: { $0.alive && $0.spec.id == "tailor" }) {
            sheetFx("fx_tailor_ward_break", size: CGSize(width: 48, height: 48), at: CGPoint(x: u.x, y: u.node.position.y + u.spec.top * 0.4), z: u.node.zPosition + 0.5, duration: 0.20)
        }
        if rules.contains("k_shield") { for f in foes where f.alive && dist(f.node.position, u.node.position) <= 220 { f.busy = max(f.busy, 0.5) }; pop("방패 못", at: u, .yellow) }
        if ru("potter", u), !u.wrath { u.wrath = true; pop("공격 +20%", at: u, .orange); footFx("fx_potter_clay", CGSize(width: 56, height: 32), on: u) }
        if syn.needle { needleBurst(from: u); synFx("needle", at: u) }
        if act.contains("파편") { synFx("shard", at: u); needleBurst(from: u, name: "파편!", dmg: 8, color: UIColor(red: 0.85, green: 0.6, blue: 0.4, alpha: 1)) }
        if act.contains("든든한 밥상") {
            let big = rules.contains("sc_table")                       // 넉넉한 밥상: 12%, 같은 동료 15초 쿨다운
            if !big || clock >= u.tableAt {
                if big { u.tableAt = clock + 15 }
                synFx("meal", at: u); u.hp = min(u.maxHp, u.hp + u.maxHp * (big ? 0.12 : 0.08)); pop("+밥상", at: u, .green)
            }
        }
    }

    private func chorusBonus() -> CGFloat {
        guard act.contains("후렴") else { return 1 }
        return 1 + 0.1 * CGFloat(chorus.filter { $0 > clock }.count)
    }

    private func addChorus() {
        guard act.contains("후렴") else { return }
        chorus = chorus.filter { $0 > clock }
        let n = act.contains("태엽 노래") ? 2 : 1, cap = act.contains("태엽 노래") ? 4 : 3
        var added = false
        for _ in 0..<n where chorus.count < cap { chorus.append(clock + 6); added = true }
        if added, rules.contains("sc_chorus") { for a in allies where a.alive { a.shield += 4 } }   // 합창의 막
        if let bard = allies.first(where: { $0.spec.id == "bard" && $0.alive }) { synFx(act.contains("태엽 노래") ? "chime" : "chorus", at: bard); pop("후렴 ×\(chorus.count)", at: bard, .systemPink); InnSound.skillSound("bard") }
    }

    /// 달빛 질주 (first hit per wave, front row) and 달의 온천 (rabbit 15%). Returns true when the hit is avoided.
    private func tryDodge(_ u: Unit, attacker: Unit) -> Bool {
        var dodged = false
        if u.dodgeReady { u.dodgeReady = false; dodged = true }
        else if ru("rabbit", u), u.hp <= u.maxHp * 0.5, Int.random(in: 0..<100) < 20 { dodged = true }
        else if act.contains("달의 온천") && u.spec.id == "rabbit" && Int.random(in: 0..<100) < 15 { dodged = true }
        guard dodged else { return false }
        pop("회피", at: u, .white); if act.contains("달빛 질주") { synFx("dash", at: u) }
        if u.spec.id == "rabbit" { dodges += 1; InnSound.skillSound("rabbit"); footFx("fx_rabbit_step", CGSize(width: 48, height: 40), on: u) }
        if rules.contains("sc_lunar") { for a in allies where a.alive { a.lunarUntil = max(a.lunarUntil, clock + 3) } }   // 달빛 걸음
        if act.contains("달빛 질주"), attacker.alive { hurt(attacker, 8, from: nil, chain: 9, color: .white) }
        if act.contains("달의 온천") { synFx("spring", at: u); u.hp = min(u.maxHp, u.hp + u.maxHp * 0.05); pop("+온천", at: u, .green) }
        return true
    }

    private func onFoeDown(_ u: Unit, by: Unit?) {
        if rules.contains("x_blood") { for a in allies where a.alive { restore(a, a.maxHp * 0.03, from: nil) } }   // 붉은 계약
        if u.burn > 0 { burnKills += 1 }
        if u.markUntil > clock { markedKills += 1 }
        if let k = by, k.side == .ally {
            k.kills += 1
            if rules.contains("cc_relay"), let near = allies.filter({ $0.alive }).min(by: { dist($0.node.position, k.node.position) < dist($1.node.position, k.node.position) }) { near.relayReady = true; pop("이어달리기", at: near, .yellow) }
            if k.spec.id == "swordsman" { bodyFx("fx_swordsman_edge", CGSize(width: 56, height: 48), on: k); k.nextBonus = rules.contains("gc_swordsman") ? 1.45 : 1.3; pop(rules.contains("gc_swordsman") ? "다음 +45%" : "다음 +30%", at: k, .yellow); InnSound.skillSound("swordsman") }
            if k.spec.id == "courier" { k.cd = max(0, k.cd - 0.4); InnSound.skillSound("courier"); bodyFx("fx_courier_seal", CGSize(width: 48, height: 32), on: k) }
        }
        if Int.random(in: 0..<100) < 30, let r = allies.first(where: { $0.alive && $0.spec.id == "rabbit" }), !r.dodgeReady {
            r.dodgeReady = true; synFx("beacon", at: r); pop("깡충", at: r, .white)
        }
        if rules.contains("k_fire"), u.burn > 0, let f = foes.filter({ $0.alive && $0 !== u }).min(by: { dist($0.node.position, u.node.position) < dist($1.node.position, u.node.position) }) {
            f.burn = max(f.burn, 3); f.burnTick = 1; pop("불씨", at: f, .orange)   // 불씨 항아리
        }
        if act.contains("용의 숨결"), u.burn > 0 {
            pop("불씨", at: u, .orange)
            for f in foes where f.alive && f !== u && dist(f.node.position, u.node.position) <= 110 {
                hurt(f, 8, from: nil, chain: 9, color: .orange); f.burn = 3; f.burnTick = 1
            }
        }
        if act.contains("쌍검 사냥"), by?.side == .ally || by == nil,
           let hunter = allies.first(where: { $0.alive && $0.spec.base == "hunter" }),
           let f = foes.filter({ $0.alive }).min(by: { dist($0.node.position, hunter.node.position) < dist($1.node.position, hunter.node.position) }) {
            pop("추가 화살", at: hunter, .yellow); synFx("blades", at: hunter)
            hurt(f, hunter.spec.atk * damageBonus * 0.6, from: nil, chain: 9, color: .yellow)
        }
    }

    private func onAllyDown(_ u: Unit) {
        fallen += 1
        if rules.contains("k_quilt") { for m in partners(of: u) where m.alive { m.shield += m.maxHp * 0.15; pop("누비 방벽", at: m, .cyan) } }
        guard act.contains("배웅") else { return }
        legacy *= 1.08
        for a in allies where a.alive { a.hp = min(a.maxHp, a.hp + a.maxHp * 0.1) }
        if let f = allies.first(where: { $0.alive }) { synFx("farewell", at: f); pop("배웅 +8%", at: f, .systemTeal) }
    }

    private func die(_ u: Unit, by: Unit? = nil) {
        if u.spec.id == "dawn_guardian" { for a in allies where a.sealedBy === u { a.busy = 0; a.sealedBy = nil } }   // 보스가 쓰러지면 봉인 해제
        u.alive = false; u.pending = nil; if u.spec.id == "innkeeper" { bondHalted = true }
        u.embers?.removeFromParent(); u.embers = nil
        if u.side == .foe { onFoeDown(u, by: by) } else { onAllyDown(u) }
        u.bar.size.width = 0
        setPose(u, "down")
        u.node.zPosition = 0
        if u.side == .foe { InnSound.play("poof", volume: 0.4) }
        if u.spec.isBoss { shake(8) }
        u.node.run(.sequence([.wait(forDuration: 1.1), .fadeOut(withDuration: 0.5), .removeFromParent()]))
    }

    // MARK: visuals
    private func frames(_ u: Unit, _ pose: String) -> [SKTexture] { frames(spec: u.spec, pose) }

    /// Loads every pose of every unit of this fight before it starts, so no PNG is decoded in the middle of combat (wave spawn, first boss move).
    private func prewarm(_ ids: [String]) {
        var all: [SKTexture] = []
        for id in Set(ids) {
            guard let spec = Self.specs[id] else { continue }
            for pose in spec.counts.keys { all += frames(spec: spec, pose) }
        }
        SKTexture.preload(all) { }
    }

    private func frames(spec: Spec, _ pose: String) -> [SKTexture] {
        let artId = spec.art.isEmpty ? spec.base : spec.art
        let key = artId + pose
        if let t = textures[key] { return t }
        let n = spec.counts[pose] ?? 1
        let list = (0..<n).compactMap { InnArt.texture("b_\(artId)_\(pose)_\($0)") }
        if MonsterArt.table[artId] != nil { list.forEach { $0.filteringMode = .linear } }   // painted art, not pixel art
        textures[key] = list
        return list
    }

    /// Boss-only move clips (summon, breath, charge, phase2 ...). Plays once over the idle pose; silently skipped if the sheet has none.
    private static let basicPoses: Set<String> = ["idle", "walk", "attack", "attack_key", "attack_lantern", "hit", "down"]
    /// Lumière attacks with the key in the front row and the lantern in the back row (docs/23); everyone else uses `attack`.
    private static func attackPose(_ u: Unit) -> String {
        guard u.side == .ally, u.spec.id == "innkeeper" else { return "attack" }
        return u.row == 0 ? "attack_key" : "attack_lantern"
    }
    private func playMove(_ u: Unit, _ pose: String) {
        guard u.alive, u.pose != "down", !frames(u, pose).isEmpty else { return }
        u.pose = pose; u.poseTime = 0
        animate(u)
    }

    private func setPose(_ u: Unit, _ pose: String) {
        guard u.pose != pose else { return }
        u.pose = pose; u.poseTime = 0
        animate(u)
    }

    private func animate(_ u: Unit) {
        let list = frames(u, u.pose)
        guard !list.isEmpty else {
            // no art yet: plain block so the fight is still readable
            if u.sprite.texture == nil { u.sprite.color = u.side == .ally ? .systemTeal : .systemPink; u.sprite.colorBlendFactor = 1 }
            return
        }
        if !Self.basicPoses.contains(u.pose) {
            let i = min(Int(u.poseTime * 8), list.count - 1)
            u.sprite.texture = list[i]
            if u.poseTime > Double(list.count) / 8 + 0.3 { u.pose = "idle" }
            return
        }
        let isAttack = u.pose.hasPrefix("attack")
        let fps: Double = isAttack ? 12 : (u.pose == "down" ? 7 : (u.pose == "hit" ? 10 : 5))
        var i = Int(u.poseTime * fps)
        i = (u.pose == "down" || isAttack || u.pose == "hit") ? min(i, list.count - 1) : i % list.count
        u.sprite.texture = list[i]
        if isAttack, u.special, i == 2, let alt = InnArt.texture(u.spec.id == "tailor" ? "b_tailor_ward_2" : "b_dragon_breath_2") { u.sprite.texture = alt }
        if isAttack && u.poseTime > 0.34 { u.pose = "idle"; u.special = false }
        if u.pose == "hit" && u.poseTime > 0.2 { u.pose = "idle" }
    }

    private func pop(_ text: String, at u: Unit, _ color: UIColor) {
        let l = SKLabelNode(text: text)
        l.fontName = "AvenirNext-Bold"; l.fontSize = 13; l.fontColor = color
        l.position = CGPoint(x: u.x + CGFloat.random(in: -8...8), y: u.node.position.y + u.spec.top + 18)
        l.zPosition = 900; world.addChild(l)
        l.run(.sequence([.group([.moveBy(x: 0, y: 26, duration: 0.7), .fadeOut(withDuration: 0.7)]), .removeFromParent()]))
    }

    private func banner(_ text: String) {
        let l = SKLabelNode(text: text)
        l.fontName = "AvenirNext-Heavy"; l.fontSize = 26; l.fontColor = UIColor(red: 0.95, green: 0.8, blue: 0.6, alpha: 1)
        l.position = CGPoint(x: size.width / 2, y: size.height * 0.68); l.zPosition = 1000; l.alpha = 0
        world.addChild(l)
        l.run(.sequence([.fadeIn(withDuration: 0.25), .wait(forDuration: 1.1), .fadeOut(withDuration: 0.4), .removeFromParent()]))
    }

    private func shake(_ power: CGFloat) {
        world.removeAction(forKey: "shake")
        let moves = (0..<6).map { _ in SKAction.moveBy(x: CGFloat.random(in: -power...power), y: CGFloat.random(in: -power...power), duration: 0.03) }
        world.run(.sequence(moves + [.move(to: .zero, duration: 0.03)]), withKey: "shake")
    }

    // MARK: controls
    func toggleSpeed() { speedMultiplier = speedMultiplier == 1 ? 2 : 1; if !halted { speed = speedMultiplier } }
    func togglePause() { halted.toggle(); speed = halted ? 0 : speedMultiplier }
}
