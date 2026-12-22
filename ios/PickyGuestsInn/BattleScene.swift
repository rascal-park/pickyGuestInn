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
        "hunter": Spec(id: "hunter", name: "사냥꾼", hp: 80, atk: 14.5, cooldown: 1.0, range: 280, speed: 70, height: 100,
                       frame: CGSize(width: 305, height: 292), anchorY: 0.983, counts: ["idle": 2, "walk": 4, "attack": 4, "hit": 2, "down": 4], ranged: true),
        "tailor": Spec(id: "tailor", name: "재단사", hp: 84, atk: 6, cooldown: 1.3, range: 60, speed: 80, height: 92,
                       frame: CGSize(width: 354, height: 284), anchorY: 0.986, counts: ["idle": 2, "walk": 4, "attack": 4, "hit": 2, "down": 4], ranged: false),
        "witch": Spec(id: "witch", name: "마녀", hp: 70, atk: 20, cooldown: 1.6, range: 230, speed: 60, height: 104,
                      frame: CGSize(width: 322, height: 301), anchorY: 0.987, counts: ["idle": 2, "walk": 4, "attack": 4, "hit": 2, "down": 4], ranged: true),
        "slime": Spec(id: "slime", name: "슬라임", hp: 40, atk: 6, cooldown: 1.3, range: 34, speed: 38, height: 62,
                      frame: CGSize(width: 276, height: 259), anchorY: 0.985, counts: ["idle": 2, "walk": 3, "attack": 4, "hit": 2, "down": 3], ranged: false),
        "slime_warrior": Spec(id: "slime_warrior", name: "슬라임전사", hp: 75, atk: 10, cooldown: 1.5, range: 38, speed: 34, height: 72,
                              frame: CGSize(width: 291, height: 259), anchorY: 0.985, counts: ["idle": 2, "walk": 3, "attack": 4, "hit": 2, "down": 3], ranged: false),
        "slime_mage": Spec(id: "slime_mage", name: "슬라임법사", hp: 45, atk: 9, cooldown: 1.9, range: 210, speed: 30, height: 66,
                           frame: CGSize(width: 280, height: 259), anchorY: 0.985, counts: ["idle": 2, "walk": 3, "attack": 4, "hit": 2, "down": 3], ranged: true),
        "slime_king": Spec(id: "slime_king", name: "슬라임킹", hp: 400, atk: 14, cooldown: 1.8, range: 80, speed: 22, height: 250,
                           frame: CGSize(width: 423, height: 568), anchorY: 0.993, counts: ["idle": 2, "walk": 3, "attack": 4, "hit": 2, "down": 3, "split": 4], ranged: false),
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
        // guests (docs/10_FUTURE_GUESTS.md). Numbers are absolute (docs/31, tools/balance/design.json); `of` gives range and speed only; art = the guest's own sheet (assets/characters/<id>/frames.json).
        // frame = cut size, idleKey = idle character height in px. Screen height = 96 * h so a frame of any sheet scale matches the others.
        let g = { (id: String, name: String, of: String, hp: CGFloat, atk: CGFloat, cd: CGFloat, h: CGFloat, w: CGFloat, fh: CGFloat, idleKey: CGFloat, anchor: CGFloat) in
            let s = coreSpecs[of]!
            add(Spec(id: id, name: name, hp: hp, atk: atk, cooldown: Double(cd),
                     range: s.range, speed: s.speed, height: 96 * h * fh / idleKey, frame: CGSize(width: w, height: fh), anchorY: anchor,
                     counts: ["idle": 2, "walk": 4, "attack": 4, "hit": 2, "down": 4], ranged: s.ranged, base: id, tint: nil, art: id)) }
        g("clockmaker", "시계공", "witch", 76, 17, 1.4, 1, 425, 417, 396, 0.99)
        g("bard", "음유시인", "hunter", 78, 14.5, 1, 1, 455, 453, 438, 0.991)
        g("cook", "요리사", "tailor", 112, 9, 1.4, 1, 471, 420, 412, 0.99)
        g("swordsman", "검사", "tailor", 110, 11.5, 1.1, 1, 504, 461, 449, 0.991)
        g("librarian", "사서", "witch", 72, 21, 1.6, 1, 455, 428, 420, 0.991)
        g("potter", "도공", "tailor", 116, 5, 1.4, 1, 430, 416, 408, 0.99)
        g("courier", "배달부", "hunter", 70, 9.5, 0.7, 0.95, 439, 416, 408, 0.99)
        g("ferryman", "뱃사공", "hunter", 88, 11.5, 1.1, 1, 463, 478, 470, 0.992)
        g("giant", "거인", "tailor", 140, 5, 1.9, 1.2, 504, 492, 480, 0.992)
        g("bathkeeper", "목욕탕지기", "tailor", 108, 8, 1.4, 1, 460, 425, 410, 0.991)
        g("guide", "안내인", "hunter", 88, 12, 1.1, 1, 504, 431, 420, 0.991)
        g("rabbit", "토끼", "hunter", 58, 9, 0.9, 0.85, 388, 409, 401, 0.99)
        g("dragon", "용", "witch", 80, 20, 1.8, 1.05, 471, 465, 449, 0.991)
        // Monster sheets (assets/monsters, MonsterArt.table): own art replaces the tinted slime placeholders; behaviour stays `base`.
        for (id, e) in MonsterArt.table {
            guard let s = d[id] else { continue }
            var m = Spec(id: s.id, name: s.name, hp: s.hp, atk: s.atk, cooldown: s.cooldown, range: s.range, speed: s.speed,
                         height: e.frame, frame: CGSize(width: 512, height: 512), anchorY: e.feet, counts: e.counts,
                         ranged: s.ranged, base: s.base, tint: nil, art: id)
            m.body = e.body
            d[id] = m
        }
        d["slime_king"]!.body = 112      // his cut is mostly empty above the crown: bars and numbers sit on the crown
        return d
    }()

    final class Unit {
        let spec: Spec, side: Side, node = SKNode(), sprite = SKSpriteNode()
        var hp: CGFloat, maxHp: CGFloat, shield: CGFloat = 0, burn: TimeInterval = 0, burnTick: TimeInterval = 0
        var cd: TimeInterval, home: CGPoint, row = 0, attacks = 0, busy: TimeInterval = 0, alive = true
        var pending: (target: Unit, at: TimeInterval)?
        var wordAt: TimeInterval = -1, wordStep = 0          // last word shown over this unit (pop)
        var dodges = 0                       // attacks avoided for sure (토끼 스킬)
        // docs/31 mana skills
        var mana: CGFloat = 0, manaMax: CGFloat = 0, hitManaAt: TimeInterval = -9
        var tauntUntil: TimeInterval = 0, focusUntil: TimeInterval = 0, buffUntil: TimeInterval = 0
        var regenLeft = 0, regenAt: TimeInterval = 0, regenRate: CGFloat = 0     // 목욕탕지기: one tick per 0.5 s
        var theme: InnTheme?, themes: [InnTheme] = []     // group of the skill / every group this unit belongs to (Lumière has two)
        var rang = false                                   // e_bell: the first skill of the night has been repeated
        var scarfed = false                                // c_scarf: the first hit of the night has been softened
        var elite: String?, eliteT: TimeInterval = 0       // red-door elite (docs/16 #1): ability id + its timer
        var restColor: UIColor { spec.tint ?? (elite != nil ? .red : .white) }
        var restBlend: CGFloat { spec.tint != nil ? 0.4 : (elite != nil ? 0.3 : 0) }
        var bossT: TimeInterval = 8, howlUntil: TimeInterval = 0   // time until the next boss move lands / howl (+30% attack speed)
        var tell: Tell?, queue: [BossMove] = [], turn = 0          // boss and elite moves (docs/38): the warning on the floor, moves that follow it, turns of this phase
        var lock: SKNode?                                          // 봉인: padlock and seconds over the head
        var phase3 = false, sealedBy: Unit?, lastSealed: Unit?   // 새벽 문 수호자 3페이즈(docs/16 §3)
        var phase2 = false, immuneUntil: TimeInterval = 0   // boss engine (docs/16): 50% HP → phase 2 with 1.5s invulnerability
        var hasteUntil: TimeInterval = 0     // 배달부: attack interval -30% until this time
        var markUntil: TimeInterval = 0      // 사서: marked foes take +25%
        var focusTarget: Unit?, focusN = 0                 // cc_focus
        var cried = false                                  // fight.low has been said
        var gritUsed = false                               // cc_grit: once per night
        var lunarUntil: TimeInterval = 0, tableUsed = false   // sc_lunar / sc_table
        var guardUntil: TimeInterval = 0, softUntil: TimeInterval = 0, revengeAt: TimeInterval = 0   // 목욕탕지기 / cc_aftercare / cc_revenge
        var relayReady = false                             // cc_relay
        var hoped = false                    // 작은 소망 reached: skill +30%
        var wishReady = false                // hoped since an earlier night: the 소원 scene counts tonight
        var grown = false                    // 소원 came true: skill +60%, the bond (인연) is open
        var wasLow = false, booked = false   // 소원 scenes: fell below half HP / already marked by 사서
        var shieldBrokeUntil: TimeInterval = 0   // HUD 상태 자리에 `방벽 파괴`를 잠깐 보이는 시각
        var nextBonus: CGFloat = 1           // next basic attack only (랜턴 스킬, cc_revenge)
        var pose = "", poseTime: TimeInterval = 0
        var special = false              // this attack plays the skill cut (tailor ward / dragon breath, frame 2)
        var embers: SKSpriteNode?        // dragon burn marker kept until the burn ends
        var shadow: SKShapeNode?
        /// Everything drawn for this unit. It leaves the node (= its place in the line) during a melee attack.
        let body = SKNode()
        var overhead: SKNode?, bar: SKSpriteNode?      // HP bar, ordinary foes only: allies and bosses are read in the HUD
        var stitch: SKSpriteNode?            // 재단사's ward at the feet, for as long as that ward holds
        var stunUntil: TimeInterval = 0      // HUD state 기절
        var base = CGPoint.zero              // place in the line before it is fitted to the screen (see `stand`)
        var spot = CGPoint.zero              // formation point used by the rules (nearest foe, blast radius); the drawn place may differ
        var x: CGFloat { node.position.x + body.position.x * node.xScale }      // where the feet are drawn now
        var y: CGFloat { node.position.y + body.position.y * node.yScale }
        var arriveAt: TimeInterval = 0, enterAt: TimeInterval = 0               // foes: end of the walk-in / may be attacked from
        // melee dash (see `dash`): offsets from the place in the line
        var dashFrom = CGPoint.zero, dashTo: CGPoint?, dashAt: TimeInterval = 0, backAt: TimeInterval = 0
        weak var prey: Unit?                 // whom the dash is for
        var waited: TimeInterval = 0         // held in place because a blow is coming in; given back on the next cooldown
        var wound = false                    // the sound before the skill has begun
        var swingAt: TimeInterval?, chargeUntil: TimeInterval = 0
        /// Half of the body toward the enemy, in points.
        var front: CGFloat { (BodyWidth.front[spec.art.isEmpty ? spec.base : spec.art] ?? 0.25) * sprite.size.width * node.xScale }
        init(_ spec: Spec, _ side: Side, x: CGFloat, y: CGFloat) {
            self.spec = spec; self.side = side; hp = spec.hp; maxHp = spec.hp; home = CGPoint(x: x, y: y); spot = home
            cd = TimeInterval.random(in: 0.2...0.8)
            node.position = CGPoint(x: x, y: y)
            sprite.anchorPoint = CGPoint(x: 0.5, y: 1 - spec.anchorY)
            let s = spec.height / spec.frame.height
            sprite.size = CGSize(width: spec.frame.width * s, height: spec.frame.height * s)
            sprite.xScale = side == .foe ? -1 : 1
            if let t = spec.tint { sprite.color = t; sprite.colorBlendFactor = 0.4 }
            let shadow = SKShapeNode(ellipseOf: CGSize(width: spec.top * 0.62, height: spec.top * 0.16))
            shadow.fillColor = UIColor(white: 0, alpha: 0.55); shadow.strokeColor = .clear; shadow.zPosition = -1
            node.addChild(body); body.addChild(shadow)
            self.shadow = shadow
            body.addChild(sprite)
            if side == .foe, !spec.isBoss, let back = InnArt.texture("hud_boss_track"), let fill = InnArt.texture("hud_boss_fill") {
                let holder = SKNode(), track = SKSpriteNode(texture: back), bar = SKSpriteNode(texture: fill)
                track.centerRect = CGRect(x: 2.0 / 9, y: 0.25, width: 5.0 / 9, height: 0.5)
                track.xScale = Self.barWidth / 9; track.yScale = 1.5                       // 48 x 6 pt
                bar.anchorPoint = CGPoint(x: 0, y: 0.5); bar.position.x = 2 - Self.barWidth / 2; bar.zPosition = 0.1
                holder.position.y = spec.top + 10
                holder.addChild(track); holder.addChild(bar); body.addChild(holder)
                overhead = holder; self.bar = bar
            }
        }
        static let barWidth: CGFloat = 48
        func refreshBars() { bar?.size = CGSize(width: (Self.barWidth - 4) * min(1, max(0, hp / maxHp)), height: 4) }
    }

    /// A boss or elite move that has been announced. Targets and places are fixed here, and the landing uses the same lists: marked = hit.
    final class Tell {
        let move: BossMove, targets: [Unit], places: [CGPoint]      // places: formation points before `stand`
        var left: TimeInterval, ran = false
        var marks: [SKNode] = [], links: [SKShapeNode] = [], cuts: [SKTexture] = []
        init(_ move: BossMove, targets: [Unit] = [], places: [CGPoint] = []) { self.move = move; self.targets = targets; self.places = places; left = move.lead }
        var progress: CGFloat { CGFloat(min(1, max(0, 1 - left / move.lead))) }
    }

    // MARK: published state for SwiftUI
    @Published var phase = Phase.ready
    @Published var waveText = ""
    @Published var synergyText: [String] = []
    @Published var litSynergies: Set<String> = []      // names that just fired (HUD highlights them ~0.8s)
    @Published var chainText = ""
    @Published var speedMultiplier: CGFloat = 1
    /// docs/battle-preview/HANDOFF.md 하단 4칸 파티 HUD. Same numbers as the sprite bars; refreshed from update().
    struct PartySlot: Equatable, Identifiable {
        let id: Int
        var artId: String, name: String, row: Int, hp: Int, maxHp: Int, shield: Int, alive: Bool, broke: Bool = false
        var states: [String] = []      // HUD icon ids, most urgent first
        var mana = 0, manaMax = 0, grown = false, wish = "", wishFill = 0.0      // docs/31: mana bar, open bond, "소망 막은 피해 120/250", share of the 소망
        var sealLeft = 0, holding = false, blink = false            // 봉인 seconds / 거인 keeps 쿵! for the boss's next warning
    }
    /// HP and its maximum are rounded the same way, so a full bar never reads 122/121.
    private func shown(_ v: CGFloat) -> Int { v > 0 ? max(1, Int((v - 0.01).rounded(.up))) : 0 }
    @Published var partyHUD: [PartySlot] = []
    @Published var keeperText = ""                     // 루미에 열쇠/랜턴 배율 한 줄 (상시)
    private func refreshHUD() {
        var slots: [PartySlot] = []
        for (i, u) in allies.enumerated() {
            var s = PartySlot(id: i, artId: u.spec.art.isEmpty ? u.spec.base : u.spec.art, name: u.spec.name, row: u.row, hp: shown(u.hp), maxHp: shown(u.maxHp),
                              shield: Int(u.shield.rounded(.up)), alive: u.alive, broke: u.alive && clock < u.shieldBrokeUntil)
            s.mana = Int(u.mana); s.manaMax = Int(u.manaMax); s.grown = u.grown
            s.wish = wishNote(u)
            if !u.hoped, let goal = hopeGoals[u.spec.id], goal > 0 { s.wishFill = Double(min(1, (hopeProgress[u.spec.id] ?? 0) / goal)) }
            if u.alive, u.sealedBy != nil { s.sealLeft = Int(u.busy.rounded(.up)) }
            if holdsBack(u) { s.holding = true; s.blink = !reduceMotion && Int(clock * 3) % 2 == 0 }
            if u.alive { s.states = [("stun", clock < u.stunUntil), ("seal", u.sealedBy != nil), ("taunt", clock < u.tauntUntil), ("evade", u.dodges > 0)].filter { $0.1 }.map { $0.0 } }
            slots.append(s)
        }
        if slots != partyHUD { partyHUD = slots }
        let k = allies.first { $0.spec.id == "innkeeper" }
        let t = k.map { $0.row == 0 ? "루미에 열쇠 · 앞열 · 방벽·온기" : "루미에 랜턴 · 뒷열 · 불씨·발걸음" } ?? ""
        if t != keeperText { keeperText = t }
        // 보스 HUD (docs/battle-preview/HANDOFF.md): 살아 있는 보스 1체의 이름·체력·방벽.
        let b = foes.first { $0.alive && $0.spec.isBoss }.map { u -> BossSlot in
            let dawn = u.spec.id == "dawn_guardian"
            let effect = u.phase3 ? "새벽 재촉 · 적 공격 빨라짐" : (clock < u.howlUntil ? "하울링 · 무리가 빨라졌다" : (u.phase2 ? BossMove.phaseNote(u.spec.id) : (dawn ? "문 수호 졸개를 부른다" : "")))
            return BossSlot(name: u.spec.name, hp: shown(u.hp), maxHp: shown(u.maxHp), shield: Int(u.shield.rounded(.up)),
                            phase: u.phase3 ? 3 : (u.phase2 ? 2 : 1), marks: dawn ? [0.33, 0.66] : [0.5], effect: effect,
                            move: u.tell?.move.name ?? "", fill: (Double(u.tell?.progress ?? 0) * 25).rounded() / 25)
        }
        if b != bossHUD { bossHUD = b }
    }
    struct BossSlot: Equatable {
        var name: String, hp: Int, maxHp: Int, shield: Int, phase: Int, marks: [Double], effect: String     // marks = HP shares where a phase starts
        var move = "", fill = 0.0           // announced move and how far its warning has filled
        var phases: Int { marks.count + 1 }
    }
    @Published var bossHUD: BossSlot?
    /// Dialogue of 새벽 문 수호자, one line at a time under the field. The fight goes on.
    struct Line: Equatable { var who: String, text: String }
    @Published var line: Line?
    private var said: Set<String> = []
    private var dawnLit = false
    /// Seconds between the end of the fight and the next screen: the last words need longer.
    var partingTime: TimeInterval { phase == .won && said.contains("fall") ? 7 : 1.6 }
    private func say(_ key: String) {
        guard let lines = BossMove.dawnLines[key], said.insert(key).inserted else { return }
        // reading time is real time: actions run faster at 2x
        let steps = lines.flatMap { l -> [SKAction] in
            [.run { [weak self] in self?.line = Line(who: l.who, text: l.text) }, .wait(forDuration: max(2.5, Double(l.text.count) * 0.085) * Double(speedMultiplier))]
        }
        let end = SKAction.run { [weak self] in self?.line = nil }
        run(.sequence(steps + [end]), withKey: "say")
    }
    @Published var halted = false
    /// Called once when the fight is decided: (won, remaining hp fraction per ally id, 소망 reached tonight, 소원 fulfilled tonight, 소망 progress per guest).
    var onFinish: ((Bool, [String: CGFloat], Set<String>, Set<String>, [String: CGFloat]) -> Void)?
    private var encounter = Encounter(title: "", waves: [])
    private var haste: CGFloat = 1
    private var rules: Set<String> = []          // docs/18 rule cards owned this run
    private(set) var curfewWon = false           // x_curfew: won within 60s (+25G, read by BattleScreen)
    var metFoes: [String] { encounter.waves.flatMap { $0 } }      // for the diary after a win
    private(set) var tipGold = 0                // cu_tip: 3G per skill kill, at most 15 a night (read by BattleScreen)
    private var gifts: [InnTheme: CGFloat] = [:]                                      // 배웅: how many times each gift counts
    private var waveFirst = false, bellT: TimeInterval = 25                           // first attack of a wave / 놋쇠 종
    private(set) var lastKiller: String?       // who took down the last foe (InnTalk)
    private var words = 0, spokeAt: TimeInterval = -9      // bubbles in this fight
    private var kills = 0, firstKiller: Unit?, herbUsed = false                       // r_fang / k_first / k_herb
    private var sharing = false, lamping = false                                      // recursion guards for k_thread / k_lamp
    // docs/31: active synergy groups of this party. Fixed for the whole fight.
    private var themes: [InnTheme: Int] = [:]
    private func has(_ t: InnTheme, _ n: Int) -> Bool { (themes[t] ?? 0) >= n }
    /// Mates of a guest: the others of the same synergy group.
    private func partners(of u: Unit) -> [Unit] {
        allies.filter { $0 !== u && $0.themes.contains(where: u.themes.contains) }
    }
    private func inSynergy(_ u: Unit) -> Bool { u.themes.contains { has($0, 2) } }
    /// The guest's own skill card is owned.
    private func ru(_ id: String, _ u: Unit) -> Bool { u.spec.id == id && rules.contains("gc_" + id) }
    private func ally(_ id: String) -> Unit? { allies.first { $0.alive && $0.spec.id == id } }
    /// Melee attackers step up to the target. Lumière does it only with the key (front row).
    private func isMelee(_ u: Unit) -> Bool {
        if u.side == .ally, u.spec.id == "innkeeper" { return u.row == 0 }
        return !u.spec.ranged
    }

    private var allies: [Unit] = [], foes: [Unit] = []
    private var wave = 0, waveGap: TimeInterval = 0, clock: TimeInterval = 0, lastUpdate: TimeInterval = 0
    private var links: [(name: String, node: SKSpriteNode)] = []
    private var textures: [String: [SKTexture]] = [:]
    private let groundY: CGFloat = 92
    private let world = SKNode()
    private var damageBonus: CGFloat = 1
    // docs/31 §11: 소망 progress of the whole journey, handed back to JourneyState when the night ends
    private var hopeProgress: [String: CGFloat] = [:], hopeGoals: [String: CGFloat] = [:]
    private var hopesMet: Set<String> = []
    private var tonight = SceneCount()            // (`scene` is taken by SKNode)
    /// What happened in this fight, for the 소원 scenes. Same definitions as tools/balance/journey.js (WISH).
    private struct SceneCount {
        var bossShots = 0, marks = 0, giantHits = 0, dodged = 0, potBroke = false
        var lowest: CGFloat = 1                       // lowest HP share any ally fell to
        var burnThree: TimeInterval = 0               // seconds in a row with three burning foes
        var lastCast: [String: TimeInterval] = [:], singers: Set<String> = []
    }
    private var songPower: CGFloat = 1.25             // attack bonus of the running 후렴
    private var fallen = 0, songFast = false, caught = false     // caught: 요리사 인연 used in this fight
    private var chainN = 0
    var wishesMet: Set<String> = []

    override init(size: CGSize) {
        super.init(size: size)
        scaleMode = .resizeFill; backgroundColor = .black
        addChild(world)
        drawGround()
    }
    required init?(coder: NSCoder) { fatalError() }

    /// Formation points of the rules (nearest foe, blast radius). Foes mirror the allies.
    private func slot(_ i: Int, _ side: Side) -> CGPoint {
        let pts: [CGPoint] = [CGPoint(x: 238, y: 175), CGPoint(x: 218, y: 100), CGPoint(x: 135, y: 205), CGPoint(x: 118, y: 128)]
        let p = pts[i % 4]
        return side == .ally ? p : CGPoint(x: size.width - p.x, y: p.y)
    }

    /// Where they are drawn. Seven Knights style: two columns, staggered diagonally, wide enough that nobody hides a neighbour's face or bars.
    /// Front column nearer the centre. Lower on screen = closer to the camera = drawn larger and in front.
    private func stand(_ p: CGPoint, _ side: Side) -> CGPoint {
        let x = p.x * min(1, size.width / 844)
        return CGPoint(x: side == .ally ? x : size.width - x, y: 138 + (p.y - 104) * 0.8)      // feet and warning rings clear of the synergy chips
    }
    private static let standPoints: [CGPoint] = [CGPoint(x: 290, y: 180), CGPoint(x: 246, y: 104), CGPoint(x: 176, y: 208), CGPoint(x: 112, y: 132)]
    private static let bossPoint = CGPoint(x: 170, y: 105)
    private static let guardPoints: [CGPoint] = [CGPoint(x: 290, y: 200), CGPoint(x: 366, y: 190), CGPoint(x: 340, y: 112), CGPoint(x: 78, y: 200)]   // around a boss

    /// Free place for a foe that joins in the middle of a fight.
    private func freeStand(besides kept: [CGPoint] = []) -> CGPoint {
        let taken = foes.filter { $0.alive }.map { $0.home } + kept.map { stand($0, .foe) }
        let boss = foes.contains { $0.alive && $0.spec.isBoss }
        let free = { (p: CGPoint) -> CGFloat in taken.map { hypot($0.x - p.x, $0.y - p.y) }.min() ?? 999 }
        let all = boss ? Self.guardPoints : Self.standPoints
        return all.first { free(stand($0, .foe)) > 40 } ?? all.max { free(stand($0, .foe)) < free(stand($1, .foe)) }!
    }

    private func place(_ u: Unit) {
        u.node.setScale(1 - (u.home.y - 100) * 0.0009)
        sortDepth(u)
    }
    /// Lower feet = in front. Must stay above the floor art (z < 0) and below effects (z >= 400).
    private func sortDepth(_ u: Unit) { u.node.zPosition = 300 - (u.y + (u.shadow?.position.y ?? 0) * u.node.yScale) }

    private func dist(_ a: CGPoint, _ b: CGPoint) -> CGFloat { hypot(a.x - b.x, (a.y - b.y) * 1.6) }

    /// Front row is hit first; inside the row the nearest on screen.
    private func pickTarget(for u: Unit) -> Unit? {
        let list = (u.side == .ally ? foes : allies).filter { $0.alive && clock >= $0.enterAt }
        if u.side == .foe, let t = list.first(where: { $0.tauntUntil > clock }) { return t }
        if u.side == .ally, let t = list.first(where: { $0.focusUntil > clock }) { return t }
        let front = list.filter { $0.row == 0 }
        return (front.isEmpty ? list : front).min { dist($0.spot, u.spot) < dist($1.spot, u.spot) }
    }

    override func didChangeSize(_ oldSize: CGSize) {
        guard world.parent != nil, oldSize != size else { return }
        world.children.filter { $0.zPosition < -5 }.forEach { $0.removeFromParent() }
        drawGround()
        // The view gets its real size after the fight has started: foes stand from the right edge, so they move with it.
        for u in allies + foes {
            u.home.x = stand(u.base, u.side).x
            if u.side == .foe { u.spot.x += size.width - laidWidth }
            if clock < u.arriveAt { walkIn(u) } else { u.node.position.x = u.home.x }
        }
        laidWidth = size.width
        for l in links { l.node.removeFromParent() }
        links = []; linkAll()
    }

    private var laidWidth: CGFloat = 0         // scene width the foes were placed for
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
        if dawnLit {                                      // 새벽 문 수호자, last phase: light from the open door
            let light = SKSpriteNode(color: UIColor(red: 1, green: 0.82, blue: 0.5, alpha: 1), size: size)
            light.alpha = 0.16; light.anchorPoint = CGPoint(x: 1, y: 0); light.position = CGPoint(x: size.width, y: 0); light.zPosition = 2; light.name = "dawn"
            bg.addChild(light)
        }
    }

    private func setArea(_ id: String, boss: Bool) {
        areaId = id; bossNight = boss
        world.children.filter { $0.zPosition < -5 }.forEach { $0.removeFromParent() }
        drawGround()
    }

    // MARK: start
    func start(party: [PartyMember], buffs: Buffs, encounter: Encounter, rules: Set<String> = [], gifts: [InnTheme: CGFloat] = [:]) {
        showing = [:]; waiting = [:]
        lastKiller = nil; words = 0; spokeAt = -9; removeAction(forKey: "talk")
        self.rules = rules; self.gifts = gifts; curfewWon = false; tipGold = 0; bellT = 25; kills = 0; firstKiller = nil; herbUsed = false; waveFirst = false; sharing = false; lamping = false
        world.children.filter { $0.zPosition > -5 }.forEach { $0.removeFromParent() }
        links = []; bolts = []; litSynergies = []; allies = []; foes = []; wave = 0; waveGap = 0; clock = 0; lastUpdate = 0; chainText = ""
        self.encounter = encounter; laidWidth = size.width
        InnSound.area = encounter.area; dawnLit = false; said = []; line = nil; removeAction(forKey: "say")
        setArea(encounter.area, boss: encounter.boss)
        prewarm(party.map { $0.id } + encounter.waves.flatMap { $0 })
        FightSound.prepare(guests: party.enumerated().map { i, m in m.id == "innkeeper" ? (i < 2 ? "innkeeper_key" : "innkeeper_lantern") : m.id }, foes: encounter.waves.flatMap { $0 })
        damageBonus = buffs.attack; haste = buffs.haste
        fallen = 0; songFast = false; caught = false; chainN = 0; wishesMet = []; hopesMet = []; hopeProgress = [:]; hopeGoals = [:]; tonight = SceneCount(); songPower = 1.25
        let ids = party.map { $0.id }
        themes = SkillBook.themeCounts(ids, cards: Array(rules))
        for (i, m) in party.enumerated() {
            let p = stand(Self.standPoints[i % 4], .ally)
            let u = Unit(Self.specs[m.id]!, .ally, x: p.x, y: p.y)
            u.base = Self.standPoints[i % 4]; u.spot = slot(i, .ally)
            u.row = i < 2 ? 0 : 1
            u.grown = m.grown; u.hoped = m.hoped; u.wishReady = m.hoped && !m.grown
            hopeProgress[m.id] = m.wish ?? 0; hopeGoals[m.id] = m.hopeGoal
            u.theme = SkillBook.theme(m.id, front: u.row == 0); u.themes = SkillBook.themes(m.id, front: u.row == 0)
            u.manaMax = manaCost(u)
            u.mana = min(u.manaMax, (has(.step, 2) ? 30 : 0) + InnTheme.step.giftSize * (gifts[.step] ?? 0) + (rules.contains("k_ticket") && m.grown ? 40 : 0))
            u.maxHp = u.spec.hp * buffs.hp
                * (rules.contains("x_lone") ? (party.count == 1 ? 1.35 : 0.9) : 1)      // 외톨이: alone +35%, else -10%
                * (m.id == "innkeeper" ? JourneyState.keeperHp(row: u.row) : 1)      // docs/23: front = key (tank), back = lantern (dealer)
            u.hp = u.maxHp * m.hpFrac
            u.alive = u.hp > 0
            u.cd = u.cd * haste
            place(u)
            allies.append(u); world.addChild(u.node)
            if u.alive { setPose(u, "idle") } else { setPose(u, "down"); u.node.zPosition = 0 }
        }
        synergyText = JourneyState.synergies(for: ids, cards: Array(rules)).map { $0.name + " · " + $0.text }
        defer { refreshHUD() }
        if has(.step, 2), let a = allies.first(where: { $0.alive && $0.themes.contains(.step) }) { synFx("dash", at: a, name: InnTheme.step.name) }
        linkAll()
        if rules.contains("k_pin"), synergyText.count >= 2 { for a in allies where a.alive { a.immuneUntil = 3 }; notice("k_pin", "금빛 핀 · 3초 무적") }   // 금빛 핀
        waveText = encounter.title
        speedMultiplier = 1; halted = false; speed = 1
        phase = .fight
        spawnWave()
    }

    private func linkAll() {
        for t in InnTheme.allCases where has(t, 2) {
            let team = allies.filter { $0.alive && $0.themes.contains(t) }
            for (a, b) in zip(team, team.dropFirst()) { linkFx(a, b, name: t.name) }
        }
    }

    /// Foes walk in from the right edge.
    private func walkIn(_ u: Unit) {
        u.node.position.x = size.width + 90 + (u.home.x - size.width) * 0.25 + 60
        let walk = SKAction.moveTo(x: u.home.x, duration: 0.7); walk.timingMode = .easeOut
        u.node.run(walk, withKey: "walkIn")
    }

    private func spawnWave() {
        guard wave < encounter.waves.count else { return }
        let ids = encounter.waves[wave]
        let boss = ids.first.flatMap { Self.specs[$0]?.isBoss } == true
        InnSound.music(boss ? .boss : .battle)
        let battles = encounter.waves.filter { Self.specs[$0.first ?? ""]?.isBoss != true }.count
        waveText = boss ? encounter.title + " · 보스 " + (Self.specs[ids.first ?? ""]?.name ?? "") : encounter.title + " · \(wave + 1)/\(battles) 파도"
        waveFirst = true; firstKiller = nil
        if rules.contains("cc_hush") { for a in allies where a.alive { a.cd += 1 } }
        for (i, id) in ids.enumerated() {
            let p = stand(boss ? Self.bossPoint : Self.standPoints[i % 4], .foe)
            let u = Unit(Self.specs[id]!, .foe, x: p.x, y: p.y)
            u.base = boss ? Self.bossPoint : Self.standPoints[i % 4]
            u.spot = boss ? CGPoint(x: size.width - 170, y: 105) : slot(i, .foe)
            u.maxHp = u.spec.hp * encounter.foeHp * (boss ? encounter.bossHp : 1)
            u.hp = u.maxHp
            CodexRecord.see(u.spec.id)
            u.row = boss || i < 2 ? 0 : 1
            if boss, i == 0, rules.contains("k_stopped"), BossMove.every(u.spec.id, phase2: false) != nil { u.bossT += 6; notice("k_stopped", "고장 난 시계 · 보스의 첫 기술 늦춤") }
            if i == 0, !boss, let ab = encounter.elite, wave == battles - 1 { makeElite(u, ab) }
            place(u)
            u.busy = 1.0; u.arriveAt = clock + 0.7; u.enterAt = clock + 0.35      // nobody swings at a foe that is still off screen
            walkIn(u)
            foes.append(u); world.addChild(u.node)
            setPose(u, "walk")
        }
        for a in allies where a.alive {
            if has(.wall, 2) { ward(a, a.maxHp * 0.06) }
            if has(.warm, 2) { restore(a, a.maxHp * 0.08, from: nil) }
            if let g = gifts[.wall] { ward(a, a.maxHp * InnTheme.wall.giftSize * g) }               // 배웅 선물
            if let g = gifts[.warm] { restore(a, a.maxHp * InnTheme.warm.giftSize * g, from: nil) }
            if rules.contains("r_wind"), wave > 0 { gain(a, 20) }                                    // 한밤의 바람
            if rules.contains("r_morn"), wave == encounter.waves.count - 1 { restore(a, a.maxHp * 0.2, from: nil) }      // 아침 한 모금
        }
        if rules.contains("k_dew"), let w = weakest(1).first { ward(w, w.maxHp * 0.15) }             // 아침 이슬병
        if has(.wall, 2), let a = allies.first(where: { $0.alive && $0.themes.contains(.wall) }) { synFx("bastion", at: a, name: InnTheme.wall.name) }
        if has(.warm, 2), let a = allies.first(where: { $0.alive && $0.themes.contains(.warm) }) { synFx("warmth", at: a, name: InnTheme.warm.name) }
        if rules.contains("cc_hush") { for f in foes where f.alive { f.cd += 2 } }   // 느린 발소리
        if boss { banner((Self.specs[ids.first ?? ""]?.name ?? "보스") + " 등장!") ; shake(6); FightSound.cue("boss_" + (ids.first ?? ""), volume: 0.95, major: true); InnHaptic.fire(.boss)
            if ids.first == "dawn_guardian" { say("open") } else { talkSoon("fight.boss", chance: 0.5) } }
        else {
            FightSound.cue("wave_in", volume: 0.5)
            if wave == 0 { banner(encounter.intro); talkSoon("fight", chance: 0.35) }
        }
    }

    /// Red-door elite: hp x2.5, attack x1.3 (in `strike`), 25% bigger, red tint, one ability (docs/16 #1).
    private func makeElite(_ u: Unit, _ ability: String) {
        u.elite = ability; u.maxHp *= 2.5; u.hp = u.maxHp
        u.sprite.size = CGSize(width: u.sprite.size.width * 1.25, height: u.sprite.size.height * 1.25)
        u.overhead?.position.y += u.spec.top * 0.25
        u.sprite.color = u.restColor; u.sprite.colorBlendFactor = u.restBlend
        u.eliteT = ability == "charge" ? 10 : 15
        if ability == "barrier" { u.shield = 40 }
        let names = ["barrier": "방벽", "charge": "돌진", "summon": "소환", "rage": "격노"]
        FightSound.cue("elite", volume: 0.8, major: true); InnHaptic.fire(.elite); banner("정예 " + u.spec.name + " · " + (names[ability] ?? ""))
        shake(4)
    }

    /// Adds one foe next to the boss (max 5 alive). Returns false when there is no room.
    @discardableResult
    private func spawnMinion(_ id: String, hpScale: CGFloat = 1, at spot: CGPoint? = nil) -> Bool {
        let alive = foes.filter { $0.alive }.count
        guard alive < 5, let sp = Self.specs[id] else { return false }
        let q = spot ?? freeStand(), p = stand(q, .foe)
        let m = Unit(sp, .foe, x: p.x, y: p.y)
        m.base = q; m.spot = slot(min(alive, 3), .foe); m.node.alpha = 0; m.node.run(.fadeIn(withDuration: 0.25))
        m.maxHp = sp.hp * encounter.foeHp * hpScale; m.hp = m.maxHp; m.row = alive < 2 ? 0 : 1
        place(m); foes.append(m); world.addChild(m.node); setPose(m, "idle")
        return true
    }

    // MARK: boss and elite moves (docs/38). Table: BossMoves.swift
    /// Nothing in hand: a move may be announced.
    private func isFree(_ u: Unit) -> Bool { u.busy <= 0 && u.pending == nil && u.dashTo == nil }

    /// Timer of the boss. The turn starts early by the length of the warning, so landings keep the interval of the table.
    private func bossAbility(_ u: Unit, _ dt: TimeInterval) {
        guard u.alive, u.immuneUntil <= clock else { return }
        if u.tell != nil { return advance(u, dt) }
        if !u.queue.isEmpty { if isFree(u) { announceNext(u) }; return }
        guard u.spec.isBoss, let every = BossMove.every(u.spec.id, phase2: u.phase2) else { return }
        u.bossT -= dt
        guard u.bossT <= BossMove.lead(u.spec.id, phase2: u.phase2), isFree(u) else { return }
        u.bossT = every; u.turn += 1
        u.queue = BossMove.turn(u.spec.id, phase2: u.phase2, n: u.turn)
        announceNext(u)
    }

    /// Red-door elites (docs/16 #1). 돌진 and 소환 are announced like boss moves.
    private func eliteAbility(_ u: Unit, _ dt: TimeInterval) {
        guard let ability = u.elite, u.tell == nil, u.queue.isEmpty else { return }
        switch ability {
        case "charge":
            u.eliteT -= dt
            guard u.eliteT <= BossMove.normal, isFree(u) else { return }
            u.eliteT = 10; u.queue = [.eliteCharge]; announceNext(u)
        case "summon":
            u.eliteT -= dt
            guard u.eliteT <= BossMove.normal, isFree(u), foes.filter({ $0.alive }).count < 4, wave < encounter.waves.count, let id = encounter.waves[wave].dropFirst().first else { return }
            u.eliteT = 15; u.queue = [.eliteCall(id)]; announceNext(u)
        case "rage":
            if !u.phase2, u.hp <= u.maxHp * 0.5 { u.phase2 = true; pop("격노!", at: u, .red); banner(u.spec.name + " 격노!"); shake(5) }
        default: break
        }
    }

    /// Whom the move will hit, or where the called foes will stand. Nil = the move would do nothing, so it is not announced either.
    private func aimed(_ u: Unit, _ m: BossMove) -> Tell? {
        let live = allies.filter { $0.alive }, row = live.filter { $0.row == 0 }
        let front = row.isEmpty ? live : row                                    // an empty front row leaves the back row open
        guard let first = front.first else { return nil }
        if m.canBeTaunted, let t = live.first(where: { $0.tauntUntil > clock }) { return Tell(m, targets: [t]) }
        switch m.aim {
        case .front: return Tell(m, targets: front)
        case .everyone: return Tell(m, targets: live)
        case .firstFront: return Tell(m, targets: [first])
        case .anyone: return Tell(m, targets: [live.randomElement() ?? first])
        case .two: return Tell(m, targets: Array(live.shuffled().prefix(2)))
        case .sealable:
            guard live.count >= 2, let t = live.filter({ $0 !== u.lastSealed }).randomElement() else { return nil }
            return Tell(m, targets: [t])
        case .pack:
            return foes.contains { $0.alive && $0 !== u } ? Tell(m) : nil
        case .places(let n):
            var spots: [CGPoint] = []
            for _ in 0..<max(0, min(n, 5 - foes.filter({ $0.alive }).count)) { spots.append(freeStand(besides: spots)) }
            return spots.isEmpty ? nil : Tell(m, places: spots)
        }
    }

    private func announceNext(_ u: Unit) {
        while !u.queue.isEmpty {
            guard let t = aimed(u, u.queue.removeFirst()) else { continue }
            u.tell = t
            u.pose = frames(u, t.move.pose).isEmpty ? "attack" : t.move.pose; u.poseTime = 0
            switch t.move.mark {
            case .hit: InnSound.play("warn_hit", volume: t.move.isHeavy ? 0.7 : 0.5)
            case .stop: InnSound.play("warn_stop", volume: 0.6)
            case .spawn: InnSound.play("warn_spawn", volume: 0.5)
            case .shout: InnSound.play("warn_shout", volume: 0.6)
            }
            drawWarning(u, t)
            return
        }
    }

    /// A stunned boss does not get further; the warning waits with it.
    private func advance(_ u: Unit, _ dt: TimeInterval) {
        guard let t = u.tell else { return }
        if !t.targets.isEmpty, !t.targets.contains(where: { $0.alive }) { return clearWarning(u) }      // everyone marked has fallen
        if u.busy <= 0 {
            t.left -= dt
            if t.move.runs, !t.ran, t.left <= Self.contact, let v = t.targets.first(where: { $0.alive }) { t.ran = true; dash(u, to: v, pose: false) }
        }
        drawWarning(u, t)
        if t.left <= 0 { land(u, t) }
    }

    private func clearWarning(_ u: Unit) {
        guard let t = u.tell else { return }
        t.marks.forEach { $0.removeFromParent() }; t.links.forEach { $0.removeFromParent() }
        u.tell = nil
    }

    private func land(_ u: Unit, _ t: Tell) {
        clearWarning(u)
        let m = t.move, hit = t.targets.filter { $0.alive }
        u.poseTime = u.pose.hasPrefix("attack") ? 2.0 / 12 : 2.0 / 8              // straight to the cut that lands
        u.busy = max(u.busy, 0.3)
        switch m.mark {
        case .hit:
            FightSound.play(.bite, u.spec.id, lead: 0, rate: m.isHeavy ? 0.88 : 1)
            shake(m.isHeavy ? 6 : 4)
            if m.isHeavy { InnHaptic.fire(.elite) }
            let boost = encounter.foeAtk * (u.spec.isBoss ? encounter.bossAtk : 1) * (u.elite != nil ? 1.3 : 1)
            for a in hit { hurt(a, u.spec.atk * boost * m.mult, from: u, chain: 0, color: .red) }
        case .stop:
            for a in hit {
                if rules.contains("k_herb"), !herbUsed { herbUsed = true; notice("k_herb", "약초 주머니 · " + a.spec.name + "을(를) 지킴"); continue }
                a.pending = nil
                if case .sealable = m.aim {
                    u.lastSealed = a; a.busy = max(a.busy, 10); a.sealedBy = u; putLock(on: a); chill(a, 10); say("seal")
                } else {
                    a.busy = max(a.busy, 3); a.stunUntil = clock + 3; pop("멈춤", at: a, .cyan); chill(a, 3)
                }
            }
        case .spawn:
            var came = false
            for q in t.places where spawnMinion(m.minion, hpScale: m.share, at: q) { came = true }
            if came, u.spec.id == "dawn_guardian" { say("summon") }
        case .shout:
            for f in foes where f.alive && f !== u { f.howlUntil = clock + 5 }
        }
        #if INN_TEST
        print("[boss] \(u.spec.id) \(m.name): marked \(t.targets.map { $0.spec.id }) hit \(hit.map { $0.spec.id }) at \(String(format: "%.2f", clock))")
        #endif
    }

    /// 거인's 쿵! during a warning: the move is lost and the next one comes after half the interval.
    private func breakOff(_ u: Unit) {
        guard u.tell != nil else { return }
        clearWarning(u); u.queue = []
        if u.elite != nil { u.eliteT = u.elite == "charge" ? 5 : 7.5 }
        else if let every = BossMove.every(u.spec.id, phase2: u.phase2) { u.bossT = every / 2 }
        u.pose = ""; setPose(u, "hit")
        callout("끊었다!", at: u); shake(5); InnSound.play("warn_break", volume: 0.8); InnHaptic.fire(.phase)
    }

    /// 거인 with full mana waits when the boss's next warning is less than 4 s away, and answers it.
    private func holdsBack(_ u: Unit) -> Bool {
        guard u.spec.id == "giant", u.alive, u.manaMax > 0, u.mana >= u.manaMax else { return false }
        return foes.contains { $0.alive && $0.spec.isBoss && $0.tell == nil && $0.queue.isEmpty && $0.bossT < 4 && BossMove.every($0.spec.id, phase2: $0.phase2) != nil }
    }

    // 멈춤 and 봉인 on a guest
    private func chill(_ a: Unit, _ time: TimeInterval) {
        a.sprite.run(.sequence([.colorize(with: .cyan, colorBlendFactor: 0.6, duration: 0.2), .wait(forDuration: max(0, time - 0.5)),
                                .colorize(with: a.restColor, colorBlendFactor: a.restBlend, duration: 0.3)]), withKey: "chill")
    }
    private func thaw(_ a: Unit) {
        a.sprite.removeAction(forKey: "chill")
        a.sprite.run(.colorize(with: a.restColor, colorBlendFactor: a.restBlend, duration: 0.2))
        a.lock?.removeFromParent(); a.lock = nil
    }
    private func putLock(on a: Unit) {
        a.lock?.removeFromParent()
        let n = SKNode(), l = SKLabelNode(text: "10")
        if let art = InnArt.texture("hud_seal") {
            art.filteringMode = .nearest
            let s = SKSpriteNode(texture: art, size: CGSize(width: 24, height: 24)); s.position.x = -12; n.addChild(s)
        }
        l.name = "left"; l.fontName = "AvenirNext-Heavy"; l.fontSize = 16; l.fontColor = .white
        l.horizontalAlignmentMode = .left; l.verticalAlignmentMode = .center; l.position.x = 3
        n.addChild(l); n.zPosition = 850; world.addChild(n); a.lock = n
    }
    private func keepLock(_ a: Unit) {
        guard let n = a.lock else { return }
        if a.sealedBy == nil || !a.alive { return thaw(a) }
        n.position = CGPoint(x: a.x, y: a.y + a.spec.top + 14)
        let left = "\(Int(a.busy.rounded(.up)))"
        if let l = n.childNode(withName: "left") as? SKLabelNode, l.text != left { l.text = left }
    }

    // MARK: warnings on the floor
    /// PLACEHOLDER shapes drawn in code until assets/fx/fx_warn_*.png exist (docs/38 §7). Every kind differs in shape, not only in colour.
    private static let warnArt: [BossMove.Mark: (name: String, size: CGSize)] = [
        .hit: ("fx_warn_hit", CGSize(width: 72, height: 32)), .stop: ("fx_warn_stop", CGSize(width: 72, height: 32)),
        .spawn: ("fx_warn_spawn", CGSize(width: 72, height: 32)), .shout: ("fx_warn_shout", CGSize(width: 144, height: 48))]
    private static let warnZ: CGFloat = 40            // over the floor, under every unit

    /// First call builds the marks, later calls fill them. Full = the move lands. 동작 줄이기: full from the start.
    private func drawWarning(_ u: Unit, _ t: Tell) {
        let k = reduceMotion ? 1 : t.progress, mark = t.move.mark
        guard let art = Self.warnArt[mark] else { return }
        let at: [CGPoint]
        switch mark {
        case .hit, .stop: at = t.targets.map { CGPoint(x: $0.x, y: $0.y) }
        case .spawn: at = t.places.map { stand($0, .foe) }
        case .shout: at = [CGPoint(x: u.x, y: u.y)]
        }
        if t.marks.isEmpty {
            t.cuts = sheetCuts(art.name)
            for _ in at {
                let n: SKNode = t.cuts.count == 6 ? SKSpriteNode(texture: t.cuts[0], size: art.size) : Self.warnShape(mark)
                n.zPosition = Self.warnZ; world.addChild(n); t.marks.append(n)
            }
            for _ in 0..<(mark == .hit ? max(0, at.count - 1) : 0) {
                let l = SKShapeNode(); l.strokeColor = UIColor(red: 1, green: 0.35, blue: 0.25, alpha: 0.75); l.lineWidth = 2; l.zPosition = Self.warnZ - 1
                world.addChild(l); t.links.append(l)
            }
        }
        for (i, n) in t.marks.enumerated() {
            n.position = at[i]
            if i < t.targets.count { n.isHidden = !t.targets[i].alive }
            if let s = n as? SKSpriteNode { s.texture = t.cuts[min(5, Int(k * 5))] }
            else if let s = n.childNode(withName: "fill") as? SKShapeNode { s.path = Self.warnFill(mark, k) }
        }
        let up = t.targets.filter { $0.alive }
        for (i, l) in t.links.enumerated() {
            guard i + 1 < up.count else { l.path = nil; continue }
            let p = CGMutablePath(); p.move(to: CGPoint(x: up[i].x, y: up[i].y)); p.addLine(to: CGPoint(x: up[i + 1].x, y: up[i + 1].y)); l.path = p
        }
    }

    private static func oval(_ rx: CGFloat, _ ry: CGFloat, _ a: CGFloat) -> CGPoint { CGPoint(x: cos(a) * rx, y: sin(a) * ry) }
    private static func closed(_ pts: [CGPoint]) -> CGPath { let p = CGMutablePath(); p.addLines(between: pts); p.closeSubpath(); return p }

    /// Outline (always the full size) with an empty child named "fill".
    private static func warnShape(_ mark: BossMove.Mark) -> SKShapeNode {
        let n: SKShapeNode, color: UIColor
        switch mark {
        case .hit:                      // saw teeth
            color = UIColor(red: 1, green: 0.3, blue: 0.2, alpha: 1)
            var teeth: [CGPoint] = []
            for i in 0..<32 { let out = i % 2 == 0; teeth.append(oval(out ? 36 : 29, out ? 16 : 12.5, CGFloat(i) * CGFloat.pi / 16)) }
            n = SKShapeNode(path: closed(teeth))
        case .stop:                     // clock face: ring with twelve ticks
            color = UIColor(red: 0.45, green: 0.85, blue: 1, alpha: 1)
            let p = CGMutablePath(); p.addEllipse(in: CGRect(x: -36, y: -16, width: 72, height: 32))
            for i in 0..<12 { let a = CGFloat(i) * .pi / 6; p.move(to: oval(36, 16, a)); p.addLine(to: oval(28, 12, a)) }
            n = SKShapeNode(path: p)
        case .spawn:                    // crack in the floor
            color = UIColor(red: 0.8, green: 0.5, blue: 1, alpha: 1)
            let p = CGMutablePath(); p.addLines(between: [CGPoint(x: -36, y: 0), CGPoint(x: -22, y: 5), CGPoint(x: -9, y: -4), CGPoint(x: 6, y: 5), CGPoint(x: 20, y: -4), CGPoint(x: 36, y: 1)])
            n = SKShapeNode(path: p)
        case .shout:                    // waves
            color = UIColor(red: 1, green: 0.65, blue: 0.2, alpha: 1)
            n = SKShapeNode(ellipseOf: CGSize(width: 144, height: 48))
        }
        n.strokeColor = color; n.fillColor = .clear; n.lineWidth = 2
        let fill = SKShapeNode(); fill.name = "fill"; fill.strokeColor = mark == .shout ? color : .clear; fill.lineWidth = 2
        fill.fillColor = mark == .shout ? .clear : color.withAlphaComponent(0.5)
        n.addChild(fill)
        return n
    }

    private static func warnFill(_ mark: BossMove.Mark, _ k: CGFloat) -> CGPath {
        switch mark {
        case .hit:                      // fills from the rim to the middle: the inner edge runs the other way round, which leaves a hole
            let p = CGMutablePath(), hole = 1 - k
            let step = CGFloat.pi / 16
            p.addLines(between: (0..<32).map { oval(29, 12.5, CGFloat($0) * step) }); p.closeSubpath()
            if hole > 0.02 { p.addLines(between: (0..<32).map { oval(29 * hole, 12.5 * hole, CGFloat(-$0) * step) }); p.closeSubpath() }
            return p
        case .stop:                     // one turn of the hand, from twelve o'clock
            let n = max(1, Int(k * 24))
            var pts = [CGPoint.zero]
            for i in 0...n { pts.append(oval(28, 12, CGFloat.pi / 2 - k * 2 * CGFloat.pi * CGFloat(i) / CGFloat(n))) }
            return closed(pts)
        case .spawn:                    // the crack opens
            let h = 14 * k
            return closed([CGPoint(x: -34, y: 0), CGPoint(x: -20, y: h * 0.8), CGPoint(x: -6, y: h * 0.6), CGPoint(x: 8, y: h), CGPoint(x: 22, y: h * 0.6), CGPoint(x: 34, y: 0),
                           CGPoint(x: 20, y: -h * 0.8), CGPoint(x: 6, y: -h * 0.6), CGPoint(x: -8, y: -h), CGPoint(x: -22, y: -h * 0.6)])
        case .shout:                    // two waves running outward
            let p = CGMutablePath()
            for w in [k, k * 0.6] where w > 0.05 { p.addEllipse(in: CGRect(x: -72 * w, y: -24 * w, width: 144 * w, height: 48 * w)) }
            return p
        }
    }

    // MARK: loop
    // MARK: loop
    override func update(_ currentTime: TimeInterval) {
        guard phase == .fight, !halted else {
            if phase != .ready, !halted, lastUpdate > 0 {      // the fight is decided: whoever is still out walks home
                let dt = min(currentTime - lastUpdate, 0.05) * Double(speedMultiplier)
                clock += dt; moveBolts(dt, hits: false)
                for u in allies + foes where u.alive { moveBody(u) }
            }
            lastUpdate = currentTime; return
        }
        var dt = lastUpdate == 0 ? 0 : currentTime - lastUpdate
        lastUpdate = currentTime
        dt = min(dt, 0.05) * Double(speedMultiplier)
        clock += dt
        step(dt)
        refreshHUD()
    }

    private func step(_ dt: TimeInterval) {
        tonight.burnThree = foes.filter({ $0.alive && $0.burn > 0 }).count >= 3 ? tonight.burnThree + dt : 0
        if tonight.burnThree >= 3 { fulfil("dragon") }
        for u in allies + foes where u.alive {
            if u.burn > 0 {
                u.burn -= dt; u.burnTick -= dt
                if u.burnTick <= 0 { u.burnTick = 1; hurt(u, burnDamage(u), from: nil, chain: 9, color: .orange) }
            }
            if u.burn <= 0, let e = u.embers { e.removeFromParent(); u.embers = nil }
            u.poseTime += dt
            moveBody(u)
            if let e = u.embers { e.position = CGPoint(x: u.x, y: u.y); e.zPosition = u.node.zPosition + 0.5 }
            if let s = u.stitch { s.position = CGPoint(x: u.x, y: u.y); s.zPosition = u.node.zPosition + 0.4 }
            if let s = u.swingAt, clock >= s {
                u.swingAt = nil; u.pose = ""; setPose(u, Self.attackPose(u))
                if u.pending != nil { attackSound(u, lead: 0.18) }
            }
            if u.pose == "walk", u.dashTo == nil, clock >= u.arriveAt { setPose(u, "idle") }
            if u.side == .foe { eliteAbility(u, dt); bossAbility(u, dt) }
            if u.regenLeft > 0, clock >= u.regenAt {
                u.regenLeft -= 1; u.regenAt = clock + 0.5
                restore(u, u.maxHp * u.regenRate * 0.5, from: ally("bathkeeper"))
            }
            if u.busy > 0 { u.busy -= dt }
            if u.sealedBy != nil, u.busy <= 0 { u.sealedBy = nil }
            keepLock(u)
            windUp(u)
            if let p = u.pending, clock >= p.at { u.pending = nil; strike(u, p.target) }
            guard u.alive, u.busy <= 0, u.tell == nil else { animate(u); continue }
            u.cd -= dt
            guard let target = pickTarget(for: u) else { animate(u); continue }
            if u.dashTo == nil, u.side == .ally, u.manaMax > 0, u.mana >= u.manaMax, !holdsBack(u) {
                cast(u, target)
                animate(u)
                continue
            }
            if u.cd <= 0, u.spec.id == "slime_king", u.attacks % 4 == 3, isFree(u) {          // every fourth attack is 내려치기
                u.attacks += 1; u.waited = 0
                u.cd = max(0.4, u.spec.cooldown * (u.phase2 ? 0.85 : 1) - BossMove.slam.lead - 0.3)
                u.queue = [.slam]; announceNext(u)
            } else if u.cd <= 0, isMelee(u), u.dashTo == nil, u.waited < Self.contact, isCornered(u) {
                u.waited += dt                                          // stand and take the blow, then go: nobody hits an empty place
            } else if u.cd <= 0, clock >= u.chargeUntil {
                var cdm = u.side == .ally ? haste : 1
                if u.side == .ally {
                    if clock < u.hasteUntil { cdm *= 0.7 }
                    if songFast, clock < u.buffUntil { cdm *= 0.85 }         // 음유시인 인연
                    if rules.contains("x_hush"), clock >= 10 { cdm *= 1.1 }   // 숨죽인 밤: slower after 10s
                    if clock < u.lunarUntil { cdm *= 0.8 }   // sc_lunar 달빛 걸음
                    if rules.contains("cc_duel"), foes.filter({ $0.alive }).count == 1 { cdm *= 0.8 }
                    if u.relayReady { u.relayReady = false; cdm *= 0.75 }
                }
                if u.side == .foe, !u.phase3, foes.contains(where: { $0.alive && $0.phase3 }) { cdm *= 0.75 }   // 새벽 재촉: 졸개도 빨라짐
                if u.phase3 { cdm *= 0.75 } else if u.phase2 { cdm *= u.elite == "rage" ? 0.77 : 0.85 }
                if u.spec.id == "orc_chief", u.phase2 { cdm *= 0.77 }            // 오크 대장 2페이즈: 공격 속도 +30%
                if u.side == .foe, clock < u.howlUntil { cdm *= 0.77 }            // 하울링
                if u.side == .foe, u.spec.id != "wolf_alpha", foes.contains(where: { $0.alive && $0.spec.id == "wolf_alpha" && clock < $0.howlUntil }) { cdm *= 0.77 }
                u.cd = u.spec.cooldown * cdm - u.waited; u.waited = 0
                let melee = isMelee(u)
                u.busy = melee ? 0.42 : 0.34
                u.special = false
                if melee { dash(u, to: target) } else { if u.pose.hasPrefix("attack") { u.pose = "" }; setPose(u, Self.attackPose(u)) }
                if u.side == .ally, u.spec.id == "innkeeper" { keeperStartFx(u, toward: target) }
                u.pending = (target, clock + (melee ? Self.contact : 0.17))
                if !melee, u.side == .foe { attackSound(u, lead: 0.17) }      // a guest's shot sounds when it leaves the hand
            } else if !u.pose.hasPrefix("attack"), Self.basicPoses.contains(u.pose) { setPose(u, "idle") }
            animate(u)
        }
        if rules.contains("k_bell") {                                           // 놋쇠 종: every 25s all foes stunned 1s
            bellT -= dt
            if bellT <= 0 { bellT = 25; for f in foes where f.alive { f.busy = max(f.busy, 1); f.pending = nil }; notice("k_bell", "놋쇠 종 · 적 1초 기절") }
        }
        moveBolts(dt)
        allies.forEach { $0.refreshBars() }; foes.forEach { $0.refreshBars() }
        // wave logic
        if foes.allSatisfy({ !$0.alive }) {
            if waveGap == 0, wave + 1 < encounter.waves.count { FightSound.cue("wave_clear", volume: 0.6, major: true) }
            waveGap += dt
            if waveGap > 1.0 {
                waveGap = 0; wave += 1
                if wave >= encounter.waves.count { finish(true) } else { spawnWave() }
            }
        }
        if allies.allSatisfy({ !$0.alive }) { finish(false) }
    }

    // MARK: melee dash
    /// Run up (0.24 s), swing so that the hit cut falls on `contact`, hop back (0.24 s). Drawing only: cooldowns do not wait for it.
    private static let run: TimeInterval = 0.24, contact: TimeInterval = 0.34, hold: TimeInterval = 0.46

    private func dash(_ u: Unit, to t: Unit, pose: Bool = true) {
        u.dashFrom = CGPoint(x: u.x - u.node.position.x, y: u.y - u.node.position.y)
        if t.dashTo != nil, clock < t.backAt { t.backAt = max(t.backAt, clock + Self.contact + 0.08) }      // it is out as well: they trade blows there
        let p = reachPoint(u, t)
        u.dashTo = CGPoint(x: p.x - u.node.position.x, y: p.y - u.node.position.y)
        u.prey = t; u.dashAt = clock; u.backAt = clock + Self.hold
        if pose {
            setPose(u, "walk"); u.poseTime = 0
            u.swingAt = clock + Self.contact - 0.18                 // 12 fps: the third cut is the hit
        } else { u.chargeUntil = clock + 0.5 }
    }

    private func isCornered(_ u: Unit) -> Bool {
        (u.side == .ally ? foes : allies).contains { $0.alive && $0.prey === u && $0.dashTo != nil && clock < $0.dashAt + Self.contact + 0.05 }
    }

    /// Where a unit is, or will be when an attack that starts now lands.
    private func ground(_ u: Unit) -> CGPoint {
        if let d = u.dashTo, clock < u.backAt { return CGPoint(x: u.node.position.x + d.x, y: u.node.position.y + d.y) }
        return u.home
    }

    /// Place in front of the target: body edge to body edge, on the lane that covers the others least.
    /// Never farther than a weapon reaches: a small overlap looks better than a blow that lands on somebody else.
    private func reachPoint(_ u: Unit, _ t: Unit) -> CGPoint {
        let at = ground(t), side: CGFloat = u.side == .ally ? -1 : 1
        let gap = u.front + t.front + 2
        let others = (allies + foes).filter { $0.alive && $0 !== u && $0 !== t }
        let boxes = others.map { o -> CGRect in let g = ground(o); return CGRect(x: g.x - o.front, y: g.y, width: o.front * 2, height: o.spec.top) }
        var best = CGPoint(x: at.x + side * gap, y: at.y - 4), low = CGFloat.infinity
        for lane in [CGFloat(-4), -14, 8, -24, 20] {
            for back in [CGFloat(0), 10] {
                let p = CGPoint(x: at.x + side * (gap + back), y: at.y + lane)
                guard p.y >= 120, p.y <= 228 else { continue }
                let me = CGRect(x: p.x - u.front, y: p.y, width: u.front * 2, height: u.spec.top)
                var cost = abs(lane) / 180 + back / 60
                for b in boxes { let o = me.intersection(b); if !o.isNull { cost += o.width * o.height / max(1, min(me.width * me.height, b.width * b.height)) * 3 } }
                if cost < low { low = cost; best = p }
            }
        }
        return best
    }

    private func moveBody(_ u: Unit) {
        guard let to = u.dashTo else { return }
        let k = u.node.xScale
        var p = to, hop: CGFloat = 0
        if clock < u.dashAt + Self.run {
            let f = CGFloat((clock - u.dashAt) / Self.run), e = 1 - (1 - f) * (1 - f)
            p = CGPoint(x: u.dashFrom.x + (to.x - u.dashFrom.x) * e, y: u.dashFrom.y + (to.y - u.dashFrom.y) * e)
        } else if clock >= u.backAt {
            let f = min(1, CGFloat((clock - u.backAt) / Self.run)), e = f * f * (3 - 2 * f)
            p = CGPoint(x: to.x * (1 - e), y: to.y * (1 - e)); hop = sin(f * .pi) * 12
            if u.pose.hasPrefix("attack") { setPose(u, "idle") }
            if f >= 1 { u.dashTo = nil; p = .zero; hop = 0 }
        }
        u.body.position = CGPoint(x: p.x / k, y: (p.y + hop) / k)
        u.shadow?.position.y = -hop / k                       // the shadow stays on the ground
        sortDepth(u)
    }

    /// Runs when a dash that starts now reaches its target.
    private func onContact(_ hit: @escaping () -> Void) {
        run(.sequence([.wait(forDuration: Self.contact), .run { [weak self] in if self?.phase == .fight { hit() } }]))
    }


    // MARK: mana, wishes (docs/31)
    /// Skill cost of this unit in its row, with the guest's own skill card counted in.
    private func manaCost(_ u: Unit) -> CGFloat {
        var cost = SkillBook.skill(u.spec.id, front: u.row == 0)?.mana ?? 0
        if ru("innkeeper", u) { cost -= 15 }
        if ru("witch", u) { cost += 10 }
        if ru("cook", u) || ru("giant", u) || ru("dragon", u) { cost += 15 }
        return cost
    }
    private func gain(_ u: Unit, _ amount: CGFloat) {
        guard u.alive, u.manaMax > 0 else { return }
        let before = u.mana
        u.mana = min(u.manaMax, before + amount)
        if u.side == .ally, before < u.manaMax, u.mana >= u.manaMax { FightSound.cue("mana", volume: 0.35, gap: 0.4) }
    }

    private func guest(_ id: String) -> Unit? { allies.first { $0.spec.id == id } }     // fallen guests too
    /// Skill strength from 소망 and 소원. Costs, number of targets and 검사's mana refund do not change.
    private func growth(_ u: Unit) -> CGFloat { u.grown ? SkillBook.wishUp : (u.hoped ? SkillBook.hopeUp : 1) }

    /// 작은 소망: adds up. The skill is stronger the moment it is reached.
    private func hope(_ id: String, _ amount: CGFloat) {
        guard amount > 0, let goal = hopeGoals[id], let u = guest(id), !u.hoped, SkillBook.wishes[id] != nil else { return }
        let now = (hopeProgress[id] ?? 0) + amount * (rules.contains("k_wish") ? 1.3 : 1)      // 소원 쪽지
        hopeProgress[id] = min(goal, now)
        guard now >= goal else { return }
        u.hoped = true; hopesMet.insert(id)
        if rules.contains("e_promise") { u.wishReady = true }       // 이른 약속
        pop("작은 소망 · 스킬 +30%", at: u, .systemYellow); FightSound.cue("hope", volume: 0.65, major: true)
        if u.alive { bondMotif(u) }
    }

    /// 소원: its scene just happened. The bond opens at once, in the middle of the fight; `fightEnded` keeps it only after a win.
    private func fulfil(_ id: String, atEnd: Bool = false) {
        guard let u = guest(id), u.wishReady, !u.grown else { return }
        u.grown = true; wishesMet.insert(id)
        pop("인연 · " + (SkillBook.bonds[id]?.name ?? ""), at: u, .systemYellow)
        if u.alive { bondMotif(u) }
        guard !atEnd else { return }                 // at the end the result banner is up; the reward screen names the guest
        banner(u.spec.name + "의 소원이 이루어졌다")
        run(.sequence([.wait(forDuration: 0.9), .run { [weak self, weak u] in self?.talk(u, "fight.wish", chance: 1, always: true) }]), withKey: "talk")
        FightSound.cue("wish", volume: 0.9, major: true); InnHaptic.fire(.phase)
    }

    /// Scenes that are judged when the fight is won.
    private func judgeWin() {
        let up = allies.filter { $0.alive }
        let stands = { (id: String) in up.contains { $0.spec.id == id } }
        let need = { (id: String) in SkillBook.wishes[id]?.need ?? 1 }
        let safe = fallen == 0 && up.count == allies.count
        if safe { hope("ferryman", 1); fulfil("cook", atEnd: true) }
        if safe, tonight.lowest <= 0.4 { fulfil("ferryman", atEnd: true) }
        if tonight.bossShots >= need("hunter") { fulfil("hunter", atEnd: true) }
        if up.filter({ $0.shield > 0 }).count >= need("tailor") { fulfil("tailor", atEnd: true) }
        if tonight.potBroke, stands("potter") { fulfil("potter", atEnd: true) }
        if tonight.giantHits >= need("giant"), stands("giant") { fulfil("giant", atEnd: true) }
        if tonight.dodged >= need("rabbit"), stands("rabbit") { fulfil("rabbit", atEnd: true) }
        if clock <= SkillBook.promptDelivery { fulfil("courier", atEnd: true) }
        if encounter.elite != nil { fulfil("guide", atEnd: true) }
    }

    /// HUD note of a guest whose bond is locked.
    private func wishNote(_ u: Unit) -> String {
        guard !u.grown, let w = SkillBook.wishes[u.spec.id], let goal = hopeGoals[u.spec.id] else { return "" }
        if !u.hoped { return "소망 \(w.count) \(Int(min(goal, hopeProgress[u.spec.id] ?? 0)))/\(Int(goal))" }
        guard u.wishReady else { return "소망 이룸 · 스킬 +30%" }
        guard w.counted else { return "소원 " + w.aim }
        let now: Int
        switch u.spec.id {
        case "hunter": now = tonight.bossShots
        case "librarian": now = tonight.marks
        case "giant": now = tonight.giantHits
        case "rabbit": now = tonight.dodged
        default: return "소원 " + w.aim
        }
        return "소원 \(w.aim) \(min(w.need, now))/\(w.need)"
    }

    /// A party member with what has happened so far tonight (guest panel opened during the fight).
    func memberNow(_ m: PartyMember) -> PartyMember {
        guard let u = guest(m.id) else { return m }
        var out = m
        out.wish = hopeProgress[m.id] ?? m.wish
        if u.hoped { out.hope = true }
        if u.grown { out.grown = true }
        return out
    }

    /// 소망 and 소원 that look at who casts and when.
    private func noteCast(_ u: Unit) {
        let id = u.spec.id
        if ["hunter", "swordsman", "rabbit", "bard"].contains(id) { hope(id, 1) }
        tonight.lastCast[id] = clock
        if allies.count == 4, allies.allSatisfy({ clock - (tonight.lastCast[$0.spec.id] ?? -99) <= 2 }) { fulfil("clockmaker") }
        if id == "bard" { tonight.singers = [] }
        else if u.buffUntil > clock {
            tonight.singers.insert(id)
            if tonight.singers.count >= 2 { fulfil("bard") }
        }
    }

    // MARK: shared effects
    /// Attack of an ally before next-hit bonuses. Skills multiply this value.
    private func power(_ u: Unit) -> CGFloat {
        var p = u.spec.atk * damageBonus
        if u.spec.id == "innkeeper" { p *= JourneyState.keeperAtk(row: u.row) }
        if u.buffUntil > clock { p *= songPower }
        if rules.contains("x_lone") { p *= allies.count == 1 ? 1.35 : 0.9 }
        if rules.contains("x_hush"), clock < 10 { p *= 1.4 }   // 숨죽인 밤: first 10s +40%
        if rules.contains("r_fang") { p *= 1 + 0.03 * CGFloat(min(10, kills)) }                                             // 붉은 송곳니
        if rules.contains("r_wall"), u.row == 1, allies.allSatisfy({ $0.row == 1 || $0.alive }) { p *= 1.2 }                 // 오래된 성벽
        if rules.contains("k_shield"), u.shield > 0 { p *= 1.15 }                                                          // 방패 못
        if rules.contains("sc_steam"), u.hp >= u.maxHp * 0.9 { p *= 1.18 }                                                 // 김 서린 잔
        if rules.contains("k_first"), firstKiller === u { p *= 1.25 }                                                      // 첫 손님
        if rules.contains("k_solo"), !inSynergy(u) { p *= 1.25 }                                                           // 홀로 핀 꽃
        if rules.contains("k_last"), u.hp <= u.maxHp * 0.35 { p *= 1.3 }                                                   // 마지막 잔
        return p
    }
    private func burnDamage(_ u: Unit) -> CGFloat {
        guard u.side == .foe else { return 3 }
        let k: CGFloat = has(.ember, 3) ? 3.5 : (has(.ember, 2) ? 1.5 : 1)
        return 4 * damageBonus * k
    }
    private func ignite(_ f: Unit, _ time: TimeInterval) {
        guard f.alive else { return }
        f.burn = max(f.burn, time + (has(.ember, 2) ? 2 : 0))
        if f.burnTick <= 0 { f.burnTick = 1 }
        if f.embers == nil { dragonEmbers(on: f); FightSound.cue("ignite", volume: 0.4, gap: 0.6) }
    }
    private func ward(_ u: Unit, _ amount: CGFloat) {
        guard u.alive else { return }
        let v = amount * (has(.wall, 2) ? 1.25 : 1)
        u.shield += v
        pop("방벽 +\(Int(v.rounded()))", at: u, .cyan); FightSound.cue("ward", volume: 0.45, gap: 0.6)
    }
    /// Healing. `from` gets the 소망 progress. With 온기 3 the overflow becomes a ward (up to 25% of max HP).
    private func restore(_ u: Unit, _ amount: CGFloat, from: Unit?) {
        guard u.alive else { return }
        let before = u.hp
        let full = amount * (has(.warm, 2) ? 1.3 : 1) * (rules.contains("cc_aftercare") ? 0.9 : 1)
        u.hp = min(u.maxHp, before + full)
        let healed = u.hp - before
        if let f = from {
            if f.spec.id == "cook" || f.spec.id == "bathkeeper" { hope(f.spec.id, healed) }
            if f.spec.id == "bathkeeper", u.wasLow, u.hp >= u.maxHp * 0.6 { u.wasLow = false; fulfil("bathkeeper") }
        }
        let over = full - healed
        if has(.warm, 3), over > 0 { u.shield = max(u.shield, min(u.maxHp * 0.25, u.shield + over)) }
        guard healed > 0 else { return }
        if rules.contains("cc_aftercare") { u.softUntil = clock + 3 }
        if rules.contains("k_lamp"), !lamping, let mate = partners(of: u).first(where: { $0.alive }) { lamping = true; restore(mate, amount * 0.5, from: nil); lamping = false }
        if healed >= 1 { pop("+\(Int(healed.rounded()))", at: u, .green); FightSound.cue("heal", volume: 0.4, gap: 1.2) }
    }
    private func weakest(_ n: Int) -> [Unit] {
        let live = allies.filter { $0.alive }.sorted { $0.hp / $0.maxHp < $1.hp / $1.maxHp }
        return Array(live.prefix(n))
    }
    private func stun(_ f: Unit, _ time: TimeInterval, cancel: Bool = false) {
        f.busy = max(f.busy, time)
        if cancel { f.pending = nil }
    }

    // MARK: sound of the fight (InnSound.swift, FightSound)
    /// Lumière sounds like what she holds.
    private func voice(_ u: Unit) -> String { u.spec.id == "innkeeper" ? (u.row == 0 ? "innkeeper_key" : "innkeeper_lantern") : u.spec.id }
    /// Fight time in real seconds: the fight can run at double speed, the sounds do not.
    private func seconds(_ t: TimeInterval) -> TimeInterval { t / Double(speedMultiplier) }
    private func attackSound(_ u: Unit, lead: TimeInterval) { FightSound.play(u.side == .ally ? .swing : .bite, voice(u), lead: u.side == .ally ? nil : seconds(lead)) }
    /// Skills that work a while after the cast: how long until the first hit. All others work at once,
    /// or let go of a shot at once (`shoots`: the hit sounds when it arrives).
    private static let shoots: Set<String> = ["hunter", "courier"]
    private static let castLead: [String: TimeInterval] = ["dragon": breathLead, "tailor": sewLead, "swordsman": contact, "rabbit": contact]
    /// A skill that works at once is heard coming while the guest finishes the last move.
    private func windUp(_ u: Unit) {
        guard u.side == .ally, !u.wound, u.manaMax > 0, u.mana >= u.manaMax, Self.castLead[u.spec.id] == nil, u.pending == nil, !holdsBack(u) else { return }
        let left = max(u.busy, u.dashTo != nil ? u.backAt + Self.run - clock : 0)
        guard left > 0.06, left <= 0.45 else { return }
        u.wound = true
        FightSound.play(.cast, voice(u), lead: seconds(left))
    }

    // MARK: skills. Numbers: tools/balance/design.json
    private func cast(_ u: Unit, _ target: Unit) {
        u.mana = 0; u.busy = SkillBook.castTime; u.pending = nil
        setPose(u, "idle")
        u.special = u.spec.id == "tailor" || u.spec.id == "dragon"
        setPose(u, Self.attackPose(u))
        if let info = SkillBook.skill(u.spec.id, front: u.row == 0) { callout(info.name, at: u) }
        if !u.wound, let lead = Self.castLead[u.spec.id] ?? (Self.shoots.contains(u.spec.id) ? 0.1 : nil) { FightSound.play(.cast, voice(u), lead: seconds(lead)) }
        u.wound = false
        noteCast(u)
        perform(u, target)
        afterCast(u)
        if rules.contains("e_bell"), !u.rang {                                   // 두 번째 종소리: the effect once more, without mana or a new count
            u.rang = true
            // Effects that last do not add up: their repeat comes when the first one runs out.
            let wait: TimeInterval = ["bard": 6, "guide": 5, "bathkeeper": 4, "rabbit": 3][u.spec.id] ?? 0.9
            run(.sequence([.wait(forDuration: wait), .run { [weak self] in
                guard let self else { return }
                guard self.phase == .fight, u.alive, let t = self.pickTarget(for: u) else { u.rang = false; return }      // the wave ended first: the next skill rings
                self.callout("한 번 더!", at: u); self.perform(u, t)
            }]))
        }
        if TestMode.freezeOnCast { DispatchQueue.main.asyncAfter(deadline: .now() + (u.special ? 0.55 : (u.dashTo == nil ? 0.18 : 0.4))) { [weak self] in if let self, !self.halted { self.togglePause() } } }
    }

    private func perform(_ u: Unit, _ target: Unit) {
        if Self.castLead[u.spec.id] == nil, !Self.shoots.contains(u.spec.id) { FightSound.play(.burst, voice(u)) }
        switch u.theme {
        case .ember?: castEmber(u, target)
        case .wall?: castWall(u, target)
        case .step?: castStep(u, target)
        case .warm?: castWarm(u, target)
        case nil: break
        }
        if u.spec.id == "innkeeper", rules.contains("e_keys") { otherHand(u) }
    }
    /// 열쇠와 랜턴: Lumière adds half of the skill of the other row. No 도발 from the back row.
    private func otherHand(_ u: Unit) {
        if u.row == 0 {
            let p = power(u) / JourneyState.keeperAtk(row: 0) * JourneyState.keeperAtk(row: 1)
            for f in foes where f.alive { keeperHitFx(row: 1, at: f); skillHit(u, f, p * 1.5) }
            for a in allies where a.alive && a !== u { a.nextBonus = max(a.nextBonus, 1.25) }
        } else {
            for a in allies where a.alive { ward(a, a.maxHp * (a === u ? 0.08 : 0.035)) }
        }
    }

    /// Rules that react to any skill.
    private func afterCast(_ u: Unit) {
        let others = allies.filter { $0.alive && $0 !== u }
        if has(.step, 3) {
            for a in others { gain(a, 12) }
            synFx("express", at: u, name: InnTheme.step.name)
        }
        if rules.contains("sc_chorus") { for a in allies where a.alive { ward(a, a.maxHp * 0.02) } }       // 합창의 막
        if rules.contains("sc_lunar") { u.lunarUntil = clock + 3 }                                          // 달빛 걸음
        if rules.contains("k_chime") { for a in partners(of: u) where a.alive { gain(a, 8) } }              // 겹종
        if rules.contains("sc_fire"), u.theme == .ember, let src = foes.first(where: { $0.alive && $0.burn > 0 }) {      // 옮겨붙는 불
            let cold = foes.filter { $0.alive && $0.burn <= 0 }
            if let n = cold.min(by: { dist($0.spot, src.spot) < dist($1.spot, src.spot) }) { ignite(n, 3); pop("옮겨붙음", at: n, .orange) }
        }
    }

    /// Skill damage to one foe. 불씨 2: every 불씨 skill also sets the foe on fire.
    private func skillHit(_ u: Unit, _ f: Unit, _ dmg: CGFloat, burn: TimeInterval = 0) {
        guard f.alive else { return }
        let dmg = dmg * (rules.contains("k_fire") && f.burn > 0 ? 1.2 : 1)          // 불씨 항아리: foes that burn already
        if u.theme == .ember, has(.ember, 2) { ignite(f, 1); flash(InnTheme.ember.name) }
        if burn > 0 { ignite(f, burn) }
        let before = f.hp + f.shield
        hurt(f, dmg, from: u, chain: 0, color: UIColor(red: 1, green: 0.85, blue: 0.4, alpha: 1))
        guard f.hp + f.shield < before else { return }          // missed or immune
        if rules.contains("cu_tip"), !f.alive, tipGold < 15 { tipGold += 3; pop("+3G", at: f, .systemYellow) }      // 팁 항아리
        if u.spec.id == "courier" { hope("courier", 1) }
        if u.spec.id == "hunter", f.spec.isBoss { tonight.bossShots += 1 }
    }

    private func castEmber(_ u: Unit, _ target: Unit) {
        let p = power(u) * growth(u), live = foes.filter { $0.alive }
        switch u.spec.id {
        case "innkeeper":                                   // 등불 올리기
            keeperStartFx(u)
            for f in live { keeperHitFx(row: 1, at: f); skillHit(u, f, p * 3) }
            for a in allies where a.alive && a !== u { a.nextBonus = max(a.nextBonus, 1.5) }
            shake(3)
        case "hunter":                                      // 꿰뚫는 화살
            let time: TimeInterval = ru("hunter", u) ? 8 : 4
            let dmg = p * 3.4 * (ru("hunter", u) ? 0.8 : 1)
            var hits = [target]
            if u.grown, let next = live.filter({ $0 !== target }).min(by: { dist($0.spot, target.spot) < dist($1.spot, target.spot) }) { hits.append(next) }
            for (i, f) in hits.enumerated() {
                shot("fx_hunter_arrow", CGSize(width: 72, height: 36), from: u, to: f) { [weak self] in
                    guard let self else { return }
                    if i == 0 { FightSound.play(.burst, "hunter") }
                    self.skillHit(u, f, dmg, burn: time)
                    self.footFx("fx_hunter_ignite", CGSize(width: 48, height: 48), on: f)
                }
            }
        case "witch":                                       // 별똥 폭발
            let radius: CGFloat = ru("witch", u) ? 210 : 150      // 150 reaches all four places from the front foe (docs/32)
            let center = target.spot, middle = CGPoint(x: target.x, y: target.y)
            let caught = live.filter { dist($0.spot, center) <= radius }
            ring(at: middle, radius: radius)
            if caught.count >= 2 { hope("witch", 1) }
            if caught.count >= 4 { fulfil("witch") }
            for f in caught {
                footFx("fx_witch_rift", CGSize(width: 64, height: 64), on: f, duration: 0.36)
                skillHit(u, f, p * 2.1)
            }
            for f in foes where f.alive && f.burn > 0 { skillHit(u, f, p * 0.8) }
            if u.grown {
                run(.sequence([.wait(forDuration: 0.3), .run { [weak self] in
                    guard let self, self.phase == .fight else { return }
                    self.ring(at: middle, radius: radius); FightSound.play(.burst, "witch")
                    for f in self.foes where f.alive && self.dist(f.spot, center) <= radius { self.skillHit(u, f, p * 2.1 * 0.6) }
                }]))
            }
        case "dragon":                                      // 한 모금 불
            var k: CGFloat = u.grown ? 1.7 * 1.25 : 1.7
            if ru("dragon", u) { k *= 1.35 }
            u.cd = max(u.cd, 0.35)                          // the breath cut is not broken off by a basic attack
            dragonBreathFx(u, to: live)
            run(.sequence([.wait(forDuration: Self.breathLead), .run { [weak self] in
                guard let self, self.phase == .fight else { return }
                let now = self.foes.filter { $0.alive }
                FightSound.play(.burst, "dragon")
                self.hope("dragon", CGFloat(now.count))
                for f in now { self.dragonHitFx(on: f); self.skillHit(u, f, p * k, burn: u.grown ? 999 : 4) }
            }]))
        case "librarian":                                   // 먹물 책갈피
            let time: TimeInterval = ru("librarian", u) ? 10 : 6
            let dmg = p * 2.4 * (ru("librarian", u) ? 0.75 : 1)
            let big = live.sorted { $0.hp > $1.hp }
            if let f = big.first {
                hope("librarian", 1)
                if !f.booked { f.booked = true; tonight.marks += 1 }
            }
            for (i, f) in big.prefix(u.grown ? 2 : 1).enumerated() {
                skillHit(u, f, i == 0 ? dmg : dmg * 0.7)
                f.markUntil = clock + time
                pop("표식", at: f, .systemIndigo)
                bodyFx("fx_librarian_bookmark", CGSize(width: 40, height: 50), on: f, yFrac: 0.95, duration: 0.5)
            }
            if tonight.marks >= 3 { fulfil("librarian") }
        default: break
        }
    }

    private func castWall(_ u: Unit, _ target: Unit) {
        let up = growth(u), p = power(u) * up, live = foes.filter { $0.alive }, team = allies.filter { $0.alive }
        switch u.spec.id {
        case "innkeeper":                                   // 문단속
            keeperStartFx(u)
            u.tauntUntil = clock + 4; pop("이쪽이야!", at: u, .yellow)
            for a in team {
                ward(a, a.maxHp * (a === u ? 0.16 : 0.07))
                footFx("fx_tailor_ward", CGSize(width: 80, height: 32), on: a, duration: 0.59)
            }
        case "tailor":                                      // 꿰매기
            let card = ru("tailor", u)
            for (i, a) in weakest(card ? 3 : 2).enumerated() {
                run(.sequence([.wait(forDuration: Self.sewPose), .run { [weak self] in self?.tailorThreadFx(from: u, to: a) },
                               .wait(forDuration: Self.sewLead - Self.sewPose), .run { [weak self] in
                    guard let self, self.phase == .fight else { return }
                    if i == 0 { FightSound.play(.burst, "tailor") }
                    guard a.alive else { return }
                    self.ward(a, a.maxHp * (card ? 0.09 : 0.12) * up); self.sew(on: a)
                    if u.grown { self.gain(a, 18) }
                }]))
            }
        case "potter":                                      // 두 겹 굽기
            let card = ru("potter", u)
            ward(u, u.maxHp * (card ? 0.12 : 0.16) * up); bondMotif(u)
            for a in team where a !== u && a.row == 0 { ward(a, a.maxHp * (card ? 0.12 : 0.06) * up); footFx("fx_potter_clay", CGSize(width: 56, height: 32), on: a) }
        case "giant":                                       // 쿵!
            u.tauntUntil = clock + 4; shake(6)
            var time: TimeInterval = u.grown ? 1.6 : 0.8 * Double(up)
            if ru("giant", u) { time += 0.5 }
            for f in live where f.row == 0 || u.grown {
                breakOff(f); stun(f, time, cancel: true); footFx("fx_giant_stone", CGSize(width: 64, height: 54), on: f)
                skillHit(u, f, p * 1.2)
            }
        case "swordsman":                                   // 마무리 베기
            let dmg = p * 2.7 * (ru("swordsman", u) ? 0.85 : 1)
            let refund = u.manaMax * (ru("swordsman", u) ? 1 : 0.5)
            slash(u, dmg, refund, times: u.grown ? 2 : 1, killed: false)
        default: break
        }
    }

    /// 마무리 베기: runs to the weakest foe; the bond adds a second slash.
    private func slash(_ u: Unit, _ dmg: CGFloat, _ refund: CGFloat, times: Int, killed: Bool) {
        guard times > 0, let f = foes.filter({ $0.alive }).min(by: { $0.hp < $1.hp }) else {
            if killed, u.alive { gain(u, refund); pop("마나 회수", at: u, .systemBlue) }
            return
        }
        if u.alive { dash(u, to: f) }
        onContact { [weak self] in
            guard let self else { return }
            FightSound.play(.burst, "swordsman")
            self.bodyFx("fx_swordsman_edge", CGSize(width: 84, height: 72), on: f)
            self.skillHit(u, f, dmg)
            self.slash(u, dmg, refund, times: times - 1, killed: killed || !f.alive)
        }
    }

    private func castStep(_ u: Unit, _ target: Unit) {
        let up = growth(u), p = power(u) * up, live = foes.filter { $0.alive }, team = allies.filter { $0.alive }
        switch u.spec.id {
        case "courier":                                     // 급행 배달
            let card = ru("courier", u)
            if !card { u.hasteUntil = clock + 4 }
            let dmg = p * 1.8 * (card ? 1.3 : 1)
            for i in 0..<(u.grown ? 5 : 3) {
                run(.sequence([.wait(forDuration: 0.09 * Double(i)), .run { [weak self] in
                    guard let self, self.phase == .fight, u.alive, let f = self.pickTarget(for: u) else { return }
                    self.shot("fx_courier_seal", CGSize(width: 48, height: 32), from: u, to: f) { [weak self] in
                        FightSound.play(i == 0 ? .burst : .land, "courier", rate: 1 + 0.08 * Float(i), file: .burst)      // each letter a little higher
                        self?.skillHit(u, f, dmg)
                    }
                }]))
            }
        case "rabbit":                                      // 달빛 뜀
            let card = ru("rabbit", u)
            let f = live.filter { $0.row == 1 }.min(by: { $0.hp < $1.hp }) ?? target
            dash(u, to: f)
            onContact { [weak self] in
                FightSound.play(.burst, "rabbit")
                self?.footFx("fx_rabbit_step", CGSize(width: 60, height: 50), on: f)
                self?.skillHit(u, f, p * 1.8 * (card ? 0.75 : 1))
            }
            u.dodges = card ? 3 : 2
            if u.grown { for a in team where a.row == 0 { a.dodges = max(a.dodges, 1); footFx("fx_rabbit_step", CGSize(width: 48, height: 40), on: a) } }
        case "clockmaker":                                  // 태엽 감기
            let card = ru("clockmaker", u)
            let mana = (card ? 16 : 22) * up
            bondMotif(u); hope("clockmaker", mana * CGFloat(team.count - 1))
            for a in team where a !== u { gain(a, mana); footFx("fx_clockmaker_gear", CGSize(width: 56, height: 32), on: a) }
            if u.grown, let k = ally("innkeeper") { gain(k, 50) }
            for f in live { stun(f, (card ? 1 : 0.5) * Double(up)); pop("멈칫", at: f, .cyan) }
        case "bard":                                        // 후렴
            songFast = u.grown
            songPower = 1 + (ru("bard", u) ? 0.2 : 0.25) * up
            let time: TimeInterval = ru("bard", u) ? 9 : 6
            for a in team { a.buffUntil = clock + time; bodyFx("fx_bard_note", CGSize(width: 48, height: 48), on: a, yFrac: 0.7, duration: 0.5) }
        default: break
        }
    }

    private func castWarm(_ u: Unit, _ target: Unit) {
        let up = growth(u), p = power(u) * up, live = foes.filter { $0.alive }, team = allies.filter { $0.alive }
        switch u.spec.id {
        case "cook":                                        // 한 솥 가득
            let k: CGFloat = ru("cook", u) ? 1.4 : 1
            let low = weakest(1).first
            for a in team {
                restore(a, a.maxHp * (a === low ? 0.15 : 0.07) * k * up, from: u)
                bodyFx("fx_cook_meal", CGSize(width: 48, height: 48), on: a, yFrac: 0.9, duration: 0.45)
            }
        case "bathkeeper":                                  // 따뜻한 물
            let card = ru("bathkeeper", u)
            let time: TimeInterval = (u.grown ? 7 : 4) + (card ? 2 : 0)
            for a in team {
                a.regenLeft = Int(time * 2); a.regenAt = clock + 0.5; a.regenRate = (card ? 0.02 : 0.025) * up
                a.guardUntil = clock + 4
                footFx("fx_bathkeeper_steam", CGSize(width: 56, height: 56), on: a, duration: 0.5)
                if u.grown, a !== u, a.busy > 0.6 { a.busy = 0; a.sealedBy = nil; a.stunUntil = 0; thaw(a); pop("풀려났다", at: a, .systemTeal) }
            }
        case "guide":                                       // 이쪽이에요
            let card = ru("guide", u)
            let time: TimeInterval = card ? 8 : 5
            if let f = live.max(by: { $0.spec.atk / CGFloat($0.spec.cooldown) < $1.spec.atk / CGFloat($1.spec.cooldown) }) {
                hope("guide", 1)
                f.focusUntil = clock + time; f.markUntil = max(f.markUntil, clock + time)
                footFx("fx_guide_waymark", CGSize(width: 64, height: 42), on: f, duration: 0.6); pop("여기!", at: f, .yellow)
                skillHit(u, f, p * 1.2)
            }
            for a in weakest(1) { restore(a, a.maxHp * (card ? 0.06 : 0.12) * up, from: u) }
        case "ferryman":                                    // 노 젓기
            let card = ru("ferryman", u)
            let near = live.sorted { dist($0.spot, u.spot) < dist($1.spot, u.spot) }
            for f in near.prefix(u.grown ? near.count : 2) {
                footFx("fx_ferryman_ripple", CGSize(width: 80, height: 40), on: f, duration: 0.45)
                if u.grown { stun(f, 0.8) }
                skillHit(u, f, p * 1.6 * (card ? 0.8 : 1))
            }
            for a in (u.grown ? team : weakest(1)) { restore(a, a.maxHp * (card ? 0.18 : 0.1) * up, from: u) }
        default: break
        }
    }

    /// Projectile of a skill: the guest's own sheet flies to the foe, then `done`.
    private func shot(_ name: String, _ size: CGSize, from u: Unit, to f: Unit, done: @escaping () -> Void) {
        let start = CGPoint(x: u.x + 24, y: u.y + u.spec.top * 0.55)
        let end = CGPoint(x: f.x - 14, y: f.y + f.spec.top * 0.5)
        let node: SKNode
        if let s = loopSprite(name, size: size, anchor: CGPoint(x: 0.8, y: 0.5)) {
            s.zRotation = atan2(end.y - start.y, end.x - start.x); node = s
        } else {
            let dot = SKShapeNode(circleOfRadius: 6); dot.fillColor = .yellow; dot.strokeColor = .clear; node = dot
        }
        launch(node, from: start, at: f, speed: 760, turn: node is SKSpriteNode, done: done)
    }

    /// A shot in the air. It flies at its own speed toward the chest of a target that may be running, and never backwards:
    /// a target that runs into it, or past it, is hit there.
    private struct Bolt { let node: SKNode, target: Unit, speed: CGFloat, turn: Bool, done: () -> Void; var left: TimeInterval = 1.5 }
    private var bolts: [Bolt] = []

    private func chest(_ t: Unit) -> CGPoint { CGPoint(x: t.x + (t.side == .foe ? -14 : 14), y: t.y + t.spec.top * 0.5) }

    private func launch(_ node: SKNode, from start: CGPoint, at t: Unit, speed: CGFloat, turn: Bool, done: @escaping () -> Void) {
        node.position = start; node.zPosition = 500; world.addChild(node)
        bolts.append(Bolt(node: node, target: t, speed: speed, turn: turn, done: done))
    }

    private func moveBolts(_ dt: TimeInterval, hits: Bool = true) {
        guard dt > 0, !bolts.isEmpty else { return }
        var flying: [Bolt] = [], landed: [Bolt] = []
        for var b in bolts {
            let p = b.node.position, to = chest(b.target), way = hypot(to.x - p.x, to.y - p.y), go = b.speed * CGFloat(dt)
            b.left -= dt
            let ahead = (to.x - p.x) * (b.target.side == .foe ? 1 : -1)
            if ahead <= go * 0.5 || way <= go || b.left <= 0 { b.node.removeFromParent(); landed.append(b); continue }
            b.node.position = CGPoint(x: p.x + (to.x - p.x) / way * go, y: p.y + (to.y - p.y) / way * go)
            if b.turn {                                 // the head swings round, it does not snap
                var d = atan2(to.y - p.y, to.x - p.x) - b.node.zRotation
                d = atan2(sin(d), cos(d))
                b.node.zRotation += d * min(1, CGFloat(dt) * 14)
            }
            flying.append(b)
        }
        bolts = flying
        if hits { landed.forEach { $0.done() } }
    }

    private func ring(at p: CGPoint, radius: CGFloat) {
        let r = SKShapeNode(circleOfRadius: radius)
        r.strokeColor = UIColor(red: 0.7, green: 0.5, blue: 1, alpha: 1); r.fillColor = .clear; r.lineWidth = 2
        r.position = CGPoint(x: p.x, y: p.y + 30); r.zPosition = 400; world.addChild(r)
        r.run(.sequence([.group([.fadeOut(withDuration: 0.3), .scale(to: 1.2, duration: 0.3)]), .removeFromParent()]))
    }

    /// Skill name over the caster: larger than damage numbers, stays a little longer.
    private func callout(_ text: String, at u: Unit) {
        let l = SKLabelNode(text: text)
        l.fontName = "AvenirNext-Heavy"; l.fontSize = 17
        l.fontColor = UIColor(red: 1, green: 0.88, blue: 0.55, alpha: 1)
        l.position = CGPoint(x: u.x, y: u.y + u.spec.top + 30); l.zPosition = 950
        world.addChild(l)
        l.setScale(0.7)
        l.run(.sequence([.scale(to: 1, duration: 0.1), .wait(forDuration: 0.6), .fadeOut(withDuration: 0.25), .removeFromParent()]))
    }

    // MARK: speech bubbles (InnTalk). At most two in a fight, five seconds apart; the words of a 소원 come on top of that (of two at once, the later one).
    private func talkSoon(_ key: String, chance: Double) {
        run(.sequence([.wait(forDuration: 1.8), .run { [weak self] in
            guard let self else { return }
            self.talk(self.allies.filter { $0.alive }.randomElement(), key, chance: chance)
        }]), withKey: "talk")
    }

    private func talk(_ who: Unit?, _ key: String, chance: Double, always: Bool = false) {
        guard phase == .fight, line == nil, let u = who, u.alive, always || (words < 2 && clock - spokeAt >= 5 && Double.random(in: 0..<1) < chance),
              let said = InnTalk.pick(u.spec.id, key) else { return }
        words += 1; spokeAt = clock
        world.childNode(withName: "bubble")?.removeFromParent()
        bubble(said.text, at: u)
    }

    /// Over the head; beside it when the head is too close to the night title: toward the foes, or to the left when a mate stands there.
    private func bubble(_ text: String, at u: Unit) {
        let l = SKLabelNode(text: text)
        l.fontName = "AvenirNext-DemiBold"; l.fontSize = 13; l.fontColor = UIColor(red: 0.17, green: 0.11, blue: 0.07, alpha: 1)
        l.numberOfLines = 0; l.preferredMaxLayoutWidth = 150; l.verticalAlignmentMode = .center
        let w = max(44, l.frame.width + 20), h = l.frame.height + 14
        let ceiling = size.height - 92, head = u.y + u.spec.top + 8
        let over = head + 7 + h <= ceiling
        let least = (view?.safeAreaInsets.left ?? 0) + 8 + w / 2
        let sideY = min(ceiling - h / 2, u.y + u.spec.top * 0.8)
        let right = !allies.contains { $0 !== u && $0.alive && $0.x > u.x + 20 && $0.x < u.x + 64 + w && $0.y + $0.spec.top > sideY - h / 2 }
        var at = CGPoint(x: u.x, y: head + 7 + h / 2)
        if over { at.x = min(max(u.x, least), size.width - w / 2 - 12) }
        else {
            at.y = sideY
            at.x = right ? u.x + 34 + w / 2 : max(least, u.x - 34 - w / 2)
        }
        let shape = CGMutablePath()
        shape.addRoundedRect(in: CGRect(x: -w / 2, y: -h / 2, width: w, height: h), cornerWidth: 9, cornerHeight: 9)
        let tail = CGMutablePath()
        if over {
            let x = min(max(u.x - at.x, 14 - w / 2), w / 2 - 14)
            tail.addLines(between: [CGPoint(x: x - 5, y: 1 - h / 2), CGPoint(x: x, y: -7 - h / 2), CGPoint(x: x + 5, y: 1 - h / 2)])
        } else {
            let s: CGFloat = right ? -1 : 1
            tail.addLines(between: [CGPoint(x: s * (w / 2 - 1), y: 5), CGPoint(x: s * (w / 2 + 8), y: 0), CGPoint(x: s * (w / 2 - 1), y: -5)])
        }
        tail.closeSubpath()
        let paper = UIColor(red: 0.98, green: 0.94, blue: 0.85, alpha: 0.96), rim = UIColor(red: 0.45, green: 0.31, blue: 0.19, alpha: 1)
        let node = SKNode(); node.name = "bubble"; node.position = at; node.zPosition = 940
        let box = SKShapeNode(path: shape); box.fillColor = paper; box.strokeColor = rim; box.lineWidth = 1.5
        let tip = SKShapeNode(path: tail); tip.fillColor = paper; tip.strokeColor = .clear; tip.zPosition = 0.1
        l.position = .zero; l.zPosition = 0.2
        node.addChild(box); node.addChild(tip); node.addChild(l); world.addChild(node)
        node.alpha = 0; node.setScale(0.8)
        let hold = (1.3 + Double(text.count) * 0.07) * Double(speedMultiplier)      // reading time is real time
        node.run(.sequence([.group([.fadeIn(withDuration: 0.12), .scale(to: 1, duration: 0.12)]), .wait(forDuration: hold), .fadeOut(withDuration: 0.25), .removeFromParent()]))
    }

    private func finish(_ win: Bool) {
        guard phase == .fight else { return }
        if win { judgeWin(); curfewWon = rules.contains("x_curfew") && clock <= 60 }
        phase = win ? .won : .lost
        foes.forEach { clearWarning($0) }
        if win, foes.contains(where: { $0.spec.id == "dawn_guardian" }) { line = nil; say("fall") }
        showing.values.forEach { $0.removeFromParent() }; showing = [:]; waiting = [:]      // the result does not wait for older news
        banner(win ? InnVoice.nightPassed.randomElement()! : "등불이 흔들리다 꺼졌다")
        #if INN_TEST
        FightSound.report()
        #endif
        InnSound.play(win ? (foes.contains { $0.spec.isBoss } ? "boss_down" : "win") : "fail", volume: 0.95); InnHaptic.fire(win ? .win : .lose)
        var left: [String: CGFloat] = [:]
        for a in allies { left[a.spec.id] = a.alive ? max(0.05, a.hp / a.maxHp) : 0 }
        onFinish?(win, left, hopesMet, wishesMet, hopeProgress)
    }

    // MARK: combat
    private func strike(_ u: Unit, _ target: Unit) {
        guard u.alive else { return }
        var t = target
        if !t.alive, let n = (u.side == .ally ? foes : allies).first(where: { $0.alive }) { t = n }
        u.attacks += 1
        if u.side == .ally, !isMelee(u) { attackSound(u, lead: 0) }
        let boost = u.side == .ally ? 1 : encounter.foeAtk * (u.spec.isBoss ? encounter.bossAtk : 1) * (u.elite != nil ? 1.3 : 1)
        var dmg = u.side == .ally ? power(u) * u.nextBonus : u.spec.atk * boost
        if u.side == .ally {
            u.nextBonus = 1
            if ru("innkeeper", u) { dmg *= 0.8 }
            gain(u, SkillBook.manaPerAttack)
        }
        if u.side == .ally {
            let n = foes.filter { $0.alive }.count
            if waveFirst { waveFirst = false; if rules.contains("cc_opener") { dmg *= 1.8; pop("선수!", at: u, .yellow) } }
            if rules.contains("cc_finisher") { dmg *= t.hp <= t.maxHp * 0.3 ? 1.35 : 0.95 }
            if rules.contains("c_dagger"), u.attacks % 5 == 0 { dmg *= 2; pop("푹!", at: u, .yellow) }      // 작은 단검
            if rules.contains("cc_focus") {
                if u.focusTarget === t { u.focusN = min(5, u.focusN + 1) } else { u.focusTarget = t; u.focusN = 0 }
                dmg *= 1 + 0.06 * CGFloat(u.focusN)
            }
            if rules.contains("cc_crowd") { dmg *= n >= 4 ? 1.12 : 0.92 }
            if rules.contains("cc_duel"), n >= 4 { dmg *= 0.95 }
        }
        let from = CGPoint(x: u.x + (u.side == .ally ? 24 : -24), y: u.y + u.spec.top * 0.55 * u.node.xScale)
        let fly = { (color: UIColor, done: @escaping () -> Void) in
            let to = CGPoint(x: t.x + (t.side == .foe ? -14 : 14), y: t.y + t.spec.top * 0.5)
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
            } else if u.side == .ally, let m = Self.muzzles[u.spec.id], let b = self.loopSprite("fx_atk_" + u.spec.id, size: m.size, anchor: CGPoint(x: 46.0 / 48.0, y: 0.5)) {
                start = self.cutPoint(u, cutX: m.x, cutY: m.y, footX: u.spec.frame.width / 2, footY: u.spec.frame.height * u.spec.anchorY)
                b.zRotation = atan2(to.y - start.y, to.x - start.x)
                p = b
            } else {
                let dot = SKShapeNode(circleOfRadius: u.spec.base == "witch" ? 6 : 4)
                dot.fillColor = color; dot.strokeColor = .clear
                p = dot
            }
            self.launch(p, from: start, at: t, speed: 520, turn: p is SKSpriteNode && u.spec.id != "witch", done: done)
        }
        if u.side == .ally {
            if isMelee(u) {
                let before = t.hp + t.shield
                hurt(t, dmg, from: u, chain: 0)
                if t.hp + t.shield != before { FightSound.play(.land, voice(u)) }
                if let b = Self.blows[u.spec.id], t.hp + t.shield != before {       // a blow that misses leaves no mark
                    // On a tall boss the mark stays as high as the weapon reaches.
                    sheetFx("fx_atk_" + u.spec.id + "_hit", size: CGSize(width: b.size, height: b.size),
                            at: CGPoint(x: t.x - t.front * b.front, y: t.y + min(t.spec.top * 0.5, u.spec.top * 0.6)),
                            z: t.node.zPosition + 0.5, duration: 0.25, anchor: b.anchor)
                }
                if u.spec.id == "innkeeper" { keeperHitFx(row: 0, at: t) }
            } else {
                fly(UIColor(red: 1, green: 0.88, blue: 0.6, alpha: 1)) { [weak self] in
                    guard let self, t.alive else { return }
                    if let m = Self.muzzles[u.spec.id] {
                        self.sheetFx("fx_atk_" + u.spec.id + "_hit", size: CGSize(width: m.hit, height: m.hit), at: CGPoint(x: t.x - 14, y: t.y + t.spec.top * 0.5),
                                     z: t.node.zPosition + 0.5, duration: 0.25)
                    }
                    let before = t.hp + t.shield
                    self.hurt(t, dmg, from: u, chain: 0)
                    if t.hp + t.shield != before { FightSound.play(.land, self.voice(u)) }
                    if u.spec.id == "innkeeper" { self.keeperHitFx(row: u.row, at: t) }
                }
            }
            return
        }
        switch u.spec.base {
        case "slime_mage":
            fly(UIColor(red: 0.5, green: 0.9, blue: 0.6, alpha: 1)) { [weak self] in
                guard let self, t.alive else { return }
                self.hurt(t, dmg, from: u, chain: 0)
            }
        default:
            hurt(t, dmg, from: u, chain: 0)
        }
    }

    private func hurt(_ u: Unit, _ amount: CGFloat, from: Unit?, chain: Int, color: UIColor = .white) {
        guard u.alive else { return }
        if u.immuneUntil > clock { if clock - u.wordAt > 0.6 { pop("무적", at: u, .gray) }; return }
        if u.side == .foe, let a = from, a.side == .ally, foes.contains(where: { $0.alive && $0.phase2 && $0.spec.id == "abyss_being" }), Int.random(in: 0..<5) == 0 { pop("빗나감", at: u, .gray); return }   // 심연 2페이즈 암전
        if u.side == .ally, let atk = from, atk.side == .foe, tryDodge(u, attacker: atk) { return }
        var amount = amount
        if u.side == .ally {
            if rules.contains("cc_revenge") { amount *= 1.05; if clock >= u.revengeAt { u.revengeAt = clock + 2; u.nextBonus = min(1.6, u.nextBonus * 1.25) } }
            if u.guardUntil > clock { amount *= 0.75 }      // 목욕탕지기 스킬
            if u.softUntil > clock { amount *= 0.85 }       // cc_aftercare
            if from?.side == .foe, clock - u.hitManaAt >= SkillBook.hitGate { u.hitManaAt = clock; gain(u, SkillBook.manaPerHit) }
            if rules.contains("x_curfew"), clock > 60 { amount *= 1.2 }   // 통금: past 60s damage taken +20%
            if rules.contains("k_front"), u.row == 0 { amount *= 0.9 }     // 앞줄 문패
            if rules.contains("c_scarf"), !u.scarfed, from?.side == .foe { u.scarfed = true; amount *= 0.4; pop("털목도리", at: u, .white) }
            if rules.contains("k_thread"), !sharing, let mate = partners(of: u).first(where: { $0.alive }) {          // 엉킨 실타래
                let part = amount * 0.2; amount -= part; sharing = true; hurt(mate, part, from: nil, chain: 9); sharing = false
            }
        }
        if u.side == .foe, rules.contains("k_candle"), from?.side == .ally, !foes.contains(where: { $0.alive && $0.hp > u.hp }) { amount *= 1.15 }      // 은촛대
        if u.side == .foe, u.markUntil > clock { amount *= rules.contains("gc_librarian") ? 1.35 : 1.25 }         // 사서·안내인: marked foes
        var left = amount
        if u.shield > 0 {
            let soak = min(u.shield, left); u.shield -= soak; left -= soak
            if soak > 0, u.shield > 0 { glint(u) }
            if u.side == .ally {
                hope("tailor", soak)
                if u.spec.id == "potter" { hope("potter", soak); if u.shield <= 0 { tonight.potBroke = true } }
                if rules.contains("sc_gate"), let atk = from, atk.side == .foe, atk.alive { hurt(atk, 5 * damageBonus, from: nil, chain: 9, color: .cyan) }
            }
            if u.shield <= 0 && u.side == .ally { shieldBroke(u) }
        }
        u.hp -= left
        if u.side == .ally {
            if u.spec.id == "giant" { hope("giant", left); if from?.side == .foe { tonight.giantHits += 1 } }
            tonight.lowest = min(tonight.lowest, u.hp / u.maxHp)
            if u.hp < u.maxHp * 0.5 { u.wasLow = true }
        }
        if u.side == .ally, u.hp <= 0 {
            if rules.contains("cc_grit"), !u.gritUsed { u.gritUsed = true; u.hp = 1; pop("버텼다", at: u, .white) }
            else if !caught, u.spec.id != "cook", let c = ally("cook"), c.grown {      // 요리사 인연: once per fight
                caught = true; u.hp = u.maxHp * 0.15; pop("한 숟갈만 더", at: u, .green)
                bodyFx("fx_cook_meal", CGSize(width: 56, height: 56), on: u, yFrac: 0.8); FightSound.play(.burst, "cook")
            }
        }
        if u.side == .ally, rules.contains("sc_table"), !u.tableUsed, u.hp > 0, u.hp <= u.maxHp * 0.3 {      // 넉넉한 밥상
            u.tableUsed = true; restore(u, u.maxHp * 0.15, from: nil); synFx("meal", at: u, name: InnTheme.warm.name)
        }
        if u.side == .ally, !u.cried, u.hp > 0, u.hp < u.maxHp * 0.3 { u.cried = true; talk(u, "fight.low", chance: 0.5) }
        pop("\(Int(amount.rounded()))", at: u, color)
        if u.side == .ally { FightSound.play(.ouch, u.spec.id) }
        InnHaptic.fire(u.side == .ally ? .hitAlly : .hitFoe)
        u.sprite.run(.sequence([.colorize(with: .white, colorBlendFactor: 0.8, duration: 0.04), .colorize(with: u.restColor, colorBlendFactor: u.restBlend, duration: 0.1)]))
        if from != nil, u.hp > 0, !u.spec.isBoss {      // small recoil
            u.sprite.run(.sequence([.moveTo(x: u.side == .foe ? 5 : -5, duration: 0.04), .moveTo(x: 0, duration: 0.12)]), withKey: "recoil")
        }
        if u.hp <= 0 { die(u, by: from) }
        else if u.side == .foe, u.spec.id == "dawn_guardian" {
            if !u.phase2, u.hp <= u.maxHp * 0.66 { enterPhase2(u) }
            else if u.phase2, !u.phase3, u.hp <= u.maxHp * 0.33 { enterPhase3(u) }
        }
        else if u.side == .foe, u.spec.isBoss, !u.phase2, u.hp <= u.maxHp * 0.5 { enterPhase2(u) }
        else if u.busy <= 0, u.tell == nil { u.busy = 0.18; setPose(u, "hit") }
    }

    /// Phase change (docs/38 §5): 1.5 s invulnerable. The running warning goes, then the new pose and the title, then the note under the boss bar.
    private func enterPhase2(_ u: Unit) {
        let dawn = u.spec.id == "dawn_guardian"
        u.phase2 = true; startPhase(u)
        phaseShow(u, pose: u.spec.id == "abyss_being" ? "darkness" : "phase2", title: dawn ? "동료 봉인" : u.spec.name + " 분노!")
        switch u.spec.id {
        case "slime_king":      // 분열: 작은 슬라임 2마리
            u.node.removeAction(forKey: "phase"); banner(u.spec.name + " 분노!")
            playMove(u, "split"); pop("분열!", at: u, .cyan)
            // The body comes apart on the last cut (8 fps); he is immune for 1.5 s, so the fight cannot end before they appear.
            u.node.run(.sequence([.wait(forDuration: 0.4), .run { [weak self, weak u] in
                guard let self, let u, u.alive else { return }
                for _ in 0..<2 { self.spawnMinion("slime", hpScale: 0.6) }
            }]))
        case "wolf_alpha":      // 하울링: 졸개 공격 속도 +30% (8초)
            u.howlUntil = clock + 8
            u.node.run(.sequence([.wait(forDuration: 0.9), .run { [weak self, weak u] in if let u { self?.playMove(u, "howl") } }]))
        case "orc_chief": u.bossT = min(u.bossT, 3)
        case "skeleton_captain": spawnMinion("skeleton", hpScale: 0.4)
        case "clock_keeper":    // winds itself up: 시간 정지 comes more often from now on
            u.node.run(.sequence([.wait(forDuration: 1.1), .run { [weak self, weak u] in if let u, u.tell == nil { self?.playMove(u, "wind") } }]))
        case "dawn_guardian": u.bossT = 3
        default: break
        }
        if !dawn { u.sprite.run(.sequence([.colorize(with: .red, colorBlendFactor: 0.6, duration: 0.2), .colorize(with: u.restColor, colorBlendFactor: u.restBlend, duration: 0.6)])) }
    }

    /// 새벽 문 수호자 3페이즈: 새벽 재촉 — 모든 공격이 빨라진다(update의 cdm). The door stands half open and light falls in.
    private func enterPhase3(_ u: Unit) {
        u.phase3 = true; startPhase(u)
        phaseShow(u, pose: "phase3", title: "새벽 재촉")
        dawnLit = true
        InnSound.lastPhase = true; InnSound.music(.boss)
        world.children.filter { $0.zPosition < -5 }.forEach { $0.removeFromParent() }
        drawGround()
        if !reduceMotion, let light = world.childNode(withName: "*/dawn") {
            light.xScale = 0.02
            light.run(.sequence([.wait(forDuration: 0.5), .scaleX(to: 1, duration: 0.7)]))
        }
        say("haste")
    }

    private func startPhase(_ u: Unit) {
        clearWarning(u); u.queue = []; u.turn = 0
        u.immuneUntil = clock + 1.5; u.busy = 1.5; u.pending = nil
        if rules.contains("k_knob") { for a in allies where a.alive { ward(a, a.maxHp * 0.1); gain(a, 20) }; notice("k_knob", "튼튼한 문고리 · 전원 방벽") }
        shake(8); FightSound.cue("boss_" + u.spec.id, volume: 0.85, major: true); InnHaptic.fire(.phase)
    }
    private func phaseShow(_ u: Unit, pose: String, title: String) {
        let dawn = u.spec.id == "dawn_guardian"
        u.node.run(.sequence([.wait(forDuration: 0.2), .run { [weak self, weak u] in
            guard let self, let u else { return }
            self.playMove(u, pose)
            if !dawn { self.banner(title) }
        }, .wait(forDuration: 0.4), .run { [weak self] in if dawn { self?.banner(title) } }]), withKey: "phase")
    }

    /// Shards or needles fly from a broken ward to the nearest foes.
    private func needleBurst(from u: Unit, name: String, count: Int, dmg: CGFloat, color: UIColor, stunFor: TimeInterval = 0) {
        pop(name, at: u, color)
        let near = foes.filter { $0.alive }.sorted { dist($0.spot, u.spot) < dist($1.spot, u.spot) }
        for f in near.prefix(count) {
            let n = SKShapeNode(rectOf: CGSize(width: 10, height: 2))
            n.fillColor = color; n.strokeColor = .clear; n.position = CGPoint(x: u.x, y: u.y + 40); n.zPosition = 500
            world.addChild(n)
            let fly = SKAction.move(to: CGPoint(x: f.x, y: f.y + 30), duration: 0.18)
            n.run(.sequence([fly, .removeFromParent()])) { [weak self] in
                if stunFor > 0, f.alive { self?.stun(f, stunFor) }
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
        let s = u.spec.height / u.spec.frame.height * u.node.xScale
        return CGPoint(x: u.x + (cutX - footX) * s, y: u.y + (footY - cutY) * s)
    }
    private func keeperPoint(_ u: Unit, x: CGFloat, y: CGFloat) -> CGPoint { cutPoint(u, cutX: x, cutY: y, footX: 146.5, footY: 285) }

    /// Lumière: key sweep follows the upward swing, lantern gathers light at the wick.
    /// With a target the key swings where the lunge ends, in front of the foe.
    private func keeperStartFx(_ u: Unit, toward t: Unit? = nil) {
        if u.row == 0 {
            var p = keeperPoint(u, x: 245, y: 90)
            if let t {
                let g = ground(u)      // the dash has been set: this is its end
                p.x += g.x - u.x; p.y += g.y - u.y; _ = t
            }
            let z = t == nil ? u.node.zPosition + 0.5 : 300.5 - ground(u).y
            run(.sequence([.wait(forDuration: t == nil ? 0 : Self.contact - 0.1), .run { [weak self] in
                self?.sheetFx("fx_keeper_key_sweep", size: CGSize(width: 96, height: 80), at: p, z: z, duration: 0.18)
            }]))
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
    private func bodyFx(_ name: String, _ size: CGSize, on u: Unit, yFrac: CGFloat = 0.5, duration: TimeInterval = 0.32) {
        sheetFx(name, size: size, at: CGPoint(x: u.x, y: u.y + u.spec.top * yFrac), z: u.node.zPosition + 0.5, duration: duration)
    }
    private func footFx(_ name: String, _ size: CGSize, on u: Unit, duration: TimeInterval = 0.32) {
        sheetFx(name, size: size, at: CGPoint(x: u.x, y: u.y), z: u.node.zPosition - 0.5, duration: duration, anchor: CGPoint(x: 0.5, y: 0.3))
    }

    /// The guest's own mark (assets/fx): shown on the caster until every skill has its own cut (docs/32 G-31).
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
        sheetFx(name, size: size, at: CGPoint(x: t.x, y: t.y + t.spec.top * 0.45), z: t.node.zPosition + 0.5, duration: 0.35)
    }

    /// Basic blows (docs/battle-preview/REMAINING_ATTACKS_HANDOFF.md): size of the hit, how far in front of the foe's middle it lands, contact point of the sheet.
    private static let blows: [String: (size: CGFloat, front: CGFloat, anchor: CGPoint)] = [
        "tailor": (45, 0.5, CGPoint(x: 40.0 / 64, y: 1 - 26.0 / 64)), "swordsman": (46, 0.25, CGPoint(x: 0.5, y: 0.5)),
        "potter": (48, 0.5, CGPoint(x: 0.5, y: 0.5)), "giant": (54, 0.5, CGPoint(x: 0.5, y: 0.5)),
        "cook": (45, 0.5, CGPoint(x: 0.5, y: 0.5)), "bathkeeper": (47, 0.5, CGPoint(x: 0.5, y: 0.5)),
    ]

    /// Basic shots (docs/battle-preview/RANGED_ATTACKS_HANDOFF.md): where they leave the attack cut, size of the shot and of its hit.
    private static let muzzles: [String: (x: CGFloat, y: CGFloat, size: CGSize, hit: CGFloat)] = [
        "dragon": (365, 77, CGSize(width: 37, height: 19), 33),
        "librarian": (329, 127, CGSize(width: 42, height: 22), 37), "clockmaker": (326, 142, CGSize(width: 37, height: 22), 37),
        "bard": (305, 234, CGSize(width: 39, height: 22), 37), "courier": (307, 112, CGSize(width: 42, height: 22), 37),
        "rabbit": (333, 204, CGSize(width: 39, height: 22), 37), "guide": (442, 135, CGSize(width: 40, height: 22), 37),
        "ferryman": (333, 408, CGSize(width: 43, height: 22), 37),
    ]

    // 재단사 and 용 (docs/battle-preview/SKILL_SAMPLES_HANDOFF.md). The wind-up is drawn first; ward and damage come on the hit cut.
    private static let sewPose: TimeInterval = 0.1, sewLead: TimeInterval = 0.35         // needle up / ward is given
    private static let inhale: TimeInterval = 0.22, breathLead: TimeInterval = 0.5       // flame starts / damage

    /// Cut shown at `t` seconds of these two skills; nil = over.
    private static func skillCut(_ id: String, _ t: TimeInterval) -> String? {
        if id == "tailor" { return t < 0.05 ? "b_tailor_attack_0" : t < sewPose ? "b_tailor_attack_1" : t < sewLead + 0.05 ? "b_tailor_ward_2" : t < 0.55 ? "b_tailor_attack_3" : nil }
        return t < inhale / 2 ? "b_dragon_attack_0" : t < inhale ? "b_dragon_attack_1" : t < 0.7 ? "b_dragon_breath_2" : t < 0.82 ? "b_dragon_attack_3" : nil
    }

    /// Gold thread from the needle tip to just below the waist, behind the party.
    private func tailorThreadFx(from u: Unit, to a: Unit) {
        guard !reduceMotion, u.alive, a.alive else { return }
        let tip = cutPoint(u, cutX: 311, cutY: 100, footX: 177, footY: 280)
        let end = CGPoint(x: a.x, y: a.y + a.spec.top * 0.25)
        sheetFx("fx_skill_tailor", size: CGSize(width: max(24, hypot(end.x - tip.x, end.y - tip.y)), height: 16), at: tip, z: 60, duration: Self.sewLead - Self.sewPose,
                anchor: CGPoint(x: 0, y: 0.5), rotation: atan2(end.y - tip.y, end.x - tip.x))
    }

    /// Stitched ring at the feet: made in 0.57 s, then its last cut stays while the ward holds.
    private func sew(on a: Unit) {
        a.stitch?.removeFromParent()
        let cuts = sheetCuts("fx_skill_tailor_ward")
        guard cuts.count == 6 else { return }
        let s = SKSpriteNode(texture: cuts[reduceMotion ? 4 : 0], size: CGSize(width: 60, height: 52))
        s.anchorPoint = CGPoint(x: 0.5, y: 1 - 66.0 / 80)
        s.position = CGPoint(x: a.x, y: a.y); s.zPosition = a.node.zPosition + 0.4
        world.addChild(s); a.stitch = s
        if !reduceMotion { s.run(.animate(with: cuts, timePerFrame: 0.57 / 6, resize: false, restore: false)) }
    }

    /// The cloth lights up once when it takes a blow.
    private func glint(_ u: Unit) {
        guard let s = u.stitch, let t = s.texture else { return }
        let light = SKSpriteNode(texture: t, size: s.size)
        light.anchorPoint = s.anchorPoint; light.blendMode = .add; light.zPosition = 0.05; light.alpha = 0.7
        s.addChild(light); light.run(.sequence([.fadeOut(withDuration: 0.18), .removeFromParent()]))
    }

    /// Sparks gather at the mouth, then a low flame runs behind the party to the foes. Its first 43 pt are drawn again over the arm.
    private func dragonBreathFx(_ u: Unit, to live: [Unit]) {
        guard !reduceMotion, let far = live.max(by: { $0.home.x < $1.home.x }) else { return }
        let foot = CGPoint(x: 235.5, y: 461)
        for (i, m) in [CGPoint(x: 326, y: 156), CGPoint(x: 293, y: 132)].enumerated() {
            let cuts = Array(sheetCuts("fx_skill_dragon_inhale").dropFirst(i * 3).prefix(3))
            guard cuts.count == 3 else { return }
            let s = SKSpriteNode(texture: cuts[0], size: CGSize(width: 32, height: 32))
            s.position = cutPoint(u, cutX: m.x, cutY: m.y, footX: foot.x, footY: foot.y); s.zPosition = u.node.zPosition + 0.5; s.isHidden = true
            world.addChild(s)
            s.run(.sequence([.wait(forDuration: Self.inhale / 2 * Double(i)), .unhide(), .animate(with: cuts, timePerFrame: Self.inhale / 6), .removeFromParent()]))
        }
        let y = live.map { $0.home.y + $0.spec.top * 0.4 }.reduce(0, +) / CGFloat(live.count)
        run(.sequence([.wait(forDuration: Self.inhale), .run { [weak self] in
            guard let self, self.phase == .fight, u.alive else { return }
            let mouth = self.cutPoint(u, cutX: 237, cutY: 146, footX: foot.x, footY: foot.y)
            let d = CGPoint(x: far.home.x - mouth.x, y: y - mouth.y), span = hypot(d.x, d.y) + 10, turn = atan2(d.y, d.x)
            self.sheetFx("fx_skill_dragon", size: CGSize(width: span, height: 58), at: mouth, z: 60, duration: 0.59, anchor: CGPoint(x: 0.02, y: 1 - 31.0 / 64), rotation: turn)
            guard let sheet = InnArt.image("fx_skill_dragon")?.cgImage else { return }
            let cell = sheet.width / 6, part = min(cell, Int(CGFloat(cell) * (0.02 + 43 / span)))
            let head = (0..<6).compactMap { InnArt.texture("fx_skill_dragon", crop: CGRect(x: $0 * cell, y: 0, width: part, height: sheet.height)) }
            guard head.count == 6 else { return }
            let w = span * CGFloat(part) / CGFloat(cell), s = SKSpriteNode(texture: head[0], size: CGSize(width: w, height: 58))
            s.anchorPoint = CGPoint(x: 0.02 * span / w, y: 1 - 31.0 / 64); s.position = mouth; s.zRotation = turn; s.zPosition = u.node.zPosition + 0.5
            self.world.addChild(s)
            s.run(.sequence([.animate(with: head, timePerFrame: 0.59 / 6, resize: false, restore: false), .removeFromParent()]))
        }]))
    }

    private func dragonHitFx(on f: Unit) {
        sheetFx("fx_skill_dragon_hit", size: CGSize(width: 77, height: 74), at: CGPoint(x: f.x - 4, y: f.y + f.spec.top * 0.42), z: f.node.zPosition + 0.6, duration: 0.44,
                anchor: CGPoint(x: 37.0 / 80, y: 0.5))
    }

    /// Embers stay on a burning foe until the burn ends (2nd cut held under 동작 줄이기).
    private func dragonEmbers(on f: Unit) {
        f.embers?.removeFromParent(); f.embers = nil
        let cuts = sheetCuts("fx_skill_dragon_embers")
        guard cuts.count == 6 else { return }
        let s = SKSpriteNode(texture: cuts[reduceMotion ? 2 : 0], size: CGSize(width: 55, height: 44))
        s.anchorPoint = CGPoint(x: 0.5, y: 0.22)
        s.position = CGPoint(x: f.x, y: f.y); s.zPosition = f.node.zPosition + 0.5
        s.isHidden = true; s.run(.sequence([.wait(forDuration: 0.12), .unhide()]))
        world.addChild(s)
        if !reduceMotion { s.run(.repeatForever(.animate(with: cuts, timePerFrame: 0.42 / 6, resize: false, restore: false))) }
        f.embers = s
    }

    // MARK: synergy fx (assets/fx/synergy.md: 6 cuts of 128px, 75ms each, drawn behind HP bars)
    private func synFx(_ id: String, at u: Unit, name: String) {
        flash(name); FightSound.cue("synergy", volume: 0.5, gap: 1.2)
        guard let sheet = InnArt.image("fx_synergy_" + id)?.cgImage else { return }
        let n = max(1, sheet.width / 128)
        let cuts = (0..<n).compactMap { InnArt.texture("fx_synergy_" + id, crop: CGRect(x: $0 * 128, y: 0, width: 128, height: sheet.height)) }
        guard let first = cuts.first else { return }
        let s = SKSpriteNode(texture: first, size: CGSize(width: 144, height: 144))      // 1.5x for readability
        s.position = CGPoint(x: u.x, y: u.y + u.spec.top * 0.45)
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
        run(.sequence([.wait(forDuration: 0.8), .run { [weak self] in self?.litSynergies.remove(name) }]), withKey: "lit_" + name)
        for l in links where l.name == name {
            l.node.run(.sequence([.fadeAlpha(to: 1, duration: 0.1), .wait(forDuration: 0.5), .fadeAlpha(to: 0.25, duration: 0.4)]), withKey: "glow")
        }
    }

    // MARK: synergy helpers
    private func shieldBroke(_ u: Unit) {
        u.shieldBrokeUntil = clock + 1.2; FightSound.cue("ward_break", volume: 0.5)
        if let s = u.stitch {                       // only a ward that 재단사 sewed comes apart in threads
            s.removeFromParent(); u.stitch = nil
            sheetFx("fx_skill_tailor_break", size: CGSize(width: 34, height: 34), at: CGPoint(x: u.x, y: u.y + u.spec.top * 0.25), z: u.node.zPosition + 0.5, duration: 0.44)
        }
        if u.spec.id == "potter", u.grown { gain(u, 40); bondMotif(u) }       // 도공 인연
        if has(.wall, 3) {
            synFx("shard", at: u, name: InnTheme.wall.name)
            needleBurst(from: u, name: "파편!", count: 2, dmg: 12 * damageBonus, color: UIColor(red: 0.85, green: 0.6, blue: 0.4, alpha: 1))
        }
        if rules.contains("sc_needle") { synFx("needle", at: u, name: InnTheme.wall.name); needleBurst(from: u, name: "바늘!", count: 3, dmg: 10 * damageBonus, color: .cyan, stunFor: 0.5) }
    }

    /// 토끼 스킬 leaves sure dodges. Returns true when the hit is avoided.
    private func tryDodge(_ u: Unit, attacker: Unit) -> Bool {
        guard u.dodges > 0 else { return false }
        u.dodges -= 1
        if u.spec.id == "rabbit" { tonight.dodged += 1 }
        pop("회피", at: u, .white); FightSound.cue("dodge", volume: 0.5, gap: 0.2); footFx("fx_rabbit_step", CGSize(width: 48, height: 40), on: u)
        return true
    }

    private func onFoeDown(_ u: Unit, by: Unit?) {
        kills += 1
        if let k = by, k.side == .ally { lastKiller = k.spec.id }
        if firstKiller == nil, let k = by, k.side == .ally { firstKiller = k; if rules.contains("k_first") { pop("첫 손님", at: k, .yellow) } }
        if rules.contains("x_blood") { for a in allies where a.alive { restore(a, a.maxHp * 0.03, from: nil) } }   // 붉은 계약
        if by?.spec.id == "swordsman", !foes.contains(where: { $0.alive }) { fulfil("swordsman") }
        if u.focusUntil > clock {
            if let g = ally("guide"), g.grown { for a in allies where a.alive { gain(a, 15) }; bondMotif(g); pop("마나 +15", at: g, .systemBlue) }
        }
        if let k = by, k.side == .ally {
            if rules.contains("cc_relay"), let near = allies.filter({ $0.alive }).min(by: { dist($0.spot, k.spot) < dist($1.spot, k.spot) }) { near.relayReady = true; pop("이어달리기", at: near, .yellow) }
        }
        if rules.contains("sc_fire"), u.burn > 0, let f = foes.filter({ $0.alive && $0 !== u }).min(by: { dist($0.spot, u.spot) < dist($1.spot, u.spot) }) {
            f.burn = max(f.burn, 3); f.burnTick = 1; pop("옮겨붙음", at: f, .orange)   // 옮겨붙는 불
        }
        if has(.ember, 3), u.burn > 0 {                        // 불씨 3: a burning foe bursts
            chainN += 1; chainText = "연쇄 ×\(chainN)"
            pop("폭발!", at: u, .orange); synFx("blaze", at: u, name: InnTheme.ember.name)
            FightSound.play(.land, "dragon")
            let origin = u.spot
            for f in foes where f.alive && f !== u && dist(f.spot, origin) <= 150 {
                hurt(f, 45 * damageBonus, from: nil, chain: 9, color: .orange)
                if f.alive { ignite(f, 3) }
            }
            run(.sequence([.wait(forDuration: 1.2), .run { [weak self] in self?.chainText = ""; self?.chainN = 0 }]), withKey: "chainText")
        }
    }

    private func onAllyDown(_ u: Unit) {
        fallen += 1
        talk(allies.filter { $0.alive }.randomElement(), "fight.down", chance: 0.9)
        if rules.contains("k_quilt") { for m in allies where m.alive { ward(m, m.maxHp * 0.2) } }
        if rules.contains("cu_lastcall") { for m in allies where m.alive { gain(m, m.manaMax) }; banner("마지막 주문!") }
    }

    private func die(_ u: Unit, by: Unit? = nil) {
        if u.spec.id == "dawn_guardian" { for a in allies where a.sealedBy === u { a.busy = 0; a.sealedBy = nil; thaw(a) } }   // 보스가 쓰러지면 봉인 해제
        clearWarning(u); u.queue = []; u.lock?.removeFromParent(); u.lock = nil
        u.alive = false; u.pending = nil; u.mana = 0
        u.embers?.removeFromParent(); u.embers = nil; u.stitch?.removeFromParent(); u.stitch = nil
        if u.side == .foe { onFoeDown(u, by: by) } else { onAllyDown(u) }
        u.overhead?.isHidden = true; u.swingAt = nil; u.dashTo = nil; u.shadow?.position.y = 0      // falls where it stands
        setPose(u, "down")
        u.node.zPosition = 0
        if u.side == .foe { FightSound.play(.down, u.spec.id) } else { FightSound.cue("fallen", volume: 0.75, gap: 0.2, major: true) }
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
        if u.tell != nil {                                     // wound up: the second cut is held until the move lands
            u.sprite.texture = list[min(Int(u.poseTime * 6), 1, list.count - 1)]
            return
        }
        if !Self.basicPoses.contains(u.pose) {
            let i = min(Int(u.poseTime * 8), list.count - 1)
            u.sprite.texture = list[i]
            if u.poseTime > Double(list.count) / 8 + 0.3 { u.pose = "idle" }
            return
        }
        let isAttack = u.pose.hasPrefix("attack")
        if isAttack, u.special {
            if let cut = Self.skillCut(u.spec.id, u.poseTime) { u.sprite.texture = InnArt.texture(cut) ?? u.sprite.texture } else { u.pose = "idle"; u.special = false }
            return
        }
        let fps: Double = isAttack ? 12 : u.pose == "walk" && u.dashTo != nil ? 14 : (u.pose == "down" ? 7 : (u.pose == "hit" ? 10 : 5))
        var i = Int(u.poseTime * fps)
        i = (u.pose == "down" || isAttack || u.pose == "hit") ? min(i, list.count - 1) : i % list.count
        if isAttack, i == 2, u.busy <= 0.34, u.spec.id == "librarian" || u.spec.id == "bard" { i = 1 }      // that cut has the shot painted in
        u.sprite.texture = list[i]
        if isAttack && u.poseTime > 0.34 { u.pose = "idle" }
        if u.pose == "hit" && u.poseTime > 0.2 { u.pose = "idle" }
    }

    private func pop(_ text: String, at u: Unit, _ color: UIColor) {
        let l = SKLabelNode(text: text)
        l.fontName = "AvenirNext-Bold"; l.fontSize = 13; l.fontColor = color
        // Numbers may overlap a little, words may not: a word that follows another within 0.35 s starts one line higher.
        let number = text.first.map { $0.isNumber || $0 == "+" } ?? true
        if !number { u.wordStep = clock - u.wordAt < 0.35 ? (u.wordStep + 1) % 4 : 0; u.wordAt = clock }
        // It rises 26 and must stay under the night title and the boss bar: over tall units the lines go down instead of up.
        let top = u.y + u.spec.top + 18, limit = size.height - 94, step = number ? 0 : CGFloat(u.wordStep) * 17
        l.position = CGPoint(x: u.x + (number ? CGFloat.random(in: -8...8) : 0), y: top + 51 <= limit ? top + step : min(top, limit) - step)
        l.zPosition = 900; world.addChild(l)
        l.run(.sequence([.group([.moveBy(x: 0, y: 26, duration: 0.7), .fadeOut(withDuration: 0.7)]), .removeFromParent()]))
    }

    // MARK: announcements. Two lines that never meet: the centre (bosses, elites, wishes, result) and the top left (small items).
    // One text at a time on each line, the next one waits.
    private struct News { let text: String, icon: String? }
    private var showing: [Bool: SKNode] = [:], waiting: [Bool: [News]] = [:]       // key: true = small item

    private func banner(_ text: String) { announce(News(text: text, icon: nil), item: false) }
    private func notice(_ relic: String, _ text: String) { announce(News(text: text, icon: "relic_" + relic), item: true); FightSound.cue("item", volume: 0.45) }

    private func announce(_ news: News, item: Bool) {
        guard showing[item] != nil else { show(news, item: item); return }
        var line = waiting[item] ?? []
        if line.last?.text != news.text, line.count < 4 { line.append(news) }
        waiting[item] = line
    }

    private func show(_ news: News, item: Bool) {
        let holder = SKNode(), l = SKLabelNode(text: news.text)
        l.fontName = "AvenirNext-Heavy"; l.fontSize = item ? 14 : 26; l.fontColor = UIColor(red: 0.95, green: 0.8, blue: 0.6, alpha: 1)
        if item {
            l.horizontalAlignmentMode = .left; l.verticalAlignmentMode = .center
            if let icon = news.icon, let art = InnArt.texture(icon) {
                let s = SKSpriteNode(texture: art, size: CGSize(width: 22, height: 22))
                s.position.x = 11; holder.addChild(s); l.position.x = 28
            }
            holder.position = CGPoint(x: max(16, (view?.safeAreaInsets.left ?? 0) + 10), y: size.height - 96)      // below night, Lumière and chain lines
        } else {
            holder.position = CGPoint(x: size.width / 2, y: size.height * 0.68)
        }
        holder.addChild(l); holder.zPosition = 1000; holder.alpha = 0
        world.addChild(holder); showing[item] = holder
        let hold = (waiting[item] ?? []).isEmpty ? 1.1 : 0.7
        let next = SKAction.run { [weak self, weak holder] in
            guard let self, let holder, self.showing[item] === holder else { return }
            self.showing[item] = nil
            guard var line = self.waiting[item], !line.isEmpty else { return }
            let news = line.removeFirst()
            self.waiting[item] = line
            self.show(news, item: item)
        }
        holder.run(.sequence([.fadeIn(withDuration: 0.25), .wait(forDuration: hold), .fadeOut(withDuration: 0.4), next, .removeFromParent()]))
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
