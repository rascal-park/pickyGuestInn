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
        /// 보스 판별 한 곳: 슬라임킹 + 방 보스 14종(= 모두 `of: slime_king`)과 id가 같을 때만 true. 소환 졸개·정예는 false.
        var isBoss: Bool { base == "slime_king" }
    }

    // MARK: data (docs/game/14_BATTLE_RULES_DRAFT.md)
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
    /// Allies: more guests for a full party. Foes: area monsters before their own art exists (docs/game/10_AREAS.md).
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
        // Rooms (docs/game/10): 3 ordinary monsters per room + 1 room boss. Placeholder art = slime sheets, tinted, until GPT delivers the real sheets.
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
        // Fourth monster of each room (art-src/monster-75). It stands where the second one of a pair stood, with the numbers of that one, so a night is as hard as before.
        add(variant("slime_honey", "꿀 슬라임", of: "slime_warrior", hp: 0.75, atk: 0.8, cd: 1.2, speed: 0.7))
        add(variant("coffin_keeper", "관지기", of: "slime_warrior", hp: 1.3, atk: 0.95, cd: 1.2, speed: 0.8))
        add(variant("ant_honey", "꿀단지개미", of: "slime", hp: 0.95, atk: 1.0, cd: 0.85, speed: 1.0))
        add(variant("boar", "가시멧돼지", of: "slime_warrior", hp: 1.0, atk: 1.1, cd: 0.9, speed: 1.7))
        add(variant("mushroom_shaman", "포자 무당", of: "slime_mage", hp: 1.1, atk: 1.1, cd: 1.0))
        add(variant("orc_drummer", "북치기 오크", of: "slime_warrior", hp: 1.3, atk: 1.15, cd: 1.1, speed: 0.8))
        add(variant("egg_keeper", "용알지기", of: "slime_mage", hp: 1.2, atk: 1.35, cd: 0.95, range: 1.1))
        add(variant("rope_crab", "밧줄잡이 게", of: "slime_warrior", hp: 1.2, atk: 1.2, cd: 1.0, speed: 1.0))
        add(variant("cuckoo", "뻐꾸기 상자", of: "slime_warrior", hp: 1.4, atk: 1.2, cd: 1.1, speed: 1.0))
        add(variant("name_eater", "이름 먹는 자", of: "slime_warrior", hp: 1.45, atk: 1.4, cd: 0.8, speed: 1.1))
        // Four new rooms: the numbers of the rooms of the same zone.
        add(variant("snowball", "눈덩이", of: "slime", hp: 1.55, atk: 1.35, cd: 0.95, speed: 1.3))
        add(variant("frost_fox", "서리 여우", of: "slime_warrior", hp: 1.35, atk: 1.3, cd: 0.85, speed: 1.6))
        add(variant("icicle_hunter", "고드름 사냥꾼", of: "slime_mage", hp: 1.2, atk: 1.4, cd: 0.95, range: 1.25))
        add(variant("ice_porter", "얼음 짐꾼", of: "slime_warrior", hp: 1.6, atk: 1.4, cd: 1.1, speed: 0.7))
        add(variant("puppet", "줄 인형", of: "slime", hp: 1.5, atk: 1.2, cd: 1.0, speed: 1.0))
        add(variant("jack_box", "광대 상자", of: "slime_warrior", hp: 1.35, atk: 1.2, cd: 1.1, speed: 1.0))
        add(variant("mask_dancer", "가면 무희", of: "slime_warrior", hp: 1.1, atk: 1.15, cd: 0.9, speed: 1.4))
        add(variant("candle_tech", "촛불 조명사", of: "slime_mage", hp: 1.1, atk: 1.25, cd: 1.0, range: 1.2))
        add(variant("bookworm", "책벌레", of: "slime", hp: 1.4, atk: 1.2, cd: 1.0, speed: 0.9))
        add(variant("biting_book", "물어뜯는 책", of: "slime_warrior", hp: 1.2, atk: 1.2, cd: 1.0, speed: 1.2))
        add(variant("ink_ghost", "잉크 유령", of: "slime_mage", hp: 1.1, atk: 1.3, cd: 1.0, range: 1.2))
        add(variant("paper_knight", "종이 기사", of: "slime_warrior", hp: 1.4, atk: 1.2, cd: 1.1, speed: 0.9))
        add(variant("quilt_ghost", "이불 귀신", of: "slime_warrior", hp: 1.05, atk: 1.05, cd: 1.0, speed: 0.8))
        add(variant("walking_bag", "걷는 가방", of: "slime", hp: 1.1, atk: 1.05, cd: 0.9, speed: 1.3))
        add(variant("lamp_servant", "등잔 시종", of: "slime_mage", hp: 0.9, atk: 1.1, cd: 0.9, range: 1.15))
        add(variant("chair_guard", "의자 문지기", of: "slime_warrior", hp: 1.2, atk: 1.0, cd: 1.15, speed: 0.7))
        // 새벽 문: softer blows than the abyss, so that the boss behind them is the harder part (docs/game/27).
        add(variant("key_soldier", "열쇠 병사", of: "slime_warrior", hp: 1.4, atk: 0.95, cd: 1.1, speed: 0.9))
        add(variant("lock_guard", "자물쇠 파수꾼", of: "slime_warrior", hp: 1.45, atk: 1.1, cd: 0.8, speed: 0.9))
        add(variant("door_plate", "문패 정령", of: "slime_mage", hp: 1.1, atk: 1, cd: 0.95, range: 1.2))
        add(variant("dead_lantern", "꺼진 등불지기", of: "slime_mage", hp: 1.3, atk: 1.2, cd: 0.9, range: 1.2))
        // Room bosses (docs/game/10, docs/game/09). `of: slime_king` keeps the boss flag and the slam move; HP and attack are those of the king
        // (scaled by JourneyState.guardScale); tempo, plain blow and moves are each boss's own (BossMoves.swift).
        let bosses: [(String, String, UIColor)] = [
            ("skeleton_captain", "해골 기사단장", bone), ("ant_queen", "여왕개미", rust), ("wolf_alpha", "우두머리 늑대", ash),
            ("mushroom_lord", "버섯 군주", moss), ("orc_chief", "오크 대장", clay), ("nol_captain", "놀 대장", tide),
            ("clock_keeper", "시계탑 관리자", brass), ("dragon_king", "용왕", ember), ("abyss_being", "심연의 존재", void_),
            ("frost_stag", "서리 사슴왕", UIColor(red: 0.7, green: 0.85, blue: 1, alpha: 1)), ("puppet_master", "인형 단장", rust),
            ("blank_archivist", "지워진 기록관", moss), ("empty_butler", "빈방의 집사", brass),
            ("dawn_guardian", "새벽 문 수호자", UIColor(red: 0.95, green: 0.85, blue: 0.6, alpha: 1))]
        for (id, name, tint) in bosses { add(variant(id, name, of: "slime_king", cd: BossMove.tempo(id), tint: tint)) }
        // guests (docs/game/16_FUTURE_GUESTS.md). Numbers are absolute (docs/game/03, tools/balance/design.json); `of` gives range and speed only; art = the guest's own sheet (assets/characters/<id>/frames.json).
        // frame = cut size, idleKey = idle character height in px. Screen height = 96 * h so a frame of any sheet scale matches the others.
        let g = { (id: String, name: String, of: String, hp: CGFloat, atk: CGFloat, cd: CGFloat, h: CGFloat, w: CGFloat, fh: CGFloat, idleKey: CGFloat, anchor: CGFloat) in
            let s = coreSpecs[of]!
            add(Spec(id: id, name: name, hp: hp, atk: atk, cooldown: Double(cd),
                     range: s.range, speed: s.speed, height: 96 * h * fh / idleKey, frame: CGSize(width: w, height: fh), anchorY: anchor,
                     counts: ["idle": 2, "walk": 4, "attack": 4, "hit": 2, "down": 4], ranged: s.ranged, base: id, tint: nil, art: id)) }
        g("clockmaker", "시계공", "witch", 76, 17, 1.4, 1, 425, 417, 396, 0.99)
        g("bard", "음유시인", "hunter", 78, 14.5, 1, 1, 455, 453, 438, 0.991)
        g("cook", "요리사", "tailor", 112, 9, 1.4, 1, 471, 420, 412, 0.99)
        g("swordsman", "검사", "tailor", 116, 13, 1.1, 1, 504, 461, 449, 0.991)
        g("librarian", "사서", "witch", 72, 20, 1.6, 1, 455, 428, 420, 0.991)
        g("potter", "도공", "tailor", 116, 5, 1.4, 1, 430, 416, 408, 0.99)
        g("courier", "배달부", "hunter", 70, 9.5, 0.7, 0.95, 439, 416, 408, 0.99)
        g("ferryman", "뱃사공", "hunter", 88, 11.5, 1.1, 1, 463, 478, 470, 0.992)
        g("giant", "거인", "tailor", 155, 7, 1.9, 1.2, 504, 492, 480, 0.992)
        g("bathkeeper", "목욕탕지기", "tailor", 100, 8, 1.4, 1, 460, 425, 410, 0.991)
        g("guide", "안내인", "hunter", 88, 12, 1.1, 1, 504, 431, 420, 0.991)
        g("rabbit", "토끼", "hunter", 80, 11, 0.9, 0.85, 388, 409, 401, 0.99)
        g("dragon", "용", "witch", 80, 20, 1.8, 1.05, 471, 465, 449, 0.991)
        // Monster sheets (assets/monsters, MonsterArt.table): own art replaces the tinted slime placeholders; behaviour stays `base`.
        for (id, e) in MonsterArt.table {
            guard let s = d[id] else { continue }
            var m = Spec(id: s.id, name: s.name, hp: s.hp, atk: s.atk, cooldown: s.cooldown, range: s.range, speed: s.speed,
                         height: e.size.height / e.dots, frame: e.size, anchorY: e.feet, counts: e.counts,
                         ranged: s.ranged, base: s.base, tint: nil, art: id)
            m.body = e.body
            d[id] = m
        }
        // Guests (assets/characters, GuestArt.table): the numbers stay as above; size, feet and cuts come from the art.
        for (id, e) in GuestArt.table {
            guard let s = d[id] else { continue }
            var g = Spec(id: s.id, name: s.name, hp: s.hp, atk: s.atk, cooldown: s.cooldown, range: s.range, speed: s.speed,
                         height: e.size.height / GuestArt.dots, frame: e.size, anchorY: e.feet, counts: e.counts,
                         ranged: s.ranged, base: s.base, tint: nil, art: s.art)
            g.body = e.body
            d[id] = g
        }
        return d
    }()

    final class Unit {
        let spec: Spec, side: Side, node = SKNode(), sprite = SKSpriteNode()
        var hp: CGFloat, maxHp: CGFloat, shield: CGFloat = 0, burn: TimeInterval = 0, burnTick: TimeInterval = 0
        var cd: TimeInterval, home: CGPoint, row = 0, attacks = 0, busy: TimeInterval = 0, alive = true
        var pending: (target: Unit, at: TimeInterval)?
        var wordAt: TimeInterval = -1, wordStep = 0          // last word shown over this unit (pop)
        var dodges = 0                       // attacks avoided for sure (토끼 스킬)
        // docs/game/03 mana skills
        var mana: CGFloat = 0, manaMax: CGFloat = 0, hitManaAt: TimeInterval = -9
        var tauntUntil: TimeInterval = 0, focusUntil: TimeInterval = 0, buffUntil: TimeInterval = 0
        var regenLeft = 0, regenAt: TimeInterval = 0, regenRate: CGFloat = 0     // 목욕탕지기: one tick per 0.5 s
        var mendedWave = -1                               // 방벽 4: the wave in which its ward came back
        var theme: InnTheme?, themes: [InnTheme] = []     // group of the skill / every group this unit belongs to (Lumière has two)
        var rang = false                                   // e_bell: the first skill of the night has been repeated
        var scarfed = false                                // c_scarf: the first hit of the night has been softened
        var elite: String?, eliteT: TimeInterval = 0       // red-door elite (docs/game/09 #1): ability id + its timer
        var strong = false                                 // 강화 몬스터 (docs/game/05 §1)
        /// Foes of the back row stand in the shade, so that the front row is read first.
        private var shaded: Bool { side == .foe && row != 0 && !spec.isBoss && !strong }
        var restColor: UIColor { spec.tint ?? (elite != nil ? .red : (shaded ? .black : .white)) }
        var restBlend: CGFloat { spec.tint != nil ? 0.4 : (elite != nil ? 0.3 : (shaded ? 0.32 : 0)) }
        var bossT: TimeInterval = BossMove.firstTurn, howlUntil: TimeInterval = 0   // time until the next boss move lands / howl (+30% attack speed)
        var tell: Tell?, queue: [BossMove] = [], turn = 0          // boss and elite moves (docs/game/08): the warning on the floor, moves that follow it, turns of this phase
        var lock: SKNode?                                          // 봉인: padlock and seconds over the head
        var lane = 0                                               // number in the wave: neighbours begin with different targets
        var venomLeft = 0, venomAt: TimeInterval = 0, venomHit: CGFloat = 0      // 포자: one tick per second
        var meltUntil: TimeInterval = 0, blindUntil: TimeInterval = 0           // 산성 침: takes 20% more / 연막탄: every other attack misses
        var leaping = false
        var phase3 = false, sealedBy: Unit?, lastSealed: Unit?   // 새벽 문 수호자 3페이즈(docs/game/09 §3)
        var phase2 = false, immuneUntil: TimeInterval = 0   // boss engine (docs/game/09): 50% HP → phase 2 with 1.5s invulnerability
        var hasteUntil: TimeInterval = 0     // 배달부: attack interval -30% until this time
        var markUntil: TimeInterval = 0      // 사서: marked foes take +25%
        var focusTarget: Unit?, focusN = 0                 // cc_focus
        var cried = false                                  // fight.low has been said
        var gritUsed = false                               // cc_grit: once per night
        var teaReady = false, stanceUsed = false, stanceUntil: TimeInterval = 0, lampUntil: TimeInterval = 0, mended = 0, periodAt: TimeInterval = -9      // docs/game/05 §2 cards
        weak var skilledBy: Unit?; var skilledAt: TimeInterval = -9      // 겹친 발자국
        var lunarUntil: TimeInterval = 0, tableUsed = false   // sc_lunar / sc_table
        var guardUntil: TimeInterval = 0, softUntil: TimeInterval = 0, grudge: CGFloat = 0   // 목욕탕지기 / cc_aftercare / cc_revenge
        var relayReady = false, openedWave = -1            // cc_relay / cc_opener
        var hoped = false                    // 작은 소원 reached: skill +30%
        var wishReady = false                // hoped since an earlier night: the 소원 scene counts tonight
        var grown = false                    // 소원 came true: skill +60%, the bond (인연) is open
        var wasLow = false, booked = false   // 소원 scenes: fell below half HP / already marked by 사서
        var shieldBrokeUntil: TimeInterval = 0   // HUD 상태 자리에 `방벽 파괴`를 잠깐 보이는 시각
        var nextBonus: CGFloat = 1           // next basic attack only (랜턴 스킬, cc_revenge)
        var pose = "", poseTime: TimeInterval = 0
        var special = false              // this attack plays the skill cut (tailor ward / dragon breath, frame 2)
        var auras: [String: FxNode] = [:]      // looping marks of the states that last (see `refreshAuras`)
        var dazedUntil: TimeInterval = 0, healedAt: TimeInterval = -9      // foes: stars over the head / last heal picture
        var charged = false                    // strength has been gathered for the next skill
        var trail: UIColor?, trailAt: TimeInterval = 0                      // after-images of a dash that is a skill
        var shadow: SKShapeNode?
        /// Everything drawn for this unit. It leaves the node (= its place in the line) during a melee attack.
        let body = SKNode()
        var overhead: Plate?                 // HP and mana over the head; bosses have the bar at the top
        var hotUntil: TimeInterval = 0       // mana has just gone up
        var readyAt: TimeInterval?           // full mana since: whoever waits longest casts first
        var big: SKLabelNode?, bigSum: CGFloat = 0, bigAt: TimeInterval = -9      // damage of one skill, added up
        var sewn = false                     // 재단사's ward: its ring stays at the feet for as long as that ward holds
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
            if !spec.isBoss {
                let p = Plate(guest: side == .ally)
                body.addChild(p); overhead = p; seatPlate()
            }
            if side == .ally { sprite.shader = BodyRim.shader(UIColor(red: 1, green: 0.914, blue: 0.722, alpha: 0.9), size: sprite.size) }
        }
        /// Over the hat, the same size on the screen for everyone.
        func seatPlate(extra: CGFloat = 0) {
            guard let p = overhead else { return }
            let k = max(0.1, node.xScale)
            p.setScale(1 / k); p.position.y = spec.top + extra + (Plate.gap + p.size.height / 2) / k
        }
        func refreshBars(_ clock: TimeInterval) {
            overhead?.show(hp: hp / maxHp, ward: shield / maxHp, mana: manaMax > 0 ? mana / manaMax : 0, hot: clock < hotUntil)
        }
    }

    /// A boss or elite move that has been announced. Targets and places are fixed here, and the landing uses the same lists: marked = hit.
    final class Tell {
        let move: BossMove, targets: [Unit], places: [CGPoint]      // places: formation points before `stand`
        var left: TimeInterval, ran = false
        var marks: [FxNode] = [], links: [SKShapeNode] = [], rings: [SKShapeNode] = [], cued: Set<String> = []
        init(_ move: BossMove, targets: [Unit] = [], places: [CGPoint] = []) { self.move = move; self.targets = targets; self.places = places; left = move.lead }
        var progress: CGFloat { CGFloat(min(1, max(0, 1 - left / move.lead))) }
    }

    // MARK: published state for SwiftUI
    @Published var phase = Phase.ready
    @Published var waveText = ""
    @Published var waveNote = ""            // "1/2 파도", empty on the last wave of a boss night
    @Published var synergyText: [String] = []
    @Published var litSynergies: Set<String> = []      // names that just fired (HUD highlights them ~0.8s)
    @Published var chainText = ""
    @Published var speedMultiplier: CGFloat = 1
    /// art-src/battle-preview/HANDOFF.md 하단 4칸 파티 HUD. Same numbers as the sprite bars; refreshed from update().
    struct PartySlot: Equatable, Identifiable {
        let id: Int
        var artId: String, name: String, row: Int, hp: Int, maxHp: Int, shield: Int, alive: Bool, broke: Bool = false
        var states: [String] = []      // HUD icon ids, most urgent first
        var mana = 0, manaMax = 0, grown = false, wish = "", wishFill = 0.0      // docs/game/03: mana bar, open bond, "작은 소원 막은 피해 120/250", share of the 작은 소원
        var wishStep = 0, star = false     // 0 작은 소원, 1 소원, 2 인연 / casting right now
        var sealLeft = 0, holding = false, blink = false            // 봉인 seconds / 거인 keeps 쿵! for the boss's next warning
    }
    /// HP and its maximum are rounded the same way, so a full bar never reads 122/121.
    private func shown(_ v: CGFloat) -> Int { v > 0 ? max(1, Int((v - 0.01).rounded(.up))) : 0 }
    @Published var partyHUD: [PartySlot] = []
    /// The one place for words (docs/game/05 §3), under the boss bar: the announced move, then news, then the skill of whoever casts.
    struct Caption: Equatable { enum Kind { case move, news, skill }; let kind: Kind, text: String; var note = "", fill = 0.0 }
    @Published var caption: Caption?
    private var star: (unit: Unit, text: String, until: TimeInterval)?      // the guest whose moment it is
    private var castAt: TimeInterval = -9
    private var news: [String] = [], newsLeft: TimeInterval = 0
    private var veil: SKSpriteNode?
    private var starNow: Unit? { star.flatMap { clock < $0.until ? $0.unit : nil } }
    private var tellNow: Unit? { foes.first { $0.alive && $0.tell != nil } }
    /// Somebody has the stage: plain shots and small numbers step back.
    private var quiet: Bool { starNow != nil || tellNow != nil }

    private func refreshCaption() {
        var c: Caption?
        if let t = tellNow?.tell {
            let up = t.targets.filter { $0.alive }, all = allies.filter { $0.alive }.count
            let note = !t.places.isEmpty ? "\(t.places.count)마리" : (up.isEmpty ? "" : (up.count == 1 ? up[0].spec.name : (up.count == all ? "전원" : "\(up.count)명")))
            c = Caption(kind: .move, text: t.move.name, note: note, fill: (Double(t.progress) * 25).rounded() / 25)
        } else if let n = news.first { c = Caption(kind: .news, text: n) }
        else if let s = star, clock < s.until { c = Caption(kind: .skill, text: s.text) }
        if c != caption { caption = c }
    }
    /// News waits while a move is announced: that one must be read at once.
    private func passNews(_ dt: TimeInterval) {
        guard !news.isEmpty, tellNow == nil else { return }
        newsLeft -= dt / Double(speedMultiplier)
        if newsLeft <= 0 { news.removeFirst(); newsLeft = news.count > 1 ? 0.9 : 1.4 }
    }
    private func shade(_ dt: TimeInterval) {
        guard let v = veil else { return }
        let to: CGFloat = phase == .fight && quiet ? (bossNight ? 0.28 : 0.4) : 0
        v.alpha += (to - v.alpha) * min(1, CGFloat(dt) * 9)
    }
    private func refreshHUD() {
        var slots: [PartySlot] = []
        for (i, u) in allies.enumerated() {
            var s = PartySlot(id: i, artId: u.spec.art.isEmpty ? u.spec.base : u.spec.art, name: u.spec.name, row: u.row, hp: shown(u.hp), maxHp: shown(u.maxHp),
                              shield: Int(u.shield.rounded(.up)), alive: u.alive, broke: u.alive && clock < u.shieldBrokeUntil)
            s.mana = Int(u.mana); s.manaMax = Int(u.manaMax); s.grown = u.grown
            s.wish = wishNote(u)
            (s.wishStep, s.wishFill) = wishShare(u)
            s.star = starNow === u
            if u.alive, u.sealedBy != nil { s.sealLeft = Int(u.busy.rounded(.up)) }
            if holdsBack(u) { s.holding = true; s.blink = !reduceMotion && Int(clock * 3) % 2 == 0 }
            if u.alive { s.states = [("stun", clock < u.stunUntil), ("seal", u.sealedBy != nil), ("taunt", clock < u.tauntUntil), ("venom", u.venomLeft > 0), ("blind", clock < u.blindUntil), ("melt", clock < u.meltUntil), ("evade", u.dodges > 0)].filter { $0.1 }.map { $0.0 } }
            slots.append(s)
        }
        if slots != partyHUD { partyHUD = slots }
        // 보스 HUD (art-src/battle-preview/HANDOFF.md): 살아 있는 보스 1체의 이름·체력·방벽.
        let b = foes.first { $0.alive && $0.spec.isBoss }.map { u -> BossSlot in
            let dawn = u.spec.id == "dawn_guardian"
            let effect = u.phase3 ? "새벽 재촉 · 적 공격 빨라짐" : (clock < u.howlUntil ? (u.spec.id == "orc_chief" ? "전투 함성 · 공격이 빨라졌다" : "하울링 · 무리가 빨라졌다") : (u.phase2 ? BossMove.phaseNote(u.spec.id) : (dawn ? "문 수호 졸개를 부른다" : "")))
            return BossSlot(name: u.spec.name, hp: shown(u.hp), maxHp: shown(u.maxHp), shield: Int(u.shield.rounded(.up)),
                            phase: u.phase3 ? 3 : (u.phase2 ? 2 : 1), marks: dawn ? [0.33, 0.66] : [0.5], effect: effect)
        }
        if b != bossHUD { bossHUD = b }
        refreshCaption()
    }
    struct BossSlot: Equatable {
        var name: String, hp: Int, maxHp: Int, shield: Int, phase: Int, marks: [Double], effect: String     // marks = HP shares where a phase starts
        var phases: Int { marks.count + 1 }
    }
    @Published var bossHUD: BossSlot?
    /// Dialogue of 새벽 문 수호자, one line at a time under the field. The fight goes on.
    struct Line: Equatable { var who: String, text: String }
    @Published var line: Line?
    private var said: Set<String> = []
    private var dawnLit = false
    /// Seconds between the end of the fight and the next screen: the last words need longer.
    var partingTime: TimeInterval { phase == .won && said.contains("fall") ? (voice["fall"] ?? []).reduce(0.4) { $0 + Self.readTime($1.text) } : 1.6 }
    /// The fixed words of tonight's boss: 새벽 문 수호자, or a 문지기 on nights 5, 10, 14 (BossMove.gateLines). Empty on other nights.
    private var voice: [String: [(who: String, text: String)]] {
        if encounter.waves.joined().contains("dawn_guardian") { return BossMove.dawnLines }
        guard encounter.gate > 0, let lines = encounter.waves.last?.first.flatMap({ BossMove.loyalLines[$0] }) ?? BossMove.gateLines[encounter.gate] else { return [:] }
        let boss = foes.first { $0.spec.isBoss }?.spec.name ?? encounter.waves.last?.compactMap { Self.specs[$0] }.first { $0.isBoss }?.name ?? "문지기"
        return lines.mapValues { $0.map { (who: $0.who == "@boss" ? boss : $0.who, text: $0.text) } }
    }
    private static func readTime(_ text: String) -> TimeInterval { max(2.5, Double(text.count) * 0.085) }
    private func say(_ key: String) {
        guard let lines = voice[key], said.insert(key).inserted else { return }
        // reading time is real time: actions run faster at 2x
        let steps = lines.flatMap { l -> [SKAction] in
            [.run { [weak self] in self?.line = Line(who: l.who, text: l.text) }, .wait(forDuration: Self.readTime(l.text) * Double(speedMultiplier))]
        }
        let end = SKAction.run { [weak self] in self?.line = nil }
        run(.sequence(steps + [end]), withKey: "say")
    }
    @Published var halted = false
    /// Called once when the fight is decided: (won, remaining hp fraction per ally id, 작은 소원 reached tonight, 소원 fulfilled tonight, 작은 소원 progress per guest).
    var onFinish: ((Bool, [String: CGFloat], Set<String>, Set<String>, [String: CGFloat]) -> Void)?
    private var encounter = Encounter(title: "", waves: [])
    private var haste: CGFloat = 1
    private var rules: Set<String> = []          // docs/game/17 rule cards owned this run
    private var firstNightGuard = false         // docs/game/23 §2: 첫 판 안내 중 1밤은 아무도 쓰러지지 않는다
    private var heldByKeeper: Set<ObjectIdentifier> = []      // who already showed the "루미에가 붙잡았다" word this fight
    private(set) var curfewWon = false           // x_curfew: won within 60s (+40G, read by BattleScreen)
    var metFoes: [String] { encounter.waves.flatMap { $0 } }      // for the diary after a win
    private(set) var tipGold = 0                // cu_tip: 5G per skill kill, at most 25 a night (read by BattleScreen)
    private var gifts: [InnTheme: CGFloat] = [:]                                      // 배웅: how many times each gift counts
    private var bellT: TimeInterval = 25                           // 놋쇠 종
    private(set) var lastKiller: String?       // who took down the last foe (InnTalk)
    private var words = 0, spokeAt: TimeInterval = -9      // bubbles in this fight
    private(set) var strongGold = 0
    private var kills = 0, firstKiller: Unit?, herbUsed = false                       // r_fang / k_first / k_herb
    private var bloodWave = -1, bloodN = 0
    private var candled = false, gateUsed = false, lampUsed = false, blows = 0, braveAt: TimeInterval = 0      // docs/game/05 §2: once a night, or counted
    private var sharing = false, lamping = false                                      // recursion guards for k_thread / k_lamp
    // docs/game/03: active synergy groups of this party. Fixed for the whole fight.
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
    private var links: [(name: String, node: SKNode, length: CGFloat)] = []
    private var tied: [(node: SKNode, unit: Unit)] = []             // running effects that go along with a unit
    private var stopLeft: TimeInterval = 0, stoppedAt: TimeInterval = -9      // hit-stop, in real seconds
    private var textures: [String: [SKTexture]] = [:]
    private let world = SKNode()
    private let stage = SKNode()              // the camera: `world` shakes, `stage` moves in on somebody
    private var pushedAt: TimeInterval = -9
    private var slowLeft: TimeInterval = 0, slowRate: CGFloat = 1        // slow motion of a last blow, in real seconds
    private var streak = 0, streakAt: TimeInterval = -9                  // foes taken down one after the other
    private var beats = 0, beatAt: TimeInterval = -9                     // heartbeat while somebody is about to fall
    private var damageBonus: CGFloat = 1
    // docs/game/03 §11: 작은 소원 progress of the whole journey, handed back to JourneyState when the night ends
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
        addChild(stage); stage.addChild(world)
        drawGround()
    }
    required init?(coder: NSCoder) { fatalError() }

    /// Formation points of the rules (nearest foe, blast radius). Foes mirror the allies.
    private func slot(_ i: Int, _ side: Side) -> CGPoint {
        let pts: [CGPoint] = [CGPoint(x: 238, y: 175), CGPoint(x: 218, y: 100), CGPoint(x: 135, y: 205), CGPoint(x: 118, y: 128), CGPoint(x: 176, y: 152)]      // the fifth: only foes, 난이도 4
        let p = pts[min(i, 4)]
        return side == .ally ? p : CGPoint(x: size.width - p.x, y: p.y)
    }

    /// Where they are drawn. Seven Knights style: two columns, staggered diagonally, wide enough that nobody hides a neighbour's face or bars.
    /// Front column nearer the centre. Lower on screen = closer to the camera = drawn larger and in front.
    private func stand(_ p: CGPoint, _ side: Side) -> CGPoint {
        let x = p.x * min(1, size.width / 844)
        return CGPoint(x: side == .ally ? x : size.width - x, y: Self.frontFeet + (p.y - 104) * 0.65)      // feet and warning rings clear of the synergy chips
    }
    /// Feet of the lowest row. HUD top (chips) is ~105pt on iPhone 17 Pro; warning ring reaches ~9pt under the feet, so 120 leaves ~6pt.
    private static let frontFeet: CGFloat = 120
    private static let standPoints: [CGPoint] = [CGPoint(x: 290, y: 180), CGPoint(x: 246, y: 104), CGPoint(x: 176, y: 208), CGPoint(x: 112, y: 132)]
    /// 빈자리 B안: a guest alone in its column takes the lower point of it, so the party sits on the HUD instead of floating over an empty seat.
    static func stand(seat s: Int, among seats: [Int]) -> Int {
        seats.filter { $0 / 2 == s / 2 }.count == 1 ? s / 2 * 2 + 1 : s
    }
    private static let fifthPoint = CGPoint(x: 366, y: 142)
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
        if u.side == .ally { u.node.setScale(1 - (u.home.y - 100) * 0.0009) }      // monsters keep their size: every dot of theirs is the same number of screen pixels
        if u.elite == nil { u.seatPlate() }
        sortDepth(u)
    }
    /// Lower feet = in front. Must stay above the floor art (z < 0) and below effects (z >= 400).
    private func sortDepth(_ u: Unit) { u.node.zPosition = 300 - (u.y + (u.shadow?.position.y ?? 0) * u.node.yScale) }

    private func dist(_ a: CGPoint, _ b: CGPoint) -> CGFloat { hypot(a.x - b.x, (a.y - b.y) * 1.6) }

    /// Blows that are shared out hurt less than blows on one guest: this keeps the nights as hard as before (tools/balance/journey.js nights --plan --moves=skills).
    private static let foePush: CGFloat = 1.35

    /// Guests hit the front row first, the nearest on screen. Foes share their blows out: everyone in the front row in turn, and those who shoot send every third shot at the back row.
    private func pickTarget(for u: Unit) -> Unit? {
        let list = (u.side == .ally ? foes : allies).filter { $0.alive && clock >= $0.enterAt }
        if u.side == .foe, let t = list.first(where: { $0.tauntUntil > clock }) { return t }
        if u.side == .ally, let t = list.first(where: { $0.focusUntil > clock }) { return t }
        let front = list.filter { $0.row == 0 }
        if u.side == .foe {
            let back = list.filter { $0.row != 0 }, n = u.lane + u.attacks
            if u.spec.ranged, !back.isEmpty, n % 3 == 2 { return back[(n / 3) % back.count] }
            let row = front.isEmpty ? list : front
            return row.isEmpty ? nil : row[n % row.count]
        }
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
            var k = max(size.width / art.size().width, size.height / art.size().height)
            let px = UIScreen.main.scale, whole = ceil(k * px) / px      // every dot the same number of screen pixels when that costs little of the picture
            if whole / k < 1.1 { k = whole }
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
        if bossNight {                                    // boss fights reuse the same art, darkened (docs/game/10)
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
    func start(party: [PartyMember], buffs: Buffs, encounter: Encounter, rules: Set<String> = [], gifts: [InnTheme: CGFloat] = [:], guarded: Bool = false) {
        firstNightGuard = guarded; heldByKeeper = []
        showing = nil; waiting = []; news = []; star = nil; castAt = -9; caption = nil
        lastKiller = nil; words = 0; spokeAt = -9; removeAction(forKey: "talk")
        self.rules = rules; self.gifts = gifts; curfewWon = false; tipGold = 0; strongGold = 0; bellT = 25; kills = 0; firstKiller = nil; herbUsed = false; sharing = false; lamping = false
        candled = false; gateUsed = false; lampUsed = false; blows = 0; braveAt = 0; bloodWave = -1
        world.children.filter { $0.zPosition > -5 }.forEach { $0.removeFromParent() }
        links = []; bolts = []; tied = []; stopLeft = 0; stoppedAt = -9; slowLeft = 0; pushedAt = -9; streak = 0; streakAt = -9; beats = 0; beatAt = -9; stage.removeAllActions(); stage.setScale(1); stage.position = .zero
        let v = SKSpriteNode(color: UIColor(red: 0.03, green: 0.01, blue: 0.055, alpha: 1), size: CGSize(width: 3000, height: 2000))
        v.zPosition = 19; v.alpha = 0; world.addChild(v); veil = v
        children.filter { $0.name == "bar" }.forEach { $0.removeFromParent() }
        litSynergies = []; allies = []; foes = []; wave = 0; waveGap = 0; clock = 0; lastUpdate = 0; chainText = ""
        self.encounter = encounter; laidWidth = size.width
        InnSound.area = encounter.area; InnSound.gate = encounter.gate > 0; dawnLit = false; said = []; line = nil; removeAction(forKey: "say")
        setArea(encounter.area, boss: encounter.boss)
        let everyone = encounter.waves.flatMap { $0 }
        prewarm(party.map { $0.id } + everyone)
        prepareFx(party, everyone, encounter.elite, rules)
        FightSound.prepare(guests: party.enumerated().map { i, m in m.id == "innkeeper" ? (party.seats[i] < 2 ? "innkeeper_key" : "innkeeper_lantern") : m.id }, foes: encounter.waves.flatMap { $0 }, five: five?.rawValue)
        damageBonus = buffs.attack; haste = buffs.haste
        fallen = 0; songFast = false; caught = false; chainN = 0; wishesMet = []; hopesMet = []; hopeProgress = [:]; hopeGoals = [:]; tonight = SceneCount(); songPower = 1.25
        let ids = party.map { $0.id }
        themes = SkillBook.themeCounts(ids, cards: Array(rules)); resetFive()
        let seats = party.seats
        for (i, m) in party.enumerated() {
            let k = Self.stand(seat: seats[i], among: seats)
            let p = stand(Self.standPoints[k], .ally)
            let u = Unit(Self.specs[m.id]!, .ally, x: p.x, y: p.y)
            u.base = Self.standPoints[k]; u.spot = slot(k, .ally)
            u.row = seats[i] < 2 ? 0 : 1
            u.grown = m.grown; u.hoped = m.hoped; u.wishReady = m.hoped && !m.grown
            hopeProgress[m.id] = m.wish ?? 0; hopeGoals[m.id] = m.hopeGoal
            u.theme = SkillBook.theme(m.id, front: u.row == 0); u.themes = SkillBook.themes(m.id, front: u.row == 0)
            u.manaMax = manaCost(u)
            u.mana = min(u.manaMax, (has(.step, 2) ? SynTune.startMana : 0) + InnTheme.step.giftSize * (gifts[.step] ?? 0) + (rules.contains("k_ticket") && m.grown ? 25 : 0) + (rules.contains("c_candle") ? 10 : 0))
            if TestMode.quickMana { u.mana = u.manaMax * 0.85 }
            u.maxHp = u.spec.hp * buffs.hp
                * (rules.contains("c_socks") && u.row == 0 ? (buffs.hp + 0.1) / buffs.hp : 1)      // 두꺼운 양말
                * (rules.contains("x_lone") ? 1.3 : 1)      // 외톨이: +30%, no synergies
                * (m.id == "innkeeper" ? JourneyState.keeperHp(row: u.row) : 1)      // docs/game/19: front = key (tank), back = lantern (dealer)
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
        if rules.contains("k_pin"), synergyText.count >= 2 { for a in allies where a.alive { a.immuneUntil = 2 }; notice("k_pin", "금빛 핀 · 2초 무적") }   // 금빛 핀
        waveText = encounter.title
        speedMultiplier = 1; halted = false; speed = 1
        phase = .fight
        spawnWave()
        warmUpFive()
        after(0.4) { [weak self] in self?.awaken() }      // the scene has its real size by then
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
        InnSound.music(.battle)
        let battles = encounter.waves.filter { Self.specs[$0.first ?? ""]?.isBoss != true }.count
        waveText = boss ? encounter.title + "\u{00A0}· 보스 " + (Self.specs[ids.first ?? ""]?.name ?? "") : encounter.title + " · \(wave + 1)/\(battles) 파도"
        waveNote = boss ? "" : "\(wave + 1)/\(battles) 파도"
        firstKiller = nil
        pulseLeft = boss ? 1.7 : SynTune.fiveStart             // 시너지 5: as soon as the foes stand there (a boss has its entrance first)
        if rules.contains("cc_hush") { for a in allies where a.alive { a.cd += 0.5 } }
        for (i, id) in ids.enumerated() {
            let base = boss ? Self.bossPoint : (i < 4 ? Self.standPoints[i] : Self.fifthPoint), p = stand(base, .foe)
            let u = Unit(Self.specs[id]!, .foe, x: p.x, y: p.y)
            u.base = base
            u.spot = boss ? CGPoint(x: size.width - 170, y: 105) : slot(i, .foe)
            u.maxHp = u.spec.hp * encounter.foeHp * (boss ? encounter.bossHp : 1)
            u.hp = u.maxHp
            CodexRecord.see(u.spec.id)
            u.row = boss || i < 2 ? 0 : 1; u.lane = i
            if boss, i == 0, rules.contains("k_stopped"), BossMove.every(u.spec.id, phase2: false) != nil { notice("k_stopped", "고장 난 시계 · 보스의 기술이 느려짐") }
            if i == 0, !boss, let ab = encounter.elite, wave == battles - 1 { makeElite(u, ab) }
            if !boss, wave < encounter.strong, i == (encounter.elite != nil && wave == battles - 1 ? 1 : 0) { makeStrong(u) }
            u.sprite.color = u.restColor; u.sprite.colorBlendFactor = u.restBlend
            place(u)
            u.busy = 1.0; u.arriveAt = clock + 0.7; u.enterAt = clock + 0.35      // nobody swings at a foe that is still off screen
            walkIn(u)
            foes.append(u); world.addChild(u.node)
            setPose(u, "walk")
        }
        for a in allies where a.alive {
            if has(.wall, 2) { ward(a, a.maxHp * SynTune.wardWave, quiet: true) }
            if has(.step, 4) { gain(a, a.manaMax) }
            if has(.warm, 2) { restore(a, a.maxHp * (has(.warm, 3) ? SynTune.healWave3 : SynTune.healWave), from: nil, quiet: true) }
            if let g = gifts[.wall] { ward(a, a.maxHp * InnTheme.wall.giftSize * g) }               // 배웅 선물
            if let g = gifts[.warm] { restore(a, a.maxHp * InnTheme.warm.giftSize * g, from: nil) }
            if rules.contains("r_wind"), wave > 0 { gain(a, 18) }                                    // 한밤의 바람
            if rules.contains("r_morn"), wave == encounter.waves.count - 1 { restore(a, a.maxHp * 0.15, from: nil) }      // 아침 한 모금
        }
        if rules.contains("k_dew"), let w = weakest(1).first { ward(w, w.maxHp * 0.15) }             // 아침 이슬병
        if has(.wall, 2), let a = allies.first(where: { $0.alive && $0.themes.contains(.wall) }) { synFx("bastion", at: a, name: InnTheme.wall.name) }
        if has(.warm, 2), let a = allies.first(where: { $0.alive && $0.themes.contains(.warm) }) { synFx("warmth", at: a, name: InnTheme.warm.name) }
        if wave == 0 {
            if rules.contains("x_glass") { for a in allies { ward(a, a.maxHp * 0.22) } }      // 두꺼운 방패
            if rules.contains("k_grandclock") {      // 멈춘 괘종시계
                for f in foes where f.alive { f.busy = max(f.busy, 2.5); f.dazedUntil = clock + 2.5 }
                notice("k_grandclock", "멈춘 괘종시계 · 적 정지")
            }
            if rules.contains("k_match"), let f = foes.first(where: { $0.alive }) { ignite(f, 3) }      // 성냥갑
        }
        if rules.contains("cc_hush") { for f in foes where f.alive { f.cd += 1 } }   // 느린 발소리
        if boss { banner((Self.specs[ids.first ?? ""]?.name ?? "보스") + " 등장!"); bossEntrance(); FightSound.cue("boss_" + (ids.first ?? ""), volume: 0.95, major: true); InnHaptic.fire(.boss)
            #if INN_TEST
            if ProcessInfo.processInfo.arguments.contains("-quickBoss") { for f in foes where f.spec.isBoss { f.maxHp *= 0.25; f.hp = f.maxHp } }
            if ProcessInfo.processInfo.arguments.contains("-secondMove") { for f in foes where f.spec.isBoss { f.turn = 1; f.attacks = 4; f.bossT = 4; if ProcessInfo.processInfo.arguments.contains("-latePhase") { f.phase2 = true; if f.spec.id == "dawn_guardian" { f.phase3 = true; f.turn = 0 } } } }
            if ProcessInfo.processInfo.arguments.contains("-thirdMove") { for f in foes where f.spec.isBoss { f.turn = 2; f.attacks = 8; f.bossT = 4 } }      // see the second skill of a boss at once
            #endif
            if ids.first == "dawn_guardian" { say("open") } else { if encounter.gate > 0 { say("open") }; talkSoon("fight.boss", chance: 0.5) } }
        else {
            FightSound.cue("wave_in", volume: 0.5)
            if wave == 0 { banner(encounter.intro); talkSoon("fight", chance: 0.35) }
        }
    }

    /// 강화 몬스터 (docs/game/05 §1, from 난이도 1): attack +40%, HP +20%, red rim. Gold when it falls.
    private func makeStrong(_ u: Unit) {
        u.strong = true; u.maxHp *= NightLevel.strongHp; u.hp = u.maxHp
        u.sprite.shader = BodyRim.shader(UIColor(red: 1, green: 0.22, blue: 0.16, alpha: 1), size: CGSize(width: u.sprite.size.width / 1.6, height: u.sprite.size.height / 1.6))
        banner("강화 몬스터 · " + u.spec.name)
    }

    /// Red-door elite: hp x2.5, attack x1.3 (in `strike`), 25% bigger, red tint, one ability (docs/game/09 #1).
    private func makeElite(_ u: Unit, _ ability: String) {
        u.elite = ability; u.maxHp *= 2.5; u.hp = u.maxHp
        u.sprite.size = CGSize(width: u.sprite.size.width * 1.25, height: u.sprite.size.height * 1.25)
        u.seatPlate(extra: u.spec.top * 0.25)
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
        m.maxHp = sp.hp * encounter.foeHp * hpScale; m.hp = m.maxHp; m.row = alive < 2 ? 0 : 1; m.lane = alive
        m.sprite.color = m.restColor; m.sprite.colorBlendFactor = m.restBlend
        place(m); foes.append(m); world.addChild(m.node); setPose(m, "idle")
        fx("spawn", at: p, flip: true)
        return true
    }

    // MARK: boss and elite moves (docs/game/08). Table: BossMoves.swift
    /// Nothing in hand: a move may be announced.
    private func isFree(_ u: Unit) -> Bool { u.busy <= 0 && u.pending == nil && u.dashTo == nil }

    /// Timer of the boss. The turn starts early by the length of the warning, so landings keep the interval of the table.
    private func bossAbility(_ u: Unit, _ dt: TimeInterval) {
        guard u.alive, u.immuneUntil <= clock else { return }
        if u.tell != nil { return advance(u, dt) }
        if !u.queue.isEmpty { if isFree(u) { announceNext(u) }; return }
        guard u.spec.isBoss, let every = BossMove.every(u.spec.id, phase2: u.phase2, phase3: u.phase3) else { return }
        u.bossT -= dt * (rules.contains("k_stopped") && BossMove.every(u.spec.id, phase2: false) != nil ? 0.75 : 1)      // 고장 난 시계
        guard u.bossT <= BossMove.lead(u.spec.id, phase2: u.phase2, phase3: u.phase3, n: u.turn + 1), isFree(u) else { return }
        u.bossT = every; u.turn += 1
        u.queue = BossMove.turn(u.spec.id, phase2: u.phase2, phase3: u.phase3, n: u.turn)
        announceNext(u)
    }

    /// Red-door elites (docs/game/09 #1). 돌진 and 소환 are announced like boss moves.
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
            if !u.phase2, u.hp <= u.maxHp * 0.5 { u.phase2 = true; fx("howl", on: u); pop("격노!", at: u, .red); banner(u.spec.name + " 격노!"); shake(5) }
        default: break
        }
    }

    /// Whom the move will hit, or where the called foes will stand. Nil = the move would do nothing, so it is not announced either.
    private func aimed(_ u: Unit, _ m: BossMove) -> Tell? {
        let live = allies.filter { $0.alive }, row = live.filter { $0.row == 0 }
        let front = row.isEmpty ? live : row                                    // an empty front row leaves the back row open
        guard let first = front.first else { return nil }
        if m.canBeTaunted, let t = live.first(where: { $0.tauntUntil > clock }) { return Tell(m, targets: [t] + behind(t, m, live)) }
        switch m.aim {
        case .own: return m.after == .rewind && u.hp >= u.maxHp ? nil : Tell(m)
        case .line: let t = front.randomElement() ?? first; return Tell(m, targets: [t] + behind(t, m, live))
        case .back: return Tell(m, targets: [live.filter { $0.row != 0 }.randomElement() ?? first])
        case .backRow: let back = live.filter { $0.row != 0 }; return Tell(m, targets: back.isEmpty ? live : back)
        case .weakest: return Tell(m, targets: [live.min { $0.hp / $0.maxHp < $1.hp / $1.maxHp } ?? first])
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

    /// 돌격 goes through: the guest of the back row whose lane is closest to `t`.
    private func behind(_ t: Unit, _ m: BossMove, _ live: [Unit]) -> [Unit] {
        guard case .line = m.aim, t.row == 0, let b = live.filter({ $0.row != 0 }).min(by: { abs($0.home.y - t.home.y) < abs($1.home.y - t.home.y) }) else { return [] }
        return [b]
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
            if t.move.runs, !t.ran, t.left <= Self.contact, let v = t.targets.first(where: { $0.alive }) { t.ran = true; runUpFx(u, t); dash(u, to: v, pose: false); u.leaping = t.move.leaps }
        }
        leadFx(u, t)
        drawWarning(u, t)
        if t.left <= 0 { land(u, t) }
    }

    private func clearWarning(_ u: Unit) {
        guard let t = u.tell else { return }
        t.marks.forEach { $0.removeFromParent() }; t.links.forEach { $0.removeFromParent() }; t.rings.forEach { $0.removeFromParent() }
        u.tell = nil
    }

    private func land(_ u: Unit, _ t: Tell) {
        clearWarning(u)
        let m = t.move, hit = t.targets.filter { $0.alive }
        u.poseTime = u.pose.hasPrefix("attack") ? 2.0 / 12 : clip(u)?.hit ?? 2.0 / 8              // straight to the cut that lands
        u.busy = max(u.busy, 0.3)
        switch m.mark {
        case .hit:
            FightSound.play(.bite, u.spec.id, lead: 0, rate: m.isHeavy ? 0.88 : 1)
            shake(m.isHeavy ? 6 : 4)
            if m.isHeavy { InnHaptic.fire(.elite) }
            let boost = encounter.foeAtk * Self.foePush * (u.spec.isBoss ? encounter.bossAtk : 1) * (u.elite != nil ? 1.3 : 1) * (u.strong ? NightLevel.strongAtk : 1)
            landFx(u, m, on: hit)
            for (i, a) in hit.enumerated() {
                let before = a.hp + a.shield
                hurt(a, u.spec.atk * boost * m.mult * (i == 0 ? 1 : m.splash), from: u, chain: 0, color: .red)
                if a.alive, a.hp + a.shield != before { leave(m.after, on: a, by: u, atk: u.spec.atk * boost) }       // dodged = nothing is left behind
            }
        case .stop:
            if m.after != .none { for a in hit { leave(m.after, on: a, by: u, atk: 0) }; break }
            for a in hit {
                if rules.contains("k_herb"), !herbUsed { herbUsed = true; notice("k_herb", "약초 주머니 · " + josa(a.spec.name, "을", "를") + " 지킴"); continue }
                a.pending = nil
                fx(u.spec.id == "dawn_guardian" ? "boss_dawn_guardian_seal" : "boss_clock_keeper_stop", at: feet(a), flip: true); hitStop(0.06)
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
        case .shout where m.after != .none: leave(m.after, on: u, by: u, atk: 0)
        case .shout:
            fx("boss_nol_captain_rally", at: feet(u), flip: true)
            for f in foes where f.alive && f !== u { f.howlUntil = clock + 5; fx("howl", on: f, delay: 0.2) }
        }
        #if INN_TEST
        print("[boss] \(u.spec.id) \(m.name): marked \(t.targets.map { $0.spec.id }) hit \(hit.map { $0.spec.id }) at \(String(format: "%.2f", clock))")
        #endif
    }

    /// What a boss move leaves behind (docs/game/08 §4). `a` is the boss itself for 방패 세우기 and 태엽 되감기.
    private func leave(_ after: BossMove.After, on a: Unit, by u: Unit, atk: CGFloat) {
        switch after {
        case .none: break
        case .melt:
            a.meltUntil = clock + 5; if a.shield > 0 { a.shield = 0; shieldBroke(a) }
            tint(a, UIColor(red: 0.55, green: 0.85, blue: 0.2, alpha: 1), 5); pop("방벽 녹음", at: a, .green)
        case .venom:
            a.venomLeft = 3; a.venomAt = clock + 1; a.venomHit = atk * 0.08
            tint(a, UIColor(red: 0.7, green: 0.35, blue: 0.95, alpha: 1), 3); pop("중독", at: a, UIColor(red: 0.8, green: 0.6, blue: 1, alpha: 1))
        case .burn: a.burn = max(a.burn, 3); if a.burnTick <= 0 { a.burnTick = 1 }
        case .grip:
            a.pending = nil; a.busy = max(a.busy, 1.5); a.stunUntil = clock + 1.5
            tint(a, UIColor(red: 0.45, green: 0.3, blue: 0.8, alpha: 1), 1.5); pop("붙잡힘", at: a, .white)
        case .frost:
            a.pending = nil; a.busy = max(a.busy, 1); a.stunUntil = clock + 1; pop("얼어붙음", at: a, .cyan); tint(a, UIColor(red: 0.62, green: 0.8, blue: 1, alpha: 1), 1)
        case .rage: u.howlUntil = clock + 5; fx("howl", on: u); fx("boss_howl", at: feet(u), flip: true); pop("전투 함성!", at: u, .red); shake(4)
        case .drink: u.hp = min(u.maxHp, u.hp + u.maxHp * 0.03); fx("heal", on: u); pop("피를 핥는다", at: u, .red)
        case .smoke:
            a.blindUntil = clock + 5; fx("poof", at: feet(a)); fx("poof", at: chest(a), delay: 0.12)
            tint(a, .darkGray, 5); pop("연막", at: a, .lightGray)
        case .gust:
            a.mana = max(0, a.mana - 20); fx("syn_dash_wind", at: feet(a), flip: true); pop("마나 -20", at: a, .cyan)
        case .shield: ward(u, u.maxHp * 0.05)
        case .rewind:
            u.hp = min(u.maxHp, u.hp + u.maxHp * 0.05); fx("boss_clock_keeper_stop", at: feet(u), flip: true); fx("heal", on: u); pop("시간을 되돌렸다", at: u, .yellow)
        }
        if after == .gust || after == .smoke { hitStop(0.05) }
    }
    private func tint(_ a: Unit, _ color: UIColor, _ time: TimeInterval) {
        a.sprite.run(.sequence([.colorize(with: color, colorBlendFactor: 0.45, duration: 0.15), .wait(forDuration: max(0, time - 0.45)),
                                .colorize(with: a.restColor, colorBlendFactor: a.restBlend, duration: 0.3)]), withKey: "chill")
    }

    /// 거인's 쿵! during a warning: the move is lost and the next one comes after half the interval.
    private func breakOff(_ u: Unit) {
        guard u.tell != nil else { return }
        clearWarning(u); u.queue = []
        if u.elite != nil { u.eliteT = u.elite == "charge" ? 5 : 7.5 }
        else if let every = BossMove.every(u.spec.id, phase2: u.phase2, phase3: u.phase3) { u.bossT = every / 2 }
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
        l.name = "left"; l.fontName = InnFont.labelName; l.fontSize = 16; l.fontColor = .white
        l.horizontalAlignmentMode = .left; l.verticalAlignmentMode = .center; l.position.x = 3
        n.addChild(l); n.zPosition = 850; world.addChild(n); a.lock = n
    }
    private func keepLock(_ a: Unit) {
        guard let n = a.lock else { return }
        if a.sealedBy == nil || !a.alive { return thaw(a) }
        n.position = CGPoint(x: a.x, y: a.y + a.spec.top * a.node.yScale + 38)
        let left = "\(Int(a.busy.rounded(.up)))"
        if let l = n.childNode(withName: "left") as? SKLabelNode, l.text != left { l.text = left }
    }

    // MARK: warnings on the floor
    /// Every kind differs in shape, not only in colour (docs/game/08 §7).
    private static let warnArt: [BossMove.Mark: String] = [.hit: "warn_hit", .stop: "warn_stop", .spawn: "warn_spawn", .shout: "warn_shout"]
    private static let warnZ: CGFloat = 40            // over the floor, under every unit

    /// First call builds the marks, later calls fill them. Full = the move lands. 동작 줄이기: full from the start.
    private func drawWarning(_ u: Unit, _ t: Tell) {
        let k = reduceMotion ? 1 : t.progress, mark = t.move.mark
        guard let art = Self.warnArt[mark], let sheet = FxArt.sheet(art) else { return }
        let at: [CGPoint]
        switch mark {
        case .hit, .stop: at = t.targets.map { CGPoint(x: $0.x, y: $0.y) }
        case .spawn: at = t.places.map { stand($0, .foe) }
        case .shout: at = [CGPoint(x: u.x, y: u.y)]
        }
        if t.marks.isEmpty {
            for _ in at {
                let n = FxNode(sheet, front: 0.1, back: 0)
                n.zPosition = Self.warnZ; world.addChild(n); t.marks.append(n)
            }
            if mark == .hit || mark == .stop {                       // a thick ring: whoever is meant is seen at a glance
                for _ in at {
                    let o = SKShapeNode(ellipseOf: CGSize(width: 86, height: 30)); o.lineWidth = 3.5; o.isAntialiased = false; o.fillColor = .clear
                    o.strokeColor = mark == .hit ? UIColor(red: 1, green: 0.33, blue: 0.2, alpha: 0.95) : UIColor(red: 0.62, green: 0.85, blue: 1, alpha: 0.95)
                    o.zPosition = Self.warnZ + 0.5; world.addChild(o); t.rings.append(o)
                }
            }
            for _ in 0..<(mark == .hit ? max(0, at.count - 1) : 0) {
                let l = SKShapeNode(); l.strokeColor = UIColor(red: 1, green: 0.35, blue: 0.25, alpha: 0.75); l.lineWidth = 2; l.zPosition = Self.warnZ - 1
                world.addChild(l); t.links.append(l)
            }
        }
        for (i, n) in t.marks.enumerated() {
            n.position = at[i]
            if i < t.targets.count { n.isHidden = !t.targets[i].alive }
            n.show(progress: k)
            if i < t.rings.count { t.rings[i].position = at[i]; t.rings[i].isHidden = n.isHidden }
        }
        let up = t.targets.filter { $0.alive }
        for (i, l) in t.links.enumerated() {
            guard i + 1 < up.count else { l.path = nil; continue }
            let p = CGMutablePath(); p.move(to: CGPoint(x: up[i].x, y: up[i].y)); p.addLine(to: CGPoint(x: up[i + 1].x, y: up[i + 1].y)); l.path = p
        }
    }

    // MARK: loop
    override func update(_ currentTime: TimeInterval) {
        if stopLeft > 0, !halted {                              // hit-stop: everything holds its breath
            stopLeft -= lastUpdate == 0 ? 0.017 : min(0.05, currentTime - lastUpdate); lastUpdate = currentTime
            if stopLeft <= 0 { setSpeed() }
            return
        }
        if slowLeft > 0, !halted, lastUpdate > 0 {
            slowLeft -= min(0.05, currentTime - lastUpdate)
            if slowLeft <= 0 { setSpeed() }
        }
        guard phase == .fight, !halted else {
            if phase != .ready, !halted, lastUpdate > 0 {      // the fight is decided: whoever is still out walks home
                let dt = min(currentTime - lastUpdate, 0.05) * Double(speedMultiplier * pace)
                clock += dt; moveBolts(dt, hits: false); fall(dt); shade(dt)
                for u in allies + foes where u.alive { moveBody(u); placeAuras(u) }
                followFx()
            }
            lastUpdate = currentTime; return
        }
        var dt = lastUpdate == 0 ? 0 : currentTime - lastUpdate
        lastUpdate = currentTime
        dt = min(dt, 0.05) * Double(speedMultiplier * pace)
        clock += dt
        step(dt); fall(dt); heartbeat(); passNews(dt); shade(dt)
        for u in allies + foes where u.alive { refreshAuras(u) }
        #if INN_TEST
        if ProcessInfo.processInfo.arguments.contains("-talkAll"), speech == nil, let u = allies.filter({ $0.alive }).randomElement(), let l = InnTalk.pick(u.spec.id, "fight.down") { bubble(l.text, at: u) }
        #endif
        followFx()
        refreshHUD()
    }

    /// Whoever is down plays the fall to its end.
    private func fall(_ dt: TimeInterval) {
        for u in allies + foes where !u.alive && u.pose == "down" && u.node.parent != nil { u.poseTime += dt; animate(u) }
    }

    private func step(_ dt: TimeInterval) {
        tonight.burnThree = foes.filter({ $0.alive && $0.burn > 0 }).count >= 3 ? tonight.burnThree + dt : 0
        if tonight.burnThree >= 3 { fulfil("dragon") }
        for u in allies + foes where u.alive {
            if u.burn > 0 {
                u.burn -= dt; u.burnTick -= dt
                if u.burnTick <= 0 { u.burnTick = 1; hurt(u, burnDamage(u), from: nil, chain: 9, color: .orange) }
            }
            if u.venomLeft > 0, clock >= u.venomAt {
                u.venomLeft -= 1; u.venomAt = clock + 1
                hurt(u, u.venomHit, from: nil, chain: 9, color: UIColor(red: 0.8, green: 0.6, blue: 1, alpha: 1))
                guard u.alive else { continue }
            }
            u.poseTime += dt
            moveBody(u)
            if let s = u.swingAt, clock >= s {
                u.swingAt = nil; u.pose = ""; setPose(u, Self.attackPose(u))
                if u.pending != nil { attackSound(u, lead: 0.18) }
            }
            if u.pose == "walk", u.dashTo == nil, clock >= u.arriveAt { setPose(u, "idle") }
            if u.side == .foe { eliteAbility(u, dt); bossAbility(u, dt) }
            if u.regenLeft > 0, clock >= u.regenAt {
                u.regenLeft -= 1; u.regenAt = clock + 0.5
                restore(u, u.maxHp * u.regenRate * 0.5, from: ally("bathkeeper"), quiet: true)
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
                if u.readyAt == nil { u.readyAt = clock }
                let wait = castAt + Self.castGap - clock, mine = isNext(u)
                if mine, wait <= 0 { cast(u, target) }
                if mine, wait < 0.45 { animate(u); continue }          // the turn is about to come: no new blow is begun
            }
            if u.cd <= 0, u.spec.id == "slime_king", u.attacks % 4 == 3, isFree(u) {          // every fourth attack is 내려치기, 깔아뭉개기 or 점액 튀기기, in turn
                u.attacks += 1; u.waited = 0
                u.cd = max(0.4, u.spec.cooldown * (u.phase2 ? 0.85 : 1) - BossMove.slam.lead - 0.3)
                u.queue = [[BossMove.slam, .leap, .spatter][(u.attacks / 4 - 1) % 3]]; announceNext(u)
            } else if u.cd <= 0, isMelee(u), u.dashTo == nil, u.waited < Self.contact, isCornered(u) {
                u.waited += dt                                          // stand and take the blow, then go: nobody hits an empty place
            } else if u.cd <= 0, clock >= u.chargeUntil {
                var cdm = u.side == .ally ? haste : 1
                if u.side == .ally {
                    if clock < u.hasteUntil { cdm *= 0.7 }
                    if songFast, clock < u.buffUntil { cdm *= 0.85 }         // 음유시인 인연
                    if rules.contains("x_hush"), clock >= 10 { cdm *= 1.1 }   // 숨죽인 밤: slower after 10s
                    if clock < u.lunarUntil { cdm *= 0.7 }   // sc_lunar 달빛 걸음
                    if rules.contains("cc_duel"), foes.filter({ $0.alive }).count == 1 { cdm *= 0.55 }
                    if u.relayReady { u.relayReady = false; cdm *= 0.6 }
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
                u.pending = (target, clock + (melee ? Self.contact : 0.17))
                if !melee, u.side == .foe { attackSound(u, lead: 0.17) }      // a guest's shot sounds when it leaves the hand
            } else if !u.pose.hasPrefix("attack"), Self.basicPoses.contains(u.pose) { setPose(u, "idle") }
            animate(u)
        }
        tickFive(dt)
        if rules.contains("k_bell") {                                           // 놋쇠 종: every 25s all foes stunned 1s
            bellT -= dt
            if bellT <= 0 { bellT = 25; for f in foes where f.alive { f.busy = max(f.busy, 1); f.dazedUntil = clock + 1; f.pending = nil }; notice("k_bell", "놋쇠 종 · 적 1초 기절") }
        }
        moveBolts(dt)
        (allies + foes).forEach { $0.refreshBars(clock) }
        // wave logic
        if foes.allSatisfy({ !$0.alive }) {
            if waveGap == 0, wave + 1 < encounter.waves.count { FightSound.cue("wave_clear", volume: 0.6, major: true) }
            if waveGap == 0, rules.contains("cc_snack") { for a in allies where a.alive { restore(a, a.maxHp * 0.06, from: nil) } }      // 야식 한 접시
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
            if u.leaping { hop = sin(f * .pi) * 78 }
        } else if clock >= u.backAt {
            let f = min(1, CGFloat((clock - u.backAt) / Self.run)), e = f * f * (3 - 2 * f)
            p = CGPoint(x: to.x * (1 - e), y: to.y * (1 - e)); hop = sin(f * .pi) * 12
            if u.pose.hasPrefix("attack") { setPose(u, "idle") }
            if f >= 1 { u.dashTo = nil; p = .zero; hop = 0; u.leaping = false }
        }
        u.body.position = CGPoint(x: p.x / k, y: (p.y + hop) / k)
        u.shadow?.position.y = -hop / k                       // the shadow stays on the ground
        sortDepth(u)
        if let color = u.trail {
            if clock >= u.backAt || u.dashTo == nil { u.trail = nil } else if clock < u.dashAt + Self.run, clock >= u.trailAt { u.trailAt = clock + 0.04; afterImage(u, color) }
        }
    }

    /// Runs when a dash that starts now reaches its target.
    private func onContact(_ hit: @escaping () -> Void) {
        run(.sequence([.wait(forDuration: Self.contact), .run { [weak self] in if self?.phase == .fight { hit() } }]))
    }


    // MARK: mana, wishes (docs/game/03)
    /// Skill cost of this unit in its row, with the guest's own skill card counted in.
    private func manaCost(_ u: Unit) -> CGFloat {
        var cost = SkillBook.skill(u.spec.id, front: u.row == 0)?.mana ?? 0
        if ru("innkeeper", u) { cost -= 20 }
        return cost
    }
    private func gain(_ u: Unit, _ amount: CGFloat) {
        guard u.alive, u.manaMax > 0 else { return }
        let before = u.mana
        u.mana = min(u.manaMax, before + amount)
        if u.mana > before { u.hotUntil = clock + 0.15 }
        if u.side == .ally, before < u.manaMax, u.mana >= u.manaMax { fx("mana", on: u); FightSound.cue("mana", volume: 0.35, gap: 0.4) }
    }

    private func guest(_ id: String) -> Unit? { allies.first { $0.spec.id == id } }     // fallen guests too
    /// Skill strength from 작은 소원 and 소원. Costs, number of targets and 검사's mana refund do not change.
    private func growth(_ u: Unit) -> CGFloat { u.grown ? SkillBook.wishUp : (u.hoped ? SkillBook.hopeUp : 1) }

    /// 작은 소원: adds up. The skill is stronger the moment it is reached.
    private func hope(_ id: String, _ amount: CGFloat) {
        guard amount > 0, let goal = hopeGoals[id], let u = guest(id), !u.hoped, SkillBook.wishes[id] != nil else { return }
        let now = (hopeProgress[id] ?? 0) + amount * (rules.contains("k_wish") ? 1.3 : 1)      // 소원 쪽지
        hopeProgress[id] = min(goal, now)
        guard now >= goal else { return }
        u.hoped = true; hopesMet.insert(id)
        if rules.contains("e_promise") { u.wishReady = true }       // 이른 약속
        pop("작은 소원 · 스킬 +30%", at: u, .systemYellow); FightSound.cue("hope", volume: 0.65, major: true)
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
        if !u.hoped { return "작은 소원 \(w.count) \(Int(min(goal, hopeProgress[u.spec.id] ?? 0)))/\(Int(goal))" }
        guard u.wishReady else { return "작은 소원 이룸 · 스킬 +30%" }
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

    /// 0 작은 소원, 1 소원, 2 인연, and how far it is.
    private func wishShare(_ u: Unit) -> (Int, Double) {
        guard !u.grown else { return (2, 1) }
        guard let w = SkillBook.wishes[u.spec.id], let goal = hopeGoals[u.spec.id], goal > 0 else { return (0, 0) }
        if !u.hoped { return (0, Double(min(1, (hopeProgress[u.spec.id] ?? 0) / goal))) }
        guard u.wishReady, w.counted, w.need > 0 else { return (1, u.wishReady ? 0 : 1) }
        let now = ["hunter": tonight.bossShots, "librarian": tonight.marks, "giant": tonight.giantHits, "rabbit": tonight.dodged][u.spec.id] ?? 0
        return (1, min(1, Double(now) / Double(w.need)))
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

    /// 작은 소원 and 소원 that look at who casts and when.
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
        if fiveOn { p *= SynTune.fiveAtk }
        if rules.contains("x_lone") { p *= 1.3 }
        if rules.contains("c_whetstone"), u.row == 1 { p *= (damageBonus + 0.15) / damageBonus }      // 작은 숫돌
        if u.lampUntil > clock { p *= 2 }                               // 마지막 등불
        if rules.contains("e_promise"), u.grown { p *= 1.25 }      // 이른 약속
        if rules.contains("x_hush"), clock < 10 { p *= 1.4 }   // 숨죽인 밤: first 10s +40%
        if rules.contains("r_fang") { p *= 1 + 0.04 * CGFloat(min(10, kills)) }                                             // 붉은 송곳니
        if rules.contains("r_wall"), u.row == 1, allies.allSatisfy({ $0.row == 1 || $0.alive }) { p *= 1.22 }                 // 오래된 성벽
        if rules.contains("k_shield"), u.shield > 0 { p *= 1.2 }                                                          // 방패 못
        if rules.contains("sc_steam"), u.hp >= u.maxHp * 0.9 { p *= 1.24 }                                                 // 김 서린 잔
        if rules.contains("k_first"), firstKiller === u { p *= 1.25 }                                                      // 첫 손님
        if rules.contains("k_solo"), !inSynergy(u) { p *= 1.4 }                                                           // 홀로 핀 꽃
        if rules.contains("k_last"), u.hp <= u.maxHp * 0.35 { p *= 1.3 }                                                   // 마지막 잔
        return p
    }
    private func burnDamage(_ u: Unit) -> CGFloat {
        guard u.side == .foe else { return 3 }
        let k: CGFloat = (has(.ember, 3) ? SynTune.burn3 : (has(.ember, 2) ? SynTune.burn2 : 1)) * (rules.contains("sc_fire") ? 2 : 1) * (rules.contains("k_fire") ? 1.35 : 1)
        return 4 * damageBonus * k
    }
    private func ignite(_ f: Unit, _ time: TimeInterval) {
        guard f.alive else { return }
        f.burn = max(f.burn, time + (has(.ember, 2) ? 2 : 0) + (rules.contains("e_ember") ? 1 : 0))
        if f.burnTick <= 0 { f.burnTick = 1 }
        if f.auras["burn"] == nil { FightSound.cue("ignite", volume: 0.4, gap: 0.6) }
        if has(.ember, 4), !leaping, let n = foes.filter({ $0.alive && $0 !== f && $0.burn <= 0 }).min(by: { dist($0.spot, f.spot) < dist($1.spot, f.spot) }) {      // 불씨 4: one more catches fire
            leaping = true; ignite(n, SynTune.leap); leaping = false; pop("옮겨붙음", at: n, .orange)
        }
    }
    /// `quiet`: the skill or synergy that gives it has a picture of its own.
    private func ward(_ u: Unit, _ amount: CGFloat, quiet: Bool = false) {
        guard u.alive else { return }
        let v = amount * (has(.wall, 2) ? SynTune.ward : 1) * (rules.contains("e_wall") ? 1.1 : 1)
        u.shield += v
        if !quiet { fx("ward", on: u) }
        FightSound.cue("ward", volume: 0.45, gap: 0.6)
    }
    /// Healing. `from` gets the 작은 소원 progress. With 온기 3 the overflow becomes a ward (up to 25% of max HP).
    private func restore(_ u: Unit, _ amount: CGFloat, from: Unit?, quiet: Bool = false) {
        guard u.alive else { return }
        let before = u.hp
        let full = amount * (has(.warm, 2) ? SynTune.heal : 1) * (rules.contains("e_warm") ? 1.1 : 1) * (rules.contains("cc_aftercare") ? 0.9 : 1) * (rules.contains("pc_meal") && u.buffUntil > clock ? 1.3 : 1)
        u.hp = min(u.maxHp, before + full)
        let healed = u.hp - before
        if let f = from {
            if f.spec.id == "cook" || f.spec.id == "bathkeeper" { hope(f.spec.id, healed) }
            if f.spec.id == "bathkeeper", u.wasLow, u.hp >= u.maxHp * 0.6 { u.wasLow = false; fulfil("bathkeeper") }
        }
        let over = full - healed
        if has(.warm, 5), over > 0 { soaked += over }
        if has(.warm, 3), over > 0 { u.shield = max(u.shield, min(u.maxHp * 0.25, u.shield + over)) }
        guard healed > 0 else { return }
        if rules.contains("cc_aftercare") { u.softUntil = clock + 3 }
        if rules.contains("k_lamp"), !lamping, let mate = partners(of: u).first(where: { $0.alive }) { lamping = true; restore(mate, amount * 0.5, from: nil); lamping = false }
        if healed >= 1, !quiet, clock - u.healedAt > 0.5 { u.healedAt = clock; fx("heal", on: u) }
        if healed >= 1 { pop("+\(Int(healed.rounded()))", at: u, .green); FightSound.cue("heal", volume: 0.4, gap: 1.2) }
    }
    private func weakest(_ n: Int) -> [Unit] {
        let live = allies.filter { $0.alive }.sorted { $0.hp / $0.maxHp < $1.hp / $1.maxHp }
        return Array(live.prefix(n))
    }
    private func stun(_ f: Unit, _ time: TimeInterval, cancel: Bool = false, stars: Bool = true) {
        f.busy = max(f.busy, time)
        if stars { f.dazedUntil = max(f.dazedUntil, clock + time) }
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
    private static let castLead: [String: TimeInterval] = ["dragon": breathLead, "tailor": sewLead, "swordsman": contact, "rabbit": contact,
                                                             "witch": 0.5, "giant": contact, "cook": 0.38, "ferryman": 0.4]
    /// These strike a moment after the word, when their picture has opened. By voice.
    private static let opens: [String: TimeInterval] = ["innkeeper_lantern": 0.42, "librarian": 0.45, "guide": 0.4]
    /// A skill that works at once is heard coming while the guest finishes the last move.
    private func windUp(_ u: Unit) {
        guard u.side == .ally, !u.wound, !u.charged, u.manaMax > 0, u.mana >= u.manaMax, u.pending == nil, !holdsBack(u) else { return }
        guard isNext(u) else { return }
        let left = max(u.busy, u.dashTo != nil ? u.backAt + Self.run - clock : 0, castAt + Self.castGap - clock)
        guard left > 0.06, left <= 0.45 else { return }
        chargeFx(u, endsIn: left + (Self.castLead[u.spec.id] ?? 0))
        guard Self.castLead[u.spec.id] == nil else { return }
        u.wound = true
        FightSound.play(.cast, voice(u), lead: seconds(left))
    }

    // MARK: skills. Numbers: tools/balance/design.json
    /// docs/game/05 §3: one guest at a time. Skills start this far apart; the others go on with their blows (tools/balance/sim.js QUEUE).
    private static let castGap: TimeInterval = 0.75, starTime: TimeInterval = 0.7
    /// Nobody who could cast now has waited longer.
    private func isNext(_ u: Unit) -> Bool {
        let mine = u.readyAt ?? clock
        return !allies.contains { $0 !== u && $0.alive && $0.manaMax > 0 && $0.mana >= $0.manaMax && $0.busy <= 0.5 && $0.sealedBy == nil && ($0.readyAt ?? .infinity) < mine && !holdsBack($0) }
    }
    private func cast(_ u: Unit, _ target: Unit) {
        u.mana = 0; u.busy = SkillBook.castTime; u.pending = nil; u.readyAt = nil; castAt = clock
        setPose(u, "idle")
        u.special = u.spec.id == "tailor" || u.spec.id == "dragon"
        setPose(u, Self.attackPose(u))
        if let info = SkillBook.skill(u.spec.id, front: u.row == 0) { star = (u, u.spec.name + "  ·  " + info.name, clock + Self.starTime) }
        pushIn(on: chest(u), to: 1.04, hold: 0.13)
        if !u.wound, let lead = Self.castLead[u.spec.id] ?? (Self.shoots.contains(u.spec.id) ? 0.1 : nil) { FightSound.play(.cast, voice(u), lead: seconds(lead)) }
        if !u.charged, let lead = Self.castLead[u.spec.id] { chargeFx(u, endsIn: lead) }
        u.wound = false; u.charged = false
        noteCast(u)
        perform(u, target)
        if u.spec.id == "innkeeper", rules.contains("e_gatekey"), !gateUsed {      // 문지기의 열쇠
            gateUsed = true; notice("e_gatekey", "문지기의 열쇠 · 문지기의 일격"); shake(9)
            for f in foes where f.alive { fx("giant_spike", at: feet(f)); stun(f, 1); skillHit(u, f, power(u) * 5) }
        }
        afterCast(u)
        if rules.contains("e_bell"), !u.rang {                                   // 두 번째 종소리: the effect once more, without mana or a new count
            u.rang = true
            // Effects that last do not add up: their repeat comes when the first one runs out.
            let wait: TimeInterval = ["bard": 6, "guide": 5, "bathkeeper": 4, "rabbit": 3][u.spec.id] ?? 0.9
            run(.sequence([.wait(forDuration: wait), .run { [weak self] in
                guard let self else { return }
                guard self.phase == .fight, u.alive, let t = self.pickTarget(for: u) else { u.rang = false; return }      // the wave ended first: the next skill rings
                self.star = (u, u.spec.name + "  ·  한 번 더!", self.clock + Self.starTime); self.perform(u, t)
            }]))
        }
        if TestMode.freezeOnCast { DispatchQueue.main.asyncAfter(deadline: .now() + 0.55) { [weak self] in if let self, !self.halted { self.togglePause() } } }
    }

    private func perform(_ u: Unit, _ target: Unit) {
        if Self.castLead[u.spec.id] == nil, !Self.shoots.contains(u.spec.id), Self.opens[voice(u)] == nil { FightSound.play(.burst, voice(u)) }
        switch u.theme {
        case .ember?: castEmber(u, target)
        case .wall?: castWall(u, target)
        case .step?: castStep(u, target)
        case .warm?: castWarm(u, target)
        case nil: break
        }
        if u.spec.id == "innkeeper", rules.contains("e_keys") { otherHand(u) }
    }
    /// 열쇠와 랜턴: Lumière adds the skill of the other row at 80%. No 도발 from the back row.
    private func otherHand(_ u: Unit) {
        if u.row == 0 {
            let p = power(u) / JourneyState.keeperAtk(row: 0) * JourneyState.keeperAtk(row: 1)
            for f in foes where f.alive { fx("lantern_fall", at: feet(f)); skillHit(u, f, p * 2.4) }
            for a in allies where a.alive && a !== u { a.nextBonus = max(a.nextBonus, 1.4) }
        } else {
            for a in allies where a.alive { ward(a, a.maxHp * (a === u ? 0.13 : 0.055), quiet: true); fx("key_ward", on: a) }
        }
    }

    /// Rules that react to any skill.
    private func afterCast(_ u: Unit) {
        if rules.contains("e_step") { gain(u, 2) }
        if rules.contains("cc_tea") { u.teaReady = true }                                                    // 식은 차
        if rules.contains("pc_post"), u.spec.id == "courier", let c = ally("clockmaker") { gain(c, 12) }     // 지각은 없다
        let others = allies.filter { $0.alive && $0 !== u }
        if has(.step, 3) {
            for a in others { gain(a, SynTune.castMana) }
            synFx("express", at: u, name: InnTheme.step.name)
        }
        if rules.contains("sc_chorus") { for a in allies where a.alive { ward(a, a.maxHp * 0.02) } }       // 합창의 막
        if rules.contains("sc_lunar") { u.lunarUntil = clock + 3 }                                          // 달빛 걸음
        if rules.contains("k_chime") { for a in partners(of: u) where a.alive { gain(a, 8) } }              // 겹종
        if rules.contains("sc_fire"), u.themes.contains(.ember), let src = foes.first(where: { $0.alive && $0.burn > 0 }) {      // 옮겨붙는 불
            let cold = foes.filter { $0.alive && $0.burn <= 0 }
            for n in cold.sorted(by: { dist($0.spot, src.spot) < dist($1.spot, src.spot) }).prefix(2) { ignite(n, 5); pop("옮겨붙음", at: n, .orange) }
        }
    }

    /// Skill damage to one foe. 불씨 2: every 불씨 skill hits harder and also sets the foe on fire.
    private func skillHit(_ u: Unit, _ f: Unit, _ dmg: CGFloat, burn: TimeInterval = 0) {
        guard f.alive else { return }
        var dmg = dmg * (u.themes.contains(.ember) && has(.ember, 2) ? (has(.ember, 4) ? SynTune.emberSkill4 : SynTune.emberSkill) : 1)
        if rules.contains("k_firstlamp") { dmg *= 1 + 0.15 * CGFloat(synergyText.count) }                     // 첫 등불
        if rules.contains("pc_oar"), u.spec.id == "ferryman", f.focusUntil > clock { dmg *= 2 }            // 노 젓는 김에
        if rules.contains("r_steps") {                                                                       // 겹친 발자국
            if let by = f.skilledBy, by !== u, clock - f.skilledAt <= 3 { dmg *= 1.6; pop("겹쳤다!", at: f, .yellow) }
            f.skilledBy = u; f.skilledAt = clock
        }
        if rules.contains("pc_period"), u.spec.id == "swordsman", f.markUntil > clock, clock - u.periodAt > 1 { u.periodAt = clock; gain(u, u.manaMax * 0.5); pop("마침표", at: u, .systemBlue) }
        if u.themes.contains(.ember), has(.ember, 2) { ignite(f, 1); flash(InnTheme.ember.name) }
        if burn > 0 { ignite(f, burn) }
        let before = f.hp + f.shield
        hurt(f, dmg, from: u, chain: 0, color: UIColor(red: 1, green: 0.85, blue: 0.4, alpha: 1))
        guard f.hp + f.shield < before else { return }          // missed or immune
        if rules.contains("cu_tip"), !f.alive, tipGold < 25 { tipGold += 5; pop("+5G", at: f, .systemYellow) }      // 팁 항아리
        if u.spec.id == "courier" { hope("courier", 1) }
        if u.spec.id == "hunter", f.spec.isBoss { tonight.bossShots += 1 }
    }

    private func castEmber(_ u: Unit, _ target: Unit) {
        let p = power(u) * growth(u), live = foes.filter { $0.alive }
        switch u.spec.id {
        case "innkeeper":                                   // 등불 올리기
            let open = Self.opens["innkeeper_lantern"]!, mid = center(of: live)
            fx("lantern_raise", on: u); dim(0.34, for: open + 0.35)
            ult("lantern_a", at: CGPoint(x: mid.x, y: mid.y + 8), foot: CGPoint(x: 32, y: 50), 3, per: 0.07, from: 1)
            for a in allies where a.alive && a !== u { a.nextBonus = max(a.nextBonus, 1.5); fx("lantern_bless", on: a, delay: 0.1) }
            after(open) { [weak self] in
                guard let self else { return }
                FightSound.play(.burst, "innkeeper_lantern"); self.shake(6); self.hitStop(0.06)
                for f in live where f.alive { self.ult("lantern_b", at: self.feet(f), foot: Self.ground, 2, per: 0.06, from: 2); self.skillHit(u, f, p * 3) }
            }
        case "hunter":                                      // 꿰뚫는 화살
            let time: TimeInterval = ru("hunter", u) ? 8 : 4
            let dmg = p * 3.7 * (ru("hunter", u) ? 1.6 : 1)
            var hits = [target]
            if u.grown, let next = live.filter({ $0 !== target }).min(by: { dist($0.spot, target.spot) < dist($1.spot, target.spot) }) { hits.append(next) }
            fx("hunter_loose", at: muzzle(u))
            for (i, f) in hits.enumerated() {
                ultShot("hunter_a", from: u, to: f, 2.667, foot: CGPoint(x: 46, y: 33), grow: 2...5, hold: 6...7) { [weak self] in
                    guard let self else { return }
                    if i == 0 { FightSound.play(.burst, "hunter"); self.hitStop(0.06); self.shake(4) }
                    self.ult("hunter_b", at: self.chest(f), foot: Self.middle, i == 0 ? 3 : 2.333, per: 0.055, from: 2)
                    if u.grown { self.fx("hunter_unlock", at: self.chest(f)) }
                    self.skillHit(u, f, dmg, burn: time)
                    if i == 0, self.rules.contains("pc_fan"), let w = self.ally("witch") {      // 불난 집에 부채질
                        self.fx("witch_burst", at: self.chest(f)); self.shake(5)
                        for n in self.foes where n.alive && self.dist(n.spot, f.spot) <= 150 { self.hurt(n, self.power(w) * self.growth(w) * 2.1, from: w, chain: 0) }
                    }
                }
            }
        case "witch":                                       // 별똥 폭발
            let p = p * (ru("witch", u) ? 1.5 : 1)
            let radius: CGFloat = 150      // 150 reaches all four places from the front foe (docs/game/06)
            let center = target.spot, caught = live.filter { dist($0.spot, center) <= radius }
            let middle = self.center(of: caught)
            if caught.count >= 2 { hope("witch", 1) }
            if caught.count >= 4 { fulfil("witch") }
            let lead = Self.castLead["witch"]!
            dim(0.3, for: lead + (u.grown ? 0.7 : 0.4))
            ult("witch_b", at: middle, foot: CGPoint(x: 32, y: 47), 3, per: 0.075, delay: lead - 0.4)
            ult("witch_a", at: middle, foot: CGPoint(x: 42, y: 42), 3, per: 0.075, from: 1, fly: lead) { k in CGPoint(x: middle.x - 190 * (1 - k * k), y: middle.y + 34 + 210 * (1 - k * k)) }
            after(lead) { [weak self] in
                guard let self else { return }
                FightSound.play(.burst, "witch")
                self.shake(6); self.hitStop(0.07)
                for f in caught { self.skillHit(u, f, p * 2.1) }
                for f in self.foes where f.alive && f.burn > 0 { self.skillHit(u, f, p * 0.8) }
                guard u.grown else { return }
                self.ult("witch_a", at: middle, foot: CGPoint(x: 42, y: 42), 3.667, per: 0.06, from: 4, fly: 0.3) { k in CGPoint(x: middle.x + 20 - 190 * (1 - k * k), y: middle.y + 40 + 210 * (1 - k * k)) }
                self.after(0.3) { [weak self] in
                    guard let self else { return }
                    self.ult("witch_b", at: middle, foot: CGPoint(x: 32, y: 47), 3.667, per: 0.07, from: 5); self.shake(8); self.hitStop(0.09); FightSound.play(.burst, "witch")
                    for f in self.foes where f.alive && self.dist(f.spot, center) <= radius { self.skillHit(u, f, p * 2.1 * 0.6) }
                }
            }
        case "dragon":                                      // 한 모금 불
            var k: CGFloat = u.grown ? 1.7 * 1.25 : 1.7
            if ru("dragon", u) { k *= 1.5 }
            u.cd = max(u.cd, 0.35)                          // the breath cut is not broken off by a basic attack
            dragonBreathFx(u, to: live)
            run(.sequence([.wait(forDuration: Self.breathLead), .run { [weak self] in
                guard let self, self.phase == .fight else { return }
                let now = self.foes.filter { $0.alive }
                FightSound.play(.burst, "dragon")
                self.hope("dragon", CGFloat(now.count))
                self.shake(5); self.hitStop(0.05)
                for (i, f) in now.enumerated() { self.ult("dragon_b", at: self.feet(f), foot: CGPoint(x: 62, y: 118), u.grown ? 1.667 : 1.333, per: 0.07, from: 2, delay: 0.05 * Double(i)); self.skillHit(u, f, p * k, burn: u.grown ? 999 : (self.ru("dragon", u) ? 8 : 4)) }
            }]))
        case "librarian":                                   // 먹물 책갈피
            let time: TimeInterval = ru("librarian", u) ? 10 : 6
            let dmg = p * 3 * (ru("librarian", u) ? 1.3 : 1)
            let big = live.sorted { $0.hp > $1.hp }
            if let f = big.first {
                hope("librarian", 1)
                if !f.booked { f.booked = true; tonight.marks += 1 }
            }
            let open = Self.opens["librarian"]!, marked = Array(big.prefix(u.grown ? 2 : 1))
            ult("librarian_a", at: CGPoint(x: u.x + 20, y: u.y + 4), foot: CGPoint(x: 8, y: 46), 3, per: 0.065)
            for f in marked { ult("librarian_b", at: feet(f), foot: Self.ground, 2.667, per: 0.06, delay: open - 0.3) }
            after(open) { [weak self] in
                guard let self else { return }
                FightSound.play(.burst, "librarian"); self.hitStop(0.05); self.shake(4)
                for (i, f) in marked.enumerated() where f.alive {
                    self.skillHit(u, f, i == 0 ? dmg : dmg * 0.7)
                    f.markUntil = self.clock + time
                    self.pop("표식", at: f, .systemIndigo)
                }
            }
            if tonight.marks >= 3 { fulfil("librarian") }
        default: break
        }
    }

    private func castWall(_ u: Unit, _ target: Unit) {
        let up = growth(u), p = power(u) * up, live = foes.filter { $0.alive }, team = allies.filter { $0.alive }
        switch u.spec.id {
        case "innkeeper":                                   // 문단속
            ult("key", at: CGPoint(x: u.x + 34, y: u.y - 2), foot: CGPoint(x: 32, y: 57), 2, per: 0.065, from: 1); fx("taunt", on: u, delay: 0.3)
            u.tauntUntil = clock + 4; pop("이쪽이야!", at: u, .yellow)
            for a in team {
                ward(a, a.maxHp * (a === u ? 0.16 : 0.07), quiet: true)
                if a !== u { fx("key_ward", on: a, delay: 0.1) }
            }
        case "tailor":                                      // 꿰매기
            let card = ru("tailor", u)
            for (i, a) in weakest(card ? 3 : 2).enumerated() {
                run(.sequence([.wait(forDuration: Self.sewPose), .run { [weak self] in self?.tailorThreadFx(from: u, to: a) },
                               .wait(forDuration: Self.sewLead - Self.sewPose), .run { [weak self] in
                    guard let self, self.phase == .fight else { return }
                    if i == 0 { FightSound.play(.burst, "tailor") }
                    guard a.alive else { return }
                    self.ward(a, a.maxHp * 0.14 * (card ? 1.25 : 1) * up, quiet: true); a.sewn = true; self.ult("tailor", at: .zero, foot: CGPoint(x: 32, y: 58), u.grown ? 2 : 1.667, per: 0.065, from: 3, on: a)
                    if u.grown { self.gain(a, 18) }
                }]))
            }
        case "potter":                                      // 두 겹 굽기
            let card = ru("potter", u)
            ward(u, u.maxHp * 0.17 * up, quiet: true); ult("potter", at: .zero, foot: CGPoint(x: 32, y: 56), 2, per: 0.065, from: 1, on: u)
            for a in team where a !== u && a.row == 0 { ward(a, a.maxHp * 0.07 * (card ? 2.5 : 1) * up, quiet: true); ult("potter", at: .zero, foot: CGPoint(x: 32, y: 56), 1.667, per: 0.065, from: 2, delay: 0.08, on: a) }
        case "giant":                                       // 쿵!
            u.tauntUntil = clock + 4
            var time: TimeInterval = u.grown ? 1.6 : 1 * Double(up)
            if ru("giant", u) { time += 0.8 }
            let lead = Self.castLead["giant"]!, all = u.grown, dmg = p * 2.4 * (ru("giant", u) ? 2 : 1)
            fx("swordsman_dust", at: feet(u))
            dash(u, to: live.filter { $0.row == 0 }.min(by: { dist($0.spot, u.spot) < dist($1.spot, u.spot) }) ?? target); u.leaping = true      // jumps in and lands with the hammer
            after(lead) { [weak self] in
                guard let self else { return }
                self.ult("giant_a", at: CGPoint(x: u.x + 26, y: u.y - 4), foot: CGPoint(x: 8, y: 55), all ? 3.333 : 2.667, per: 0.06, from: 4)
                FightSound.play(.burst, "giant"); self.shake(all ? 9 : 7); self.hitStop(0.09)
                for f in live where f.alive && (f.row == 0 || all) {
                    self.breakOff(f); self.stun(f, time, cancel: true); self.ult("giant_b", at: CGPoint(x: f.x, y: f.y - 4), foot: CGPoint(x: 32, y: 56), all ? 2.667 : 2.333, per: 0.06, from: 2)
                    self.skillHit(u, f, dmg)
                }
            }
        case "swordsman":                                   // 마무리 베기
            let dmg = p * 3.3 * (ru("swordsman", u) ? 1.25 : 1)
            let refund = u.manaMax * (ru("swordsman", u) ? 1 : 0.6)
            fx("swordsman_dust", at: feet(u))
            slash(u, dmg, refund, times: u.grown ? 2 : 1, killed: false)
        default: break
        }
    }

    /// 마무리 베기: runs to the weakest foe; the bond adds a second slash.
    private func slash(_ u: Unit, _ dmg: CGFloat, _ refund: CGFloat, times: Int, killed: Bool, second: Bool = false) {
        guard times > 0, let f = foes.filter({ $0.alive }).min(by: { $0.hp < $1.hp }) else {
            if killed, u.alive { gain(u, refund); pop("마나 회수", at: u, .systemBlue) }
            return
        }
        if u.alive { dash(u, to: f); u.trail = UIColor(red: 0.6, green: 0.8, blue: 1, alpha: 1); u.trailAt = 0 }
        onContact { [weak self] in
            guard let self else { return }
            FightSound.play(.burst, "swordsman")
            let c = self.chest(f), k: CGFloat = second ? 3.333 : 2.667
            self.ult("swordsman_a", at: c, foot: CGPoint(x: 36, y: 32), k, per: 0.05, from: 3, fly: 0.3) { t in CGPoint(x: c.x - 34 + 70 * t, y: c.y) }
            self.ult("swordsman_b", at: c, foot: Self.middle, k, per: 0.055, from: 1, delay: 0.09); self.shake(5); self.hitStop(second ? 0.1 : 0.07)
            self.skillHit(u, f, dmg)
            self.slash(u, dmg, refund, times: times - 1, killed: killed || !f.alive, second: true)
        }
    }

    private func castStep(_ u: Unit, _ target: Unit) {
        let up = growth(u), p = power(u) * up, live = foes.filter { $0.alive }, team = allies.filter { $0.alive }
        switch u.spec.id {
        case "courier":                                     // 급행 배달
            let card = ru("courier", u)
            u.hasteUntil = clock + 4
            let dmg = p * 2.2 * (card ? 1.35 : 1), letters = u.grown ? 5 : 3
            fx("haste_up", on: u)
            for i in 0..<letters {
                run(.sequence([.wait(forDuration: 0.09 * Double(i)), .run { [weak self] in
                    guard let self, self.phase == .fight, u.alive, let f = self.pickTarget(for: u) else { return }
                    self.ultShot("courier_a", from: u, to: f, 2, foot: CGPoint(x: 46, y: 32), grow: 2...5, hold: 6...8) { [weak self] in
                        if let self {
                            let c = self.chest(f), last = i == letters - 1
                            if last { self.ult("courier_b", at: c, foot: CGPoint(x: 32, y: 34), 2.667, per: 0.06, from: 4) }
                            else { self.fx("courier_stamp", at: CGPoint(x: c.x + CGFloat.random(in: -9...9), y: c.y + CGFloat.random(in: -10...10))) }
                            if last { self.shake(3); self.hitStop(0.05) }
                        }
                        FightSound.play(i == 0 ? .burst : .land, "courier", rate: 1 + 0.08 * Float(i), file: .burst)      // each letter a little higher
                        self?.skillHit(u, f, dmg)
                    }
                }]))
            }
        case "rabbit":                                      // 달빛 뜀
            let card = ru("rabbit", u)
            let f = live.filter { $0.row == 1 }.min(by: { $0.hp < $1.hp }) ?? target
            fx("rabbit_leap", at: feet(u))
            dash(u, to: f); u.trail = UIColor(red: 0.75, green: 0.75, blue: 1, alpha: 1); u.trailAt = 0
            fx("rabbit_veil", on: u, delay: Self.hold + 0.1)
            let land = chest(f)
            ult("rabbit_a", at: land, foot: CGPoint(x: 48, y: 50), 2.667, per: 0.055, from: 2, fly: Self.contact) { k in CGPoint(x: land.x - 150 * (1 - k * k), y: land.y - 10 + 170 * (1 - k * k)) }
            onContact { [weak self] in
                FightSound.play(.burst, "rabbit")
                if let self { self.ult("rabbit_b", at: self.feet(f), foot: Self.ground, 2.667, per: 0.06, from: 2); self.shake(5); self.hitStop(0.07) }
                self?.skillHit(u, f, p * 3.2 * (card ? 1.7 : 1))
            }
            u.dodges = card ? 3 : 2
            if u.grown { for a in team where a.row == 0 { a.dodges = max(a.dodges, 1); fx("rabbit_veil", on: a, delay: 0.1) } }
        case "clockmaker":                                  // 태엽 감기
            let card = ru("clockmaker", u)
            let mana = 22 * (card ? 1.15 : 1) * up
            hope("clockmaker", mana * CGFloat(team.count - 1))
            for a in team where a !== u { gain(a, mana); fx(u.grown && a.spec.id == "innkeeper" ? "clockmaker_wind2" : "clockmaker_wind", on: a, delay: 0.05) }
            ult("clockmaker", at: .zero, foot: CGPoint(x: 32, y: 58), 1.667, per: 0.07, from: 1, on: u)
            if u.grown, let k = ally("innkeeper") { gain(k, 50) }
            if !live.isEmpty {
                let m = center(of: live)
                ult("clockmaker", at: CGPoint(x: m.x, y: m.y + 40), foot: Self.middle, u.grown ? 3.667 : 3, per: 0.075, from: 2); dim(0.26, for: 0.5)
            }
            for f in live { stun(f, (card ? 1 : 0.5) * Double(up), stars: false); fx("clock_stop", on: f, delay: 0.1); pop("멈칫", at: f, .cyan) }
        case "bard":                                        // 후렴
            songFast = u.grown
            songPower = 1 + (ru("bard", u) ? 0.4 : 0.25) * up
            let time: TimeInterval = ru("bard", u) ? 10 : 6
            songFx(u, team)
            for (i, a) in team.enumerated() { a.buffUntil = clock + time; fx(u.grown ? "bard_song2" : "bard_song", on: a, delay: 0.06 + 0.08 * Double(i)) }
        default: break
        }
    }

    private func castWarm(_ u: Unit, _ target: Unit) {
        let up = growth(u), p = power(u) * up, live = foes.filter { $0.alive }, team = allies.filter { $0.alive }
        switch u.spec.id {
        case "cook":                                        // 한 솥 가득
            let k: CGFloat = ru("cook", u) ? 1.6 : 1
            let lead = Self.castLead["cook"]!, from = CGPoint(x: u.x + 40, y: u.y + 70)
            ult("cook", at: CGPoint(x: u.x + 40, y: u.y - 4), foot: CGPoint(x: 32, y: 55), 2.333, per: 0.065, from: 1)
            for (i, a) in team.enumerated() where a !== u {
                lob("cook_glob", from: from, to: CGPoint(x: a.x, y: a.y + a.spec.top * 0.6), height: 40 + CGFloat(i) * 6, time: lead)
            }
            after(lead) { [weak self] in
                guard let self else { return }
                FightSound.play(.burst, "cook")
                let low = self.weakest(1).first
                for a in team where a.alive {
                    self.restore(a, a.maxHp * (a === low ? 0.11 : 0.05) * k * up, from: u, quiet: true)
                    self.fx("cook_meal", on: a); self.fx("heal", on: a, delay: 0.12)
                }
            }
        case "bathkeeper":                                  // 따뜻한 물
            let card = ru("bathkeeper", u)
            let time: TimeInterval = (u.grown ? 7 : 4) + (card ? 2 : 0)
            for a in team {
                a.regenLeft = Int(time * 2); a.regenAt = clock + 0.5; a.regenRate = 0.015 * (card ? 1.3 : 1) * up
                a.guardUntil = clock + 4
                ult("bathkeeper", at: .zero, foot: CGPoint(x: 32, y: 56), u.grown ? 2 : 1.667, per: 0.075, from: 1, on: a)
                if u.grown, a !== u, a.busy > 0.6 { a.busy = 0; a.sealedBy = nil; a.stunUntil = 0; thaw(a); pop("풀려났다", at: a, .systemTeal) }
            }
        case "guide":                                       // 이쪽이에요
            let card = ru("guide", u)
            let time: TimeInterval = card ? 8 : 5
            if let f = live.max(by: { $0.spec.atk / CGFloat($0.spec.cooldown) < $1.spec.atk / CGFloat($1.spec.cooldown) }) {
                hope("guide", 1)
                let open = Self.opens["guide"]!
                ult("guide", at: feet(f), foot: CGPoint(x: 32, y: 58), 2.667, per: 0.07, from: 1); pop("여기!", at: f, .yellow)
                f.focusUntil = clock + time; f.markUntil = max(f.markUntil, clock + time)
                after(open) { [weak self] in
                    guard let self, f.alive else { return }
                    FightSound.play(.burst, "guide"); self.shake(4); self.hitStop(0.05); self.skillHit(u, f, p * 1.2)
                }
            }
            for a in weakest(1) { restore(a, a.maxHp * 0.08 * (card ? 1.4 : 1) * up, from: u) }
        case "ferryman":                                    // 노 젓기
            let card = ru("ferryman", u)
            let near = live.sorted { dist($0.spot, u.spot) < dist($1.spot, u.spot) }
            let hit = Array(near.prefix(u.grown ? near.count : 2)), lead = Self.castLead["ferryman"]!
            waveFx(u, over: hit)
            after(lead) { [weak self] in
                guard let self else { return }
                FightSound.play(.burst, "ferryman"); self.shake(5); self.hitStop(0.06)
                for f in hit where f.alive {
                    self.ult("ferryman_b", at: self.feet(f), foot: Self.ground, u.grown ? 2.667 : 2.333, per: 0.06, from: 3)
                    if u.grown { self.stun(f, 0.8) }
                    self.skillHit(u, f, p * 1.6)
                }
            }
            for a in (u.grown ? team : weakest(1)) { restore(a, a.maxHp * 0.07 * (card ? 1.8 : 1) * up, from: u) }
        default: break
        }
    }

    /// Projectile of a skill: flies from the hand to the foe, then `done`.
    private func shot(_ name: String, from u: Unit, to f: Unit, done: @escaping () -> Void) {
        launch(boltNode(name, toward: f), from: muzzle(u), at: f, speed: 760, turn: true, done: done)
    }
    /// Flying picture that points at the chest of its target.
    private func boltNode(_ name: String, toward t: Unit) -> SKNode {
        guard let sheet = FxArt.sheet(name) else { return SKNode() }
        let n = FxNode(sheet, front: 0, back: -0.1)
        if t.side == .ally { n.yScale = -1 }                    // it flies to the left: turned round, and upright again
        n.loop(still: reduceMotion)
        return n
    }

    /// A shot in the air. It flies at its own speed toward the chest of a target that may be running, and never backwards:
    /// a target that runs into it, or past it, is hit there.
    private struct Bolt { let node: SKNode, target: Unit, speed: CGFloat, turn: Bool, done: () -> Void; var left: TimeInterval = 1.5 }
    private var bolts: [Bolt] = []

    /// Where blows and shots land: on a tall boss as high as a weapon reaches.
    private func chest(_ t: Unit) -> CGPoint { CGPoint(x: t.x + (t.side == .foe ? -14 : 14), y: t.y + min(58, max(34, t.spec.top * 0.5))) }

    private func launch(_ node: SKNode, from start: CGPoint, at t: Unit, speed: CGFloat, turn: Bool, done: @escaping () -> Void) {
        node.position = start; node.zPosition = 500; world.addChild(node)
        if turn { let to = chest(t); node.zRotation = atan2(to.y - start.y, to.x - start.x) }
        bolts.append(Bolt(node: node, target: t, speed: speed, turn: turn, done: done))
    }

    private func moveBolts(_ dt: TimeInterval, hits: Bool = true) {
        guard dt > 0, !bolts.isEmpty else { return }
        var flying: [Bolt] = [], landed: [Bolt] = []
        let still = quiet
        for var b in bolts {
            let p = b.node.position, to = chest(b.target), way = hypot(to.x - p.x, to.y - p.y), go = b.speed * CGFloat(dt)
            b.left -= dt
            if b.node.name == "blow" { b.node.alpha = still ? 0.3 : 0.75 }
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

    /// Skill name over the caster: larger than damage numbers, stays a little longer.
    private func callout(_ text: String, at u: Unit) {
        let l = band(text)
        l.position = CGPoint(x: u.x, y: min(size.height - 104, wordTop(u) + 20)); l.zPosition = 950
        world.addChild(l)
        l.setScale(0.7)
        l.run(.sequence([.scale(to: 1, duration: 0.1), .wait(forDuration: 0.6), .fadeOut(withDuration: 0.25), .removeFromParent()]))
    }

    /// Short words on a dark strip.
    private func band(_ text: String) -> SKNode {
        let holder = SKNode(), l = SKLabelNode(text: text)
        l.fontName = InnFont.labelName; l.fontSize = 16; l.verticalAlignmentMode = .center
        l.fontColor = UIColor(red: 1, green: 0.88, blue: 0.55, alpha: 1); l.zPosition = 0.1
        holder.addChild(SKSpriteNode(color: UIColor(red: 0.1, green: 0.05, blue: 0.1, alpha: 0.72), size: CGSize(width: l.frame.width + 14, height: 21)))
        holder.addChild(l)
        return holder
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

    /// The bubble on the screen: whose it is, its parts, its size, how far it stands aside, reading time left and when it gives up waiting.
    private struct Speech { let unit: Unit, node: SKNode, tip: SKNode, size: CGSize, aside: CGFloat; var left: TimeInterval, until: TimeInterval, seen: TimeInterval }
    private var speech: Speech?

    /// Over the head of whoever speaks, one line. It makes room while a skill or a warning is on (docs/game/05 §3, 6-1).
    private func bubble(_ text: String, at u: Unit) {
        let l = SKLabelNode(text: text)
        l.fontName = InnFont.labelName; l.fontSize = 12; l.fontColor = UIColor(red: 0.96, green: 0.93, blue: 0.88, alpha: 1)
        l.verticalAlignmentMode = .center
        let box = CGSize(width: max(48, (l.frame.width + 22).rounded()), height: 27)
        let node = SKNode(); node.name = "bubble"; node.zPosition = 940; node.alpha = 0
        let paper = SKSpriteNode(texture: BubbleArt.boxTexture(box), size: box); paper.anchorPoint = CGPoint(x: 0.5, y: 0)
        let tip = SKSpriteNode(texture: BubbleArt.tailTexture(), size: CGSize(width: 14, height: 10)); tip.anchorPoint = CGPoint(x: 0.5, y: 1); tip.position.y = 5; tip.zPosition = 0.1
        l.position = CGPoint(x: 0, y: box.height / 2 + 0.5); l.zPosition = 0.2
        node.addChild(paper); node.addChild(tip); node.addChild(l); world.addChild(node)
        let hold = (1.3 + Double(text.count) * 0.07) * Double(speedMultiplier)      // reading time is real time
        speech = Speech(unit: u, node: node, tip: tip, size: box, aside: aside(u, box), left: hold, until: clock + hold + 5, seen: clock)
        keepBubble()
    }

    private func headLine(_ u: Unit) -> CGFloat { u.y + u.spec.top * u.node.yScale }
    /// Foot of the bubble over a head: the plate and the tail are in between.
    private static let bubbleLift: CGFloat = Plate.gap + 14 + 7
    /// Where the bubble hides the least of the other guests' faces and plates. Chosen once, so that it does not jump about.
    private func aside(_ u: Unit, _ box: CGSize) -> CGFloat {
        let low = headLine(u) + Self.bubbleLift, x = u.node.position.x
        func hidden(_ off: CGFloat) -> CGFloat {
            allies.reduce(abs(off) * 0.5) { sum, m in
                guard m !== u, m.alive else { return sum }
                let top = headLine(m) + Plate.gap + 14, dx = min(x + off + box.width / 2, m.node.position.x + 27) - max(x + off - box.width / 2, m.node.position.x - 27)
                let dy = min(low + box.height, top) - max(low, top - 62)
                return sum + (dx > 0 && dy > 0 ? dx * dy : 0)
            }
        }
        return [0, -0.2, 0.2, -0.38, 0.38].map { $0 * box.width }.min { hidden($0) < hidden($1) } ?? 0
    }

    /// The bubble stays with the speaker, also during a melee run. Near the edge the box moves in and the tail keeps pointing at the head.
    private func keepBubble() {
        guard var s = speech else { return }
        let dt = max(0, clock - s.seen), free = !quiet && news.isEmpty && s.unit.alive; s.seen = clock
        if free { s.left -= dt }
        speech = s
        guard s.node.parent != nil, s.left > -0.25, clock < s.until || (free && s.left > 0 && s.node.alpha > 0.5) else { s.node.removeFromParent(); speech = nil; return }
        s.node.alpha = min(1, max(0, s.node.alpha + (free && s.left > 0 ? 1 : -1) * CGFloat(max(dt, 0.001)) * 9))
        let left = (view?.safeAreaInsets.left ?? 0) + 8 + s.size.width / 2, right = size.width - 12 - s.size.width / 2
        let x = min(max(s.unit.x + s.aside, left), max(left, right)), under = bossHUD != nil && abs(x - size.width / 2) < s.size.width / 2 + 136
        s.node.position = CGPoint(x: x.rounded(), y: min(headLine(s.unit) + Self.bubbleLift, size.height - (under ? 74 : 30) - s.size.height).rounded())
        s.tip.position.x = min(max(s.unit.x - s.node.position.x, 20 - s.size.width / 2), s.size.width / 2 - 20).rounded()
    }

    private func finish(_ win: Bool) {
        guard phase == .fight else { return }
        if win { judgeWin(); curfewWon = rules.contains("x_curfew") && clock <= 60 }
        phase = win ? .won : .lost
        foes.forEach { clearWarning($0) }
        if win, foes.contains(where: { $0.spec.id == "dawn_guardian" }) || encounter.gate > 0 { line = nil; say("fall") }      // 새벽 문 수호자 or a 문지기
        showing?.removeFromParent(); showing = nil; waiting = []; news = []; caption = nil      // the result does not wait for older news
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
        let boost = u.side == .ally ? 1 : encounter.foeAtk * Self.foePush * (u.spec.isBoss ? encounter.bossAtk : 1) * (u.elite != nil ? 1.3 : 1) * (u.strong ? NightLevel.strongAtk : 1)
        var dmg = u.side == .ally ? power(u) * u.nextBonus : u.spec.atk * boost
        if u.side == .ally {
            u.nextBonus = 1
            gain(u, SkillBook.manaPerAttack)
            if clock < u.blindUntil, u.attacks % 2 == 0 { pop("빗나감", at: t, .gray); return }      // 놀 대장's smoke
        }
        if u.side == .ally {
            let n = foes.filter { $0.alive }.count
            if rules.contains("cc_opener"), u.openedWave != wave { u.openedWave = wave; dmg *= 1.6; pop("선수!", at: u, .yellow) }
            if rules.contains("cc_finisher") , t.hp <= t.maxHp * 0.4 { dmg *= 1.5 }
            if rules.contains("c_dagger"), u.attacks % 5 == 0 { dmg *= 2.2; pop("푹!", at: u, .yellow) }      // 작은 단검
            if rules.contains("cc_focus") {
                if u.focusTarget === t { u.focusN = min(5, u.focusN + 1) } else { u.focusTarget = t; u.focusN = 0 }
                dmg *= 1 + 0.08 * CGFloat(u.focusN)
            }
            if rules.contains("e_thirteen") {                                              // 열세 번째 종
                blows += 1
                if blows % 13 == 0 { for a in allies where a.alive { gain(a, 8) }; pop("댕!", at: u, .yellow); FightSound.cue("item", volume: 0.3) }
            }
            if u.teaReady { u.teaReady = false; dmg *= 2 }
            if rules.contains("cc_peek"), t.row == 1 { dmg *= 1.6 }                       // 문틈 엿보기
            if rules.contains("cc_firewood"), t.burn > 0 { gain(u, 6) }                    // 마른 장작
            if rules.contains("cc_broom"), u.attacks % 3 == 0, let side = foes.filter({ $0.alive && $0 !== t }).min(by: { dist($0.spot, t.spot) < dist($1.spot, t.spot) }) {
                pop("쓱싹", at: u, .yellow); hurt(side, dmg, from: u, chain: 9)          // 넓은 빗자루
            }
            if u.grudge > 0 { dmg += u.grudge; u.grudge = 0; pop("앙갚음!", at: u, .orange) }
            if rules.contains("cc_crowd"), n >= 4, let side = foes.filter({ $0.alive && $0 !== t }).min(by: { dist($0.spot, t.spot) < dist($1.spot, t.spot) }) { hurt(side, dmg * 0.5, from: u, chain: 9) }      // 인파
        }
        let art = u.side == .ally ? FxBook.own(voice(u)) : "foe_" + (FxBook.kind[u.spec.id] ?? "goo")
        if u.side == .ally ? isMelee(u) : u.spec.base != "slime_mage" {
            let before = t.hp + t.shield, at = chest(t)
            let blow = u.spec.isBoss ? BossMove.blow(u.spec.id) : .single
            if case .double(let share) = blow { dmg *= share }
            plainBlow = true; hurt(t, dmg, from: u, chain: 0); plainBlow = false
            if u.spec.isBoss { spread(blow, from: u, first: t, dmg) }
            guard t.hp + t.shield != before else { return }                      // a blow that misses leaves no mark
            if u.side == .ally {
                FightSound.play(.land, voice(u))
                weaponHit(u, at: at)
            } else {
                fx(u.spec.isBoss ? "boss_" + BossMove.look(u.spec.id) + "_hit" : art, at: at, flip: true)
            }
            if u.spec.isBoss { shake(4) } else if u.spec.id == "giant" { shake(3) }
            return
        }
        let start = u.side == .ally ? muzzle(u) : CGPoint(x: u.x - 24, y: u.y + u.spec.top * 0.55 * u.node.xScale)
        if u.side == .ally { fx(art + "_cast", at: start) }
        let ball = boltNode(art + "_shot", toward: t); ball.name = "blow"; ball.xScale *= 0.62; ball.yScale *= 0.62; ball.alpha = quiet ? 0.3 : 0.75      // plain shots stay small and pale
        launch(ball, from: start, at: t, speed: 520, turn: true) { [weak self] in
            guard let self, t.alive else { return }
            let before = t.hp + t.shield, at = self.chest(t)
            self.plainBlow = true; self.hurt(t, dmg, from: u, chain: 0); self.plainBlow = false
            guard t.hp + t.shield != before else { return }
            if u.side == .ally {
                FightSound.play(.land, self.voice(u))
                self.weaponHit(u, at: at)
            } else if let n = self.fx(art + "_pop", at: at, flip: true) {
                n.xScale *= 0.75; n.yScale *= 0.75; n.alpha = self.quiet ? 0.35 : 0.8
            }
        }
    }

    /// The rest of a boss's plain blow (docs/game/27 §2). `dmg`: what the target took.
    private func spread(_ blow: BossMove.Blow, from u: Unit, first t: Unit, _ dmg: CGFloat) {
        let rest = allies.filter { $0.alive && $0 !== t }, hits: [Unit], share: CGFloat
        switch blow {
        case .single: return
        case .double:
            return after(0.14) { [weak self, weak u, weak t] in
                if let self, let u, let t, u.alive, t.alive { self.alsoHit(t, dmg, from: u) }
            }
        case .sweep(let k): hits = rest.filter { $0.row == t.row }; share = k
        case .pierce(let k): hits = rest.filter { $0.row != t.row }.min { abs($0.home.y - t.home.y) < abs($1.home.y - t.home.y) }.map { [$0] } ?? []; share = k
        case .splash(let k): hits = rest.randomElement().map { [$0] } ?? []; share = k
        }
        for a in hits { alsoHit(a, dmg * share, from: u) }
    }
    private func alsoHit(_ a: Unit, _ dmg: CGFloat, from u: Unit) {
        let before = a.hp + a.shield, at = chest(a)
        plainBlow = true; hurt(a, dmg, from: u, chain: 0); plainBlow = false
        if a.hp + a.shield != before { fx("boss_" + BossMove.look(u.spec.id) + "_hit", at: at, flip: true) }
    }

    private var plainBlow = false            // the damage comes from an ordinary attack
    private func hurt(_ u: Unit, _ amount: CGFloat, from: Unit?, chain: Int, color: UIColor = .white) {
        guard u.alive else { return }
        if u.immuneUntil > clock { if clock - u.wordAt > 0.6 { pop("무적", at: u, .gray) }; return }
        if u.side == .foe, let a = from, a.side == .ally, foes.contains(where: { $0.alive && $0.phase2 && $0.spec.id == "abyss_being" }), Int.random(in: 0..<5) == 0 { pop("빗나감", at: u, .gray); return }   // 심연 2페이즈 암전
        if u.side == .ally, let atk = from, atk.side == .foe, tryDodge(u, attacker: atk) { return }
        var amount = amount
        if u.side == .ally {
            if fiveOn { amount *= SynTune.fiveGuard }
            if u.guardUntil > clock { amount *= 0.75 }      // 목욕탕지기 스킬
            if u.meltUntil > clock { amount *= 1.2 }        // 여왕개미's acid
            if u.softUntil > clock { amount *= 0.85 }       // cc_aftercare
            if from?.side == .foe, clock - u.hitManaAt >= SkillBook.hitGate { u.hitManaAt = clock; gain(u, SkillBook.manaPerHit) }
            if rules.contains("x_curfew"), clock > 60 { amount *= 1.12 }   // 통금: past 60s damage taken +12%
            if rules.contains("k_front"), u.row == 0 { amount *= 0.9 }     // 앞줄 문패
            if u.stanceUntil > clock { amount *= 0.7 }                     // 반듯한 자세
            if u.lampUntil > clock { amount *= 0.5 }                       // 마지막 등불
            if rules.contains("k_umbrella"), let f = from, f.side == .foe, f.spec.ranged { amount *= 0.92 }                                  // 낡은 우산
            if rules.contains("k_shard"), foes.contains(where: { $0.alive && $0.spec.isBoss && $0.tell != nil }) { amount *= 0.6 }      // 문지기의 방패 조각
            if rules.contains("pc_boil"), u.guardUntil > clock, let f = from, f.side == .foe, f.alive { ignite(f, 5) }                      // 물불 안 가림
            if rules.contains("c_scarf"), !u.scarfed, from?.side == .foe { u.scarfed = true; amount *= 0.6; pop("털목도리", at: u, .white) }
            if rules.contains("k_thread"), !sharing, let mate = partners(of: u).first(where: { $0.alive }) {          // 엉킨 실타래
                let part = amount * 0.2; amount -= part; sharing = true; hurt(mate, part, from: nil, chain: 9); sharing = false
            }
        }
        if u.side == .foe, rules.contains("k_candle"), from?.side == .ally, !foes.contains(where: { $0.alive && $0.hp > u.hp }) { amount *= 1.15 }      // 은촛대
        if u.side == .foe, rules.contains("k_fire"), u.burn > 0, from?.side == .ally { amount *= 1.35 }      // 불씨 항아리
        if u.side == .foe, u.markUntil > clock { amount *= rules.contains("gc_librarian") ? 1.5 : 1.25 }         // 사서·안내인: marked foes
        var left = amount
        if u.shield > 0 {
            let soak = min(u.shield, left); u.shield -= soak; left -= soak
            if soak > 0, u.shield > 0 { u.auras["thread_ring"]?.flare() }
            if u.side == .ally {
                hope("tailor", soak); if has(.wall, 5) { soaked += soak }
                if u.spec.id == "potter" { hope("potter", soak); if u.shield <= 0 { tonight.potBroke = true } }
                if rules.contains("sc_gate"), let atk = from, atk.side == .foe, atk.alive { hurt(atk, 14 * damageBonus, from: nil, chain: 9, color: .cyan) }
            }
            if u.shield <= 0 && u.side == .ally { shieldBroke(u) }
        }
        u.hp -= left
        if u.side == .ally, from?.side == .foe, rules.contains("cc_revenge") { u.grudge = min(u.maxHp * 0.3, u.grudge + amount * 0.3) }      // 앙갚음
        if u.side == .ally {
            if u.spec.id == "giant" { hope("giant", left); if from?.side == .foe { tonight.giantHits += 1 } }
            tonight.lowest = min(tonight.lowest, u.hp / u.maxHp)
            if u.hp < u.maxHp * 0.5 { u.wasLow = true }
        }
        if u.side == .ally, u.hp <= 0, has(.warm, 5), !hearthUsed {      // 온기 5: once a fight everybody is whole again
            hearthUsed = true; greatScene(.warm)
            for a in allies where a.alive { a.hp = a.maxHp; pop("다시 따뜻하게", at: a, .green) }
        }
        if u.side == .ally, u.hp <= 0, has(.warm, 4), stoodWave != wave { stoodWave = wave; u.hp = u.maxHp * SynTune.warm4; pop("버텼다", at: u, .green); fx("cook_rescue", on: u) }      // 온기 4
        if u.side == .ally, u.hp <= 0 {
            if rules.contains("cc_grit"), !u.gritUsed { u.gritUsed = true; u.hp = 1; pop("버텼다", at: u, .white) }
            else if !caught, u.spec.id != "cook", let c = ally("cook"), c.grown {      // 요리사 인연: once per fight
                caught = true; u.hp = u.maxHp * 0.15; pop("한 숟갈만 더", at: u, .green)
                fx("cook_rescue", on: u); FightSound.play(.burst, "cook")
            }
            else if rules.contains("e_candle"), !candled { candled = true; u.hp = u.maxHp * 0.2; notice("e_candle", "꺼지지 않는 초 · " + josa(u.spec.name, "이", "가") + " 다시 일어남") }
        }
        if u.side == .ally, u.hp <= 0, firstNightGuard {      // after every real rescue, so cards and synergies still show their own scene first
            u.hp = 1
            if heldByKeeper.insert(ObjectIdentifier(u)).inserted { pop("루미에가 붙잡았다", at: u, .white) }
        }
        if u.side == .ally, rules.contains("cc_stance"), u.row == 0, !u.stanceUsed, u.hp > 0, u.hp <= u.maxHp * 0.5 { u.stanceUsed = true; u.stanceUntil = clock + 3; pop("반듯하게", at: u, .white) }
        if u.side == .ally, rules.contains("sc_table"), !u.tableUsed, u.hp > 0, u.hp <= u.maxHp * 0.3 {      // 넉넉한 밥상
            u.tableUsed = true; restore(u, u.maxHp * 0.15, from: nil); synFx("meal", at: u, name: InnTheme.warm.name)
        }
        if u.side == .ally, !u.cried, u.hp > 0, u.hp < u.maxHp * 0.3 { u.cried = true; talk(u, "fight.low", chance: 0.5) }
        if u.side == .foe, from?.side == .ally, !plainBlow { bigNumber(amount, at: u) }
        else if u.side == .ally, from != nil { pop("\(Int(amount.rounded()))", at: u, UIColor(red: 1, green: 0.42, blue: 0.34, alpha: 1), size: 15) }
        else { pop("\(Int(amount.rounded()))", at: u, color == .white ? UIColor(red: 1, green: 0.95, blue: 0.87, alpha: quiet ? 0.4 : 0.9) : color) }
        if u.side == .ally { FightSound.play(.ouch, u.spec.id) }
        InnHaptic.fire(u.side == .ally ? .hitAlly : .hitFoe)
        if from != nil { blink(u) }
        if from != nil, u.hp > 0, !u.spec.isBoss {      // small recoil, a long one for a heavy blow
            let far = u.side == .foe && !reduceMotion && left >= u.maxHp * 0.15
            u.sprite.run(.sequence([.moveTo(x: u.side == .foe ? (far ? 14 : 5) : -5, duration: far ? 0.05 : 0.04), .moveTo(x: 0, duration: far ? 0.24 : 0.12)]), withKey: "recoil")
        }
        if u.hp <= 0 { die(u, by: from) }
        else if u.side == .foe, u.spec.id == "dawn_guardian" {
            if !u.phase2, u.hp <= u.maxHp * 0.66 { enterPhase2(u) }
            else if u.phase2, !u.phase3, u.hp <= u.maxHp * 0.33 { enterPhase3(u) }
        }
        else if u.side == .foe, u.spec.isBoss, !u.phase2, u.hp <= u.maxHp * 0.5 { enterPhase2(u) }
        else if u.busy <= 0, u.tell == nil { u.busy = 0.18; setPose(u, "hit") }
    }

    /// Phase change (docs/game/08 §5): 1.5 s invulnerable. The running warning goes, then the new pose and the title, then the note under the boss bar.
    private func enterPhase2(_ u: Unit) {
        let dawn = u.spec.id == "dawn_guardian"
        u.phase2 = true; startPhase(u)
        SKTexture.preload(u.spec.counts.keys.filter { $0.hasPrefix("p3") || $0 == "phase3" }.flatMap { frames(spec: u.spec, $0) }) { }      // the last look, ready before it is needed
        phaseShow(u, pose: "phase2", title: dawn ? "동료 봉인" : u.spec.name + " 분노!")
        switch u.spec.id {
        case "slime_king":      // 분열: 작은 슬라임 2마리
            u.node.removeAction(forKey: "phase"); banner(u.spec.name + " 분노!")
            playMove(u, "split"); pop("분열!", at: u, .cyan)
            // The body comes apart on the last cut (8 fps); he is immune for 1.5 s, so the fight cannot end before they appear.
            u.node.run(.sequence([.wait(forDuration: 0.4), .run { [weak self, weak u] in
                guard let self, let u, u.alive else { return }
                self.fx("boss_slime_king_split", at: self.feet(u), flip: true)
                for _ in 0..<2 { self.spawnMinion("slime", hpScale: 0.6) }
            }]))
        case "wolf_alpha":      // 하울링: 졸개 공격 속도 +30% (8초)
            u.howlUntil = clock + 8
            u.node.run(.sequence([.wait(forDuration: 0.9), .run { [weak self, weak u] in
                guard let self, let u else { return }
                self.playMove(u, "howl"); self.fx("boss_howl", at: self.feet(u), flip: true, delay: 0.25)
                for f in self.foes where f.alive && f !== u { self.fx("howl", on: f, delay: 0.4) }
            }]))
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
        fx(u.phase3 ? "phase_dawn" : "phase", at: feet(u), flip: true, delay: 0.2); dim(0.35, for: 0.9)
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
            let n = boltNode(stunFor > 0 ? "needle_bit" : "shard_bit", toward: f), to = chest(f)
            n.position = CGPoint(x: u.x + 10, y: u.y + 46); n.zPosition = 500
            n.zRotation = atan2(to.y - n.position.y, to.x - n.position.x)
            world.addChild(n)
            let fly = SKAction.move(to: to, duration: 0.18)
            n.run(.sequence([fly, .removeFromParent()])) { [weak self] in
                if stunFor > 0, f.alive { self?.stun(f, stunFor) }
                self?.hurt(f, dmg, from: nil, chain: 9, color: color)
            }
        }
    }

    // MARK: battle effects (BattleFx.swift; drawn in art-src/battle-preview/fx-*.js, baked by tools/art/bake_fx.js)
    private var reduceMotion: Bool { UIAccessibility.isReduceMotionEnabled || UserDefaults.standard.bool(forKey: "inn.reduceMotion") }

    private func feet(_ u: Unit) -> CGPoint { CGPoint(x: u.x, y: u.y) }
    private func head(_ u: Unit) -> CGPoint { CGPoint(x: u.x + (u.side == .foe ? -4 : 2), y: u.y + u.spec.top + 3) }
    /// Middle of the places where these units stand.
    private func center(of units: [Unit]) -> CGPoint {
        guard !units.isEmpty else { return CGPoint(x: size.width / 2, y: 150) }
        var x: CGFloat = 0, y: CGFloat = 0
        for u in units { x += u.x; y += u.y }
        return CGPoint(x: x / CGFloat(units.count), y: y / CGFloat(units.count))
    }
    /// Point on a unit's body from a pixel of its cut (origin top-left).
    private func cutPoint(_ u: Unit, _ p: CGPoint) -> CGPoint {
        let s = u.spec.height / u.spec.frame.height * u.node.xScale
        return CGPoint(x: u.x + (p.x - u.spec.frame.width / 2) * s, y: u.y + (u.spec.frame.height * u.spec.anchorY - p.y) * s)
    }
    /// Where a shot leaves the body.
    private func muzzle(_ u: Unit) -> CGPoint { GuestArt.muzzle[u.spec.id].map { cutPoint(u, $0) } ?? CGPoint(x: u.x + 24, y: u.y + u.spec.top * 0.55) }
    /// Hand that gathers strength for a skill.
    private func hand(_ u: Unit) -> CGPoint {
        let id = u.spec.id == "innkeeper" ? (u.row == 0 ? "innkeeper_key" : "innkeeper_lantern") : u.spec.id
        return GuestArt.hand[id].map { cutPoint(u, $0) } ?? feet(u)
    }

    private func after(_ t: TimeInterval, _ body: @escaping () -> Void) {
        run(.sequence([.wait(forDuration: t), .run { [weak self] in if self?.phase == .fight { body() } }]))
    }

    /// One-shot effect at a place, over everybody; what lies on the floor stays under everybody. It starts on the cut that lands
    /// unless `whole`. `flip`: made by a foe. `endsIn`: the last cut falls on that moment (gathering before a skill).
    @discardableResult
    private func fx(_ name: String, at p: CGPoint, flip: Bool = false, turn: CGFloat = 0, stretch: CGFloat = 1, delay: TimeInterval = 0, endsIn: TimeInterval? = nil, whole: Bool = false) -> FxNode? {
        guard let sheet = FxArt.sheet(name) else { return nil }
        let n = FxNode(sheet, front: 420, back: 60)
        n.position = FxArt.snap(p); n.zRotation = turn; n.xScale = (flip ? -1 : 1) * stretch
        world.addChild(n)
        var start = whole ? 0 : sheet.lead, wait = delay
        if let end = endsIn { start = max(0, sheet.length - end); wait = max(0, end - sheet.length) }
        n.play(from: start, delay: wait, still: reduceMotion)
        return n
    }
    /// A painted skill (UltArt). `foot`: the dot of a cut, from its top left corner, that lies on `p`. `k`: points per dot, best in thirds so that
    /// a dot is a whole number of pixels. `from`: first cut. `path`: 0...1 during `fly` seconds → where the foot is. `on`: goes along with that unit.
    @discardableResult
    private func ult(_ name: String, at p: CGPoint, foot: CGPoint, _ k: CGFloat, per: TimeInterval = 0.07, from: Int = 0, delay: TimeInterval = 0, turn: CGFloat = 0,
                     on u: Unit? = nil, fly: TimeInterval = 0, path: ((CGFloat) -> CGPoint)? = nil) -> SKNode? {
        guard let art = UltArt.strip(name), art.cuts.indices.contains(from) else { return nil }
        let s = SKSpriteNode(texture: art.cuts[from]), holder = SKNode()
        s.size = CGSize(width: art.side * k, height: art.side * k); s.anchorPoint = CGPoint(x: foot.x / art.side, y: 1 - foot.y / art.side); s.zRotation = turn
        s.zPosition = u == nil ? 430 : 0.6; s.position = u == nil ? FxArt.snap(path?(0) ?? p) : .zero; s.isHidden = delay > 0
        holder.addChild(s); world.addChild(holder)
        if let u { holder.position = feet(u); holder.zPosition = u.node.zPosition; tied.append((holder, u)) }
        if reduceMotion {                                       // one cut near the peak, then it fades
            s.texture = art.cuts[min(7, art.cuts.count - 1)]; if let path { s.position = path(1) }
            s.run(.sequence([.wait(forDuration: delay), .unhide(), .wait(forDuration: 0.35), .fadeOut(withDuration: 0.2)]))
            holder.run(.sequence([.wait(forDuration: delay + 0.56), .removeFromParent()]))
            return holder
        }
        let cuts = Array(art.cuts[from...])
        s.run(.sequence([.wait(forDuration: delay), .unhide(), .animate(with: cuts, timePerFrame: per, resize: false, restore: false), .hide()]))
        if let path, fly > 0 { s.run(.sequence([.wait(forDuration: delay), .customAction(withDuration: fly) { n, t in n.position = FxArt.snap(path(t / CGFloat(fly))) }])) }
        holder.run(.sequence([.wait(forDuration: delay + per * Double(cuts.count) + 0.02), .removeFromParent()]))
        return holder
    }
    /// The same as a shot: it grows out of the hand and keeps its strongest cuts until it lands.
    private func ultShot(_ name: String, from u: Unit, to f: Unit, _ k: CGFloat, foot: CGPoint, grow: ClosedRange<Int>, hold: ClosedRange<Int>, done: @escaping () -> Void) {
        guard let art = UltArt.strip(name) else { return done() }
        let s = SKSpriteNode(texture: art.cuts[grow.lowerBound]), n = SKNode(); n.addChild(s)
        s.size = CGSize(width: art.side * k, height: art.side * k); s.anchorPoint = CGPoint(x: foot.x / art.side, y: 1 - foot.y / art.side)
        if reduceMotion { s.texture = art.cuts[hold.upperBound] } else {
            s.run(.sequence([.animate(with: Array(art.cuts[grow]), timePerFrame: 0.035), .repeatForever(.animate(with: Array(art.cuts[hold]), timePerFrame: 0.06))]))
        }
        launch(n, from: muzzle(u), at: f, speed: 760, turn: true, done: done)
    }
    private static let middle = CGPoint(x: 32, y: 32), ground = CGPoint(x: 32, y: 54)

    /// One-shot effect on a unit: goes along with it, sorted with it.
    private func fx(_ name: String, on u: Unit, delay: TimeInterval = 0) {
        guard let sheet = FxArt.sheet(name) else { return }
        let n = FxNode(sheet, front: 0.6, back: -0.6)
        n.position = feet(u); n.zPosition = u.node.zPosition
        world.addChild(n); tied.append((n, u))
        n.play(from: sheet.lead, delay: delay, still: reduceMotion)
    }
    /// The mark an ordinary attack leaves on a foe: one per kind of weapon, the same for every guest who fights that way (docs/design/make_hits.py).
    /// What makes a guest special is the shot and the skill.
    private static let hitArt: [String: [SKTexture]] = Dictionary(uniqueKeysWithValues: Set(FxBook.weapon.values).map { kind in
        (kind, (0..<5).compactMap { i in
            guard let url = Bundle.main.url(forResource: "fxhit_\(kind)_\(i)", withExtension: "png", subdirectory: "Art"), let img = UIImage(contentsOfFile: url.path)?.cgImage else { return nil }
            let t = SKTexture(cgImage: img); t.filteringMode = .nearest; return t
        })
    })
    private func weaponHit(_ u: Unit, at p: CGPoint) {
        guard let kind = FxBook.weapon[voice(u)], let cuts = Self.hitArt[kind], let first = cuts.first else { return }
        #if INN_TEST
        print("[hit]", voice(u), kind)
        #endif
        let n = SKSpriteNode(texture: first)
        n.position = FxArt.snap(p); n.zPosition = 430; n.alpha = quiet ? 0.5 : 1
        world.addChild(n)
        n.run(.sequence([.animate(with: cuts, timePerFrame: reduceMotion ? 0.01 : 0.055, resize: false, restore: false), .removeFromParent()]))
    }

    private func followFx() {
        keepBubble()
        tied.removeAll { $0.node.parent == nil }
        for t in tied where t.unit.alive { t.node.position = feet(t.unit); t.node.zPosition = t.unit.node.zPosition }
    }

    /// Something thrown in an arc.
    private func lob(_ name: String, from a: CGPoint, to b: CGPoint, height: CGFloat, time: TimeInterval) {
        guard !reduceMotion, let sheet = FxArt.sheet(name) else { return }
        let n = FxNode(sheet, front: 500, back: 499)
        n.position = a; n.loop(still: false)
        if b.x < a.x { n.yScale = -1 }
        let place = { (k: CGFloat) -> CGPoint in CGPoint(x: a.x + (b.x - a.x) * k, y: a.y + (b.y - a.y) * k + sin(.pi * k) * height) }
        world.addChild(n)
        n.run(.sequence([.customAction(withDuration: time) { node, t in
            let k = t / CGFloat(time), p = place(k), q = place(k + 0.02)
            node.position = p; node.zRotation = atan2(q.y - p.y, q.x - p.x)
        }, .removeFromParent()]))
    }

    /// The hit flash: the body lights up with its own picture.
    private func blink(_ u: Unit) {
        guard let t = u.sprite.texture else { return }
        let s = SKSpriteNode(texture: t, size: u.sprite.size)
        s.anchorPoint = u.sprite.anchorPoint; s.blendMode = .add; s.zPosition = 0.01
        u.sprite.addChild(s)
        s.run(.sequence([.wait(forDuration: 0.04), .fadeOut(withDuration: 0.1), .removeFromParent()]))
    }
    private func afterImage(_ u: Unit, _ color: UIColor) {
        guard !reduceMotion, let t = u.sprite.texture else { return }
        let s = SKSpriteNode(texture: t, size: u.sprite.size)
        s.anchorPoint = u.sprite.anchorPoint; s.color = color; s.colorBlendFactor = 0.8; s.alpha = 0.45
        s.xScale = u.sprite.xScale * u.node.xScale; s.yScale = u.node.yScale
        s.position = feet(u); s.zPosition = u.node.zPosition - 0.7
        world.addChild(s)
        s.run(.sequence([.fadeOut(withDuration: 0.2), .removeFromParent()]))
    }
    /// The fight holds still for a moment when a heavy blow lands: at most twice a second.
    private func hitStop(_ t: TimeInterval) {
        guard !reduceMotion, phase == .fight, !halted, clock - stoppedAt > 0.5 else { return }
        stoppedAt = clock; stopLeft = seconds(t); speed = 0
    }
    /// The room darkens behind the fighters while a big skill runs.
    private func dim(_ depth: CGFloat, for time: TimeInterval) {
        guard !reduceMotion else { return }
        world.childNode(withName: "dim")?.removeFromParent()
        let s = SKSpriteNode(color: UIColor(red: 0.04, green: 0.02, blue: 0.08, alpha: 1), size: CGSize(width: size.width + 60, height: size.height + 60))
        s.name = "dim"; s.position = CGPoint(x: size.width / 2, y: size.height / 2); s.zPosition = 20; s.alpha = 0
        world.addChild(s)
        s.run(.sequence([.fadeAlpha(to: depth, duration: 0.12), .wait(forDuration: time), .fadeOut(withDuration: 0.25), .removeFromParent()]))
    }

    // MARK: marks of the states that last
    private func refreshAuras(_ u: Unit) {
        var floor: [String] = [], round: [String] = []
        let add = { (on: Bool, name: String, list: inout [String]) in if on { list.append(name) } }
        if u.side == .foe {
            add(u.burn > 0, "burn", &round); add(u.burn > 60, "burn_mark", &floor)
            add(clock < u.dazedUntil, "stun", &round)
            if clock < u.focusUntil { round.append("focus") } else { add(clock < u.markUntil, "mark", &round) }
        } else {
            add(clock < u.stunUntil || u.sealedBy != nil, "stop_on", &round)
            add(clock < u.tauntUntil, "taunt_on", &floor)
            add(u.sewn && u.shield > 0, "thread_ring", &floor)
            add(u.burn > 0, "burn", &round); add(u.dodges > 0, "evade", &round); add(u.nextBonus > 1, "bless", &round)
            add(clock < u.buffUntil, "song", &round); add(clock < u.hasteUntil, "haste", &round); add(u.regenLeft > 0, "regen", &round)
        }
        let want = floor + round.prefix(3)                      // more than three round one body cannot be told apart
        for (name, n) in u.auras where !want.contains(name) {
            u.auras[name] = nil
            n.run(.sequence([.fadeOut(withDuration: 0.15), .removeFromParent()]))
        }
        for name in want where u.auras[name] == nil {
            guard let sheet = FxArt.sheet(name) else { continue }
            let n = FxNode(sheet, front: 0.5, back: -0.5)
            n.loop(still: reduceMotion); n.alpha = 0; n.run(.fadeIn(withDuration: 0.12))
            world.addChild(n); u.auras[name] = n
        }
        placeAuras(u)
    }
    private func placeAuras(_ u: Unit) {
        for (name, n) in u.auras {
            n.position = name == "stun" || name == "mark" ? head(u) : feet(u)
            n.zPosition = u.node.zPosition
        }
    }
    private func dropAuras(_ u: Unit) {
        u.auras.values.forEach { $0.removeFromParent() }
        u.auras = [:]
    }

    // MARK: effects of skills that need more than one line
    /// Strength gathers in the hand (or round the feet) and is gone when the skill begins.
    private func chargeFx(_ u: Unit, endsIn t: TimeInterval) {
        u.charged = true
        guard !reduceMotion, let name = FxBook.charge(voice(u), grown: u.grown) else { return }
        // The guest may still be hopping back: the hand is taken where it will be.
        let p = hand(u), off = CGPoint(x: u.home.x - u.x, y: u.home.y - u.y)
        fx(name, at: CGPoint(x: p.x + off.x, y: p.y + off.y), endsIn: name.hasPrefix("dragon") ? Self.inhale : t)
        if u.spec.id == "hunter", u.grown, let f = pickTarget(for: u) { fx("hunter_aim", at: chest(f), endsIn: t) }
    }
    /// 후렴: the lines of music run over the whole party.
    private func songFx(_ u: Unit, _ team: [Unit]) {
        let left = (team.map { $0.x }.min() ?? u.x) - 40, right = (team.map { $0.x }.max() ?? u.x) + 60
        let y = center(of: team).y
        fx("bard_chime", at: feet(u))
        if u.grown { fx("bard_door", at: CGPoint(x: (left + right) / 2, y: y + 8)) }
        ult("bard", at: CGPoint(x: (left + right) / 2 - 10, y: y + 36), foot: CGPoint(x: 32, y: 34), u.grown ? 3.667 : 3, per: 0.075, from: 1)
    }
    /// 노 젓기: the wave starts at the oar and runs to the farthest foe it reaches.
    private func waveFx(_ u: Unit, over hit: [Unit]) {
        guard let far = hit.map({ $0.x }).max(), !hit.isEmpty else { return }
        let from = CGPoint(x: u.x + 26, y: u.y - 4), y = center(of: hit).y - 4
        let way = far - 30 - from.x, k: CGFloat = u.grown ? 3.667 : 3
        ult("ferryman_a", at: from, foot: CGPoint(x: 32, y: 53), k, per: 0.055, from: 1, fly: Self.castLead["ferryman"]!) { t in CGPoint(x: from.x + 30 + way * t, y: from.y + (y - from.y) * t) }
    }

    /// 꿰매기: the thread runs from the needle to just below the waist. Drawn 100 pt long.
    private func tailorThreadFx(from u: Unit, to a: Unit) {
        guard !reduceMotion, u.alive, a.alive else { return }
        let tip = hand(u), d = CGPoint(x: a.x + 4 - tip.x, y: a.y + a.spec.top * 0.3 - tip.y), way = hypot(d.x, d.y)
        guard way > 20 else { return }
        fx("tailor_thread", at: tip, turn: atan2(d.y, d.x), stretch: way / 100)
    }
    /// 한 모금 불: from the mouth to behind the last foe. Drawn 256 pt long.
    private func dragonBreathFx(_ u: Unit, to live: [Unit]) {
        guard let far = live.map({ $0.home.x }).max() else { return }
        var sum: CGFloat = 0
        for f in live { sum += f.home.y + chest(f).y - f.y }
        let y = sum / CGFloat(live.count)
        dim(0.3, for: 0.8)
        after(Self.inhale) { [weak self] in
            guard let self, u.alive else { return }
            let mouth = self.cutPoint(u, GuestArt.hand["dragon_mouth"] ?? .zero), d = CGPoint(x: far + 26 - mouth.x, y: y - mouth.y)
            // The flame is 107 dots long at most: it leaves the mouth and rolls on over the foes.
            let k: CGFloat = u.grown ? 3 : 2.667, go = max(0, hypot(d.x, d.y) - 106 * k), a = atan2(d.y, d.x)
            self.ult("dragon_a", at: mouth, foot: CGPoint(x: 10, y: 65), k, per: 0.062, turn: a, fly: 0.44) { t in
                let g = min(1, max(0, (t * 0.44 - 0.14) / 0.3)) * go; return CGPoint(x: mouth.x + cos(a) * g, y: mouth.y + sin(a) * g)
            }
        }
    }

    // MARK: effects of boss and elite moves
    /// Things that are on their way before the move lands: spit, breath, spores.
    private func leadFx(_ u: Unit, _ t: Tell) {
        let cue = { (key: String, before: TimeInterval, body: () -> Void) in
            if t.left <= before, t.left > 0, t.cued.insert(key).inserted { body() }
        }
        switch t.move.name {
        case "브레스":
            let mouth = CGPoint(x: u.x - 92, y: u.y + 76)
            cue("inhale", 0.82) { fx("boss_dragon_king_inhale", at: mouth, flip: true) }
            cue("breath", 0.22) {
                let up = t.targets.filter { $0.alive }
                guard let far = up.map({ $0.x }).min() else { return }
                let d = CGPoint(x: far - 34 - mouth.x, y: center(of: up).y + 44 - mouth.y)
                dim(0.4, for: 0.7)
                fx("boss_dragon_king_breath", at: mouth, flip: true, turn: atan2(-d.y, -d.x), stretch: hypot(d.x, d.y) / 230)
            }
        case "포자":
            cue("puff", 0.3) { fx("boss_mushroom_lord_puff", at: CGPoint(x: u.x - 20, y: u.y + 96), flip: true) }
        case "산성 침", "산성 안개":
            cue("glob", 0.34) { for a in t.targets where a.alive { lob("boss_ant_queen_glob", from: CGPoint(x: u.x - 62, y: u.y + 78), to: CGPoint(x: a.x + 4, y: a.y + 44), height: 60, time: 0.34) } }
        case "지원 사격":
            cue("bomb", 0.4) { for q in t.places { let p = stand(q, .foe); lob("boss_nol_captain_bomb", from: CGPoint(x: u.x - 56, y: u.y + 104), to: CGPoint(x: p.x, y: p.y + 10), height: 34, time: 0.4) } }
        case "연막탄", "폭탄 투척":
            cue("smoke", 0.4) { for a in t.targets where a.alive { lob("boss_nol_captain_bomb", from: CGPoint(x: u.x - 56, y: u.y + 104), to: CGPoint(x: a.x, y: a.y + 20), height: 50, time: 0.4) } }
        case "날갯짓":
            cue("wing", 0.25) { shake(4); dim(0.25, for: 0.4) }
        case "어둠의 파도", "자정의 종", "새벽 종":
            cue("dark", 0.4) { dim(0.35, for: 0.7) }
        case "닫히는 문":
            cue("door", 0.6) { dim(0.45, for: 0.9) }
        case "새끼 늑대":
            cue("howl", 0.1) { fx("boss_howl", at: feet(u), flip: true) }
        default: break
        }
    }
    /// The boss starts to run at the target.
    private func runUpFx(_ u: Unit, _ t: Tell) {
        guard ["돌격", "돌진", "뿔 들이받기", "땅 가르기"].contains(t.move.name) else { return }
        fx("boss_orc_chief_dust", at: feet(u), flip: true)
        u.trail = UIColor(red: 0.85, green: 0.25, blue: 0.2, alpha: 1); u.trailAt = 0
    }
    private func landFx(_ u: Unit, _ m: BossMove, on hit: [Unit]) {
        hitStop(m.isHeavy ? 0.1 : 0.07)
        switch m.name {
        case "내려치기", "깔아뭉개기", "점액 튀기기": for a in hit { fx("boss_slime_king_slam", at: feet(a), flip: true) }
        case "방패 베기", "처형 베기", "이름 지우기", "붉은 줄 긋기", "막 내리기", "은쟁반 휘두르기": if let a = hit.first { fx("boss_skeleton_captain_sweep", at: feet(a), flip: true) }
        case "산성 침", "산성 안개": for a in hit { fx("boss_ant_queen_spit", at: feet(a), flip: true) }
        case "포자", "균사 묶기": for a in hit { fx("boss_mushroom_lord_spore", at: feet(a), flip: true) }
        case "돌격", "돌진", "뿔 들이받기", "땅 가르기": for a in hit { fx("boss_orc_chief_crash", at: CGPoint(x: a.x + 8, y: a.y), flip: true) }
        case "브레스": for a in hit { fx("boss_dragon_king_burn", at: feet(a), flip: true) }
        case "촉수", "어둠의 파도", "실 묶기", "이불 덮기": for a in hit { fx("boss_abyss_being_grab", at: feet(a), flip: true) }
        default: for a in hit where u.spec.isBoss { fx("boss_" + BossMove.look(u.spec.id) + "_hit", at: chest(a), flip: true) }
        }
    }

    // MARK: a wish came true: the guest's strongest picture on the guest
    private static let motifs: [String: String] = [
        "tailor": "tailor_sew2", "giant": "giant_slam2", "potter": "potter_bond", "bathkeeper": "bathkeeper_water2", "witch": "witch_circle2", "librarian": "librarian_mark2",
        "ferryman": "ferryman_crash", "cook": "cook_rescue", "bard": "bard_song2", "clockmaker": "clockmaker_wind2", "guide": "guide_lights", "courier": "haste_up", "rabbit": "rabbit_veil"]
    private func bondMotif(_ g: Unit) {
        if let name = Self.motifs[g.spec.id] { return fx(name, on: g) }
        let burst = ["swordsman": "swordsman_bond", "hunter": "hunter_burst", "dragon": "dragon_burst2"]
        if let name = burst[g.spec.id] { fx(name, at: chest(g)) }
    }

    /// Loads the pictures of this fight, so that nothing is decoded in the middle of it.
    private func prepareFx(_ party: [PartyMember], _ foes: [String], _ elite: String?, _ rules: Set<String>) {
        let seats = party.seats
        let guests = party.enumerated().map { i, m in (voice: m.id == "innkeeper" ? (seats[i] < 2 ? "innkeeper_key" : "innkeeper_lantern") : m.id, mayGrow: m.hoped || m.grown) }
        var all = Set(foes)
        let bosses = all.filter { Self.specs[$0]?.isBoss == true }
        for b in bosses { for p in [false, true] { for n in 1...BossMove.cycle(b) { for m in BossMove.turn(b, phase2: p, n: n) where !m.minion.isEmpty { all.insert(m.minion) } } } }
        if bosses.contains("slime_king") { all.insert("slime") }
        FxArt.prepare(FxBook.needed(guests: guests, foes: all, bosses: bosses, themes: SkillBook.themeCounts(party.map { $0.id }, cards: Array(rules)), rules: rules, elite: elite))
    }

    // MARK: synergy effects
    private func synFx(_ id: String, at u: Unit, name: String) {
        flash(name); FightSound.cue("synergy", volume: 0.5, gap: 1.2)
        let team = allies.filter { $0.alive }, middle = center(of: team)
        switch id {
        case "dash":
            fx("syn_dash_wind", at: middle)
            for (i, a) in team.enumerated() { fx("syn_dash", on: a, delay: 0.1 + 0.07 * Double(i)) }
        case "bastion":
            fx("syn_bastion_ring", at: middle)
        case "warmth":                                          // after the wall when both come at once
            let wait = has(.wall, 2) ? 0.7 : 0
            fx("syn_warmth_fire", at: CGPoint(x: middle.x, y: middle.y - 14), delay: wait)
            for a in team { fx("syn_warmth", on: a, delay: wait + 0.1 + Double(abs(a.x - middle.x)) / 420) }
        case "blaze": fx("syn_blaze", at: feet(u))
        default: fx("syn_" + id, on: u)
        }
    }

    /// Dotted line between two mates. Stays on for the whole fight at 25% and brightens when its synergy fires.
    private func linkFx(_ a: Unit, _ b: Unit, name: String) {
        guard let sheet = FxArt.sheet("link") else { return }
        let p = a.home, q = b.home, len = max(20, hypot(q.x - p.x, q.y - p.y)), pieces = max(1, Int((len / 80).rounded()))
        let line = SKNode(), step = len / CGFloat(pieces)
        for i in 0..<pieces {                                   // one piece is 80 pt long and joins the next
            let n = FxNode(sheet, front: 0, back: 0)
            n.position.x = CGFloat(i) * step; n.xScale = step / 80; n.loop(still: reduceMotion)
            line.addChild(n)
        }
        line.position = CGPoint(x: p.x, y: p.y + 4); line.zRotation = atan2(q.y - p.y, q.x - p.x)
        line.zPosition = min(a.node.zPosition, b.node.zPosition) - 0.8
        world.addChild(line)                                    // bright for the first 1.5s, then settles to 25%
        line.run(.sequence([.wait(forDuration: 1.5), .fadeAlpha(to: 0.25, duration: 0.5)]), withKey: "glow")
        links.append((name, line, len))
    }

    // 재단사 and 용 (art-src/battle-preview/SKILL_SAMPLES_HANDOFF.md). The wind-up is drawn first; ward and damage come on the hit cut.
    private static let sewPose: TimeInterval = 0.1, sewLead: TimeInterval = 0.35         // needle up / ward is given
    private static let inhale: TimeInterval = 0.22, breathLead: TimeInterval = 0.5       // flame starts / damage

    /// Cut shown at `t` seconds of these two skills; nil = over.
    private static func skillCut(_ id: String, _ t: TimeInterval) -> String? {
        if id == "tailor" { return t < 0.05 ? "b_tailor_attack_0" : t < sewPose ? "b_tailor_attack_1" : t < sewLead + 0.05 ? "b_tailor_attack_2" : t < 0.55 ? "b_tailor_attack_3" : nil }
        return t < inhale / 2 ? "b_dragon_attack_0" : t < inhale ? "b_dragon_attack_1" : t < 0.7 ? "b_dragon_attack_2" : t < 0.82 ? "b_dragon_attack_3" : nil
    }

    /// A synergy fired: light its HUD name and brighten its link line.
    private func flash(_ name: String) {
        litSynergies.insert(name)
        run(.sequence([.wait(forDuration: 0.8), .run { [weak self] in self?.litSynergies.remove(name) }]), withKey: "lit_" + name)
        for l in links where l.name == name {
            l.node.run(.sequence([.fadeAlpha(to: 1, duration: 0.1), .wait(forDuration: 0.5), .fadeAlpha(to: 0.25, duration: 0.4)]), withKey: "glow")
            guard !reduceMotion else { continue }              // a line of light runs from one partner to the other
            let ray = SKSpriteNode(color: Self.rays[name] ?? .white, size: CGSize(width: l.length, height: 3))
            ray.anchorPoint = CGPoint(x: 0, y: 0.5); ray.xScale = 0; ray.zPosition = 0.2; ray.blendMode = .add
            l.node.addChild(ray)
            ray.run(.sequence([.scaleX(to: 1, duration: 0.18), .wait(forDuration: 0.12), .fadeOut(withDuration: 0.2), .removeFromParent()]))
        }
    }

    // MARK: synergies of four and five
    private var five: InnTheme? { InnTheme.allCases.first { has($0, 5) } }
    private var fiveOn = false, soaked: CGFloat = 0, pulseLeft: TimeInterval = 3, hearthUsed = false, scenes = 0, stoodWave = -1, leaping = false, mended: [(at: TimeInterval, unit: Unit)] = []

    private func resetFive() { fiveOn = five != nil; soaked = 0; pulseLeft = 3; hearthUsed = false; scenes = 0; stoodWave = -1; leaping = false; mended = [] }

    /// Every step of the fight: wards that come back (방벽 4) and the scene of a synergy of five: at the start of every wave, then on its own time.
    private func tickFive(_ dt: TimeInterval) {
        for m in mended where m.at <= clock && m.unit.alive { ward(m.unit, m.unit.maxHp * SynTune.wall4, quiet: true); fx("syn_bastion", on: m.unit); pop("다시 세움", at: m.unit, .cyan) }
        mended.removeAll { $0.at <= clock }
        guard let t = five, foes.contains(where: { $0.alive }) else { return }
        pulseLeft -= dt
        guard pulseLeft <= 0 else { return }
        pulseLeft = SynTune.fiveEvery
        let team = allies.filter { $0.alive }
        greatScene(t)
        switch t {
        case .wall:
            for a in team { ward(a, a.maxHp * SynTune.ward5, quiet: true) }
            after(Self.land(t)) { [weak self] in
                guard let self else { return }
                self.strikeAll(SynTune.wardHit5 * self.damageBonus + self.soaked, stop: 0, color: .cyan); self.soaked = 0
            }
        case .step:
            for a in team { gain(a, a.manaMax) }
            after(Self.land(t)) { [weak self] in if let self { self.strikeAll(SynTune.stopHit5 * self.damageBonus, stop: SynTune.stop5, color: .systemYellow) } }
        case .warm:
            for a in team { restore(a, a.maxHp * SynTune.hearth5, from: nil, quiet: true) }
            for f in foes where f.alive { ult("lantern_b", at: feet(f), foot: Self.ground, 2.667, per: 0.07, from: 1, delay: Self.land(t) - 0.07) }
            after(Self.land(t)) { [weak self] in
                guard let self else { return }
                self.strikeAll(SynTune.hearthHit5 * self.damageBonus + self.soaked, stop: 0, color: .orange); self.soaked = 0; self.shake(8)
            }
        case .ember:
            after(Self.land(t)) { [weak self] in
                guard let self else { return }
                self.strikeAll(SynTune.blaze5 * self.damageBonus, stop: 0, color: .orange)
                for f in self.foes where f.alive { self.ignite(f, 6) }
            }
        }
    }

    private func strikeAll(_ dmg: CGFloat, stop: TimeInterval, color: UIColor) {
        for f in foes where f.alive {
            let k = f.spec.isBoss ? SynTune.bossHalf : 1
            if stop > 0 { f.busy = max(f.busy, stop * Double(k)); f.pending = nil; f.dazedUntil = max(f.dazedUntil, clock + stop * Double(k)) }
            // nothing ordinary lives through a great scene; a red-door elite loses at least half of its life
            let least = f.spec.isBoss ? 0 : f.elite != nil ? f.maxHp * SynTune.eliteHit5 : f.hp + f.shield
            hurt(f, max(dmg * k, least), from: nil, chain: 9, color: color)
        }
    }

    /// The first time in a fight: the room goes dark and the name stands large in the middle.
    private var awakeAt: TimeInterval = -9
    private func awaken() {
        guard let t = five else { return }
        awakeAt = clock
        dim(0.6, for: 1.3); InnHaptic.fire(.phase); FightSound.cue("synergy", volume: 0.9, major: true)
        for (i, line) in [t.name + " 다섯", t.fiveName].enumerated() {
            let l = SKLabelNode(text: line), tint = Self.rays[t.name] ?? .white
            l.fontName = InnFont.labelName; l.fontSize = i == 0 ? 15 : 34; l.fontColor = i == 0 ? .white : tint
            l.position = CGPoint(x: size.width / 2, y: size.height * 0.64 + (i == 0 ? 38 : 0)); l.zPosition = 1000; l.alpha = 0; l.setScale(reduceMotion ? 1 : 1.6)
            world.addChild(l)
            l.run(.sequence([.wait(forDuration: 0.1 + 0.12 * Double(i)), .group([.fadeIn(withDuration: 0.12), .scale(to: 1, duration: 0.16)]), .wait(forDuration: 1.1), .fadeOut(withDuration: 0.3), .removeFromParent()]))
        }
        for (i, a) in allies.filter({ $0.alive }).enumerated() { fx(Self.fiveBody[t] ?? "syn_dash", on: a, delay: 0.25 + 0.08 * Double(i)) }
        run(.sequence([.wait(forDuration: 0.25), .run { [weak self] in self?.shake(9) }]))
    }
    private static let fiveBody: [InnTheme: String] = [.ember: "ember_catch", .wall: "syn_bastion", .step: "syn_dash", .warm: "syn_warmth"]

    /// The pieces of the picture land on the foes this long after it appears.
    /// 발걸음 takes its time: a long hush with everything standing still, then all at once.
    private static func land(_ t: InnTheme) -> TimeInterval { t == .step ? 1.1 : 0.45 }
    /// Loads the picture and draws it once, nearly invisible: the first use of its shader would otherwise stop the fight for a moment.
    private func warmUpFive() {
        guard let t = five, let art = UltArt.five(t) else { return }
        let s = SKSpriteNode(texture: art.whole, size: CGSize(width: 48, height: 27)); s.shader = UltArt.shader(t); s.alpha = 0.01; s.zPosition = 1; s.position = CGPoint(x: 60, y: 60)
        world.addChild(s); s.run(.sequence([.wait(forDuration: 0.5), .removeFromParent()]))
        if let b = art.bits.first { let p = SKSpriteNode(texture: b.texture, size: b.size); p.alpha = 0.01; p.position = s.position; world.addChild(p); p.run(.sequence([.wait(forDuration: 0.5), .removeFromParent()])) }
    }
    /// The painted picture of a synergy of five (UltArt.five): it stands over the fighters, flickers, and its loose pieces fall, one on every foe.
    private func cover(_ t: InnTheme, over live: [Unit]) {
        guard let art = UltArt.five(t) else { return }
        world.childNode(withName: "cover")?.removeFromParent()
        let k = max((size.width + 24) / 384, (size.height + 24) / 216), stay: TimeInterval = t == .step ? 2.2 : 1.7
        let holder = SKNode(); holder.name = "cover"; holder.alpha = 0; world.addChild(holder)
        let picture = SKSpriteNode(texture: art.whole, size: CGSize(width: 384 * k, height: 216 * k))
        picture.position = CGPoint(x: size.width / 2, y: size.height / 2); picture.zPosition = 425      // over the fighters for as long as it lasts
        if !reduceMotion { picture.shader = UltArt.shader(t) }
        holder.addChild(picture)
        for u in allies + live {                                 // no bars floating over the picture
            u.overhead?.run(.sequence([.fadeOut(withDuration: 0.1), .wait(forDuration: stay), .fadeIn(withDuration: 0.25)]), withKey: "cover")
        }
        holder.run(.sequence([.fadeIn(withDuration: 0.1), .wait(forDuration: stay), .fadeOut(withDuration: 0.25), .removeFromParent()]))
        guard !reduceMotion, !art.bits.isEmpty else { return }
        let piece = { (b: UltArt.Bit, z: CGFloat) -> SKSpriteNode in
            let s = SKSpriteNode(texture: b.texture, size: CGSize(width: b.size.width * k, height: b.size.height * k)); s.zPosition = z; holder.addChild(s); return s
        }
        let left = picture.position.x - 192 * k, top = picture.position.y + 108 * k
        let picked = { (b: UltArt.Bit) -> CGPoint in CGPoint(x: left + (b.at.x + b.size.width / 2) * k, y: top - (b.at.y + b.size.height / 2) * k) }
        if t == .step {                                          // the night stands still: pieces only tremble, then time lets go and all of them shoot into the foes; the light of our footsteps keeps running
            let go = CGFloat(Self.land(t)) - 0.16
            for (i, b) in art.bits.enumerated() {
                let s = piece(b, b.gold ? 426 : 440), at = picked(b), v = CGFloat.random(in: 520...900), to = live.isEmpty ? CGPoint(x: size.width + 80, y: at.y) : chest(live[i % live.count])
                s.position = at
                s.run(.sequence([.customAction(withDuration: b.gold ? stay + 0.4 : TimeInterval(go) + 0.16) { n, e in
                    if e < go { n.position = CGPoint(x: at.x + (Int(e * 30 + CGFloat(i)) % 2 == 0 ? 1 : -1) * k * 0.5, y: at.y); return }
                    if b.gold { n.position = CGPoint(x: (at.x + v * (e - go) + 40).truncatingRemainder(dividingBy: self.size.width + 80) - 40, y: at.y); return }
                    let g = min(1, (e - go) / 0.16); n.position = CGPoint(x: at.x + (to.x - at.x) * g * g, y: at.y + (to.y - at.y) * g * g)
                }, .removeFromParent()]))
            }
            run(.sequence([.wait(forDuration: Self.land(t)), .run { [weak self] in self?.shake(10) }]))
            return
        }
        if t == .wall {                                          // the inn stands still; from the glowing edge of its barrier crystals keep pouring into the foes, like the beams of 불씨
            let shards = art.bits.filter { $0.shard }, sparks = art.bits.filter { !$0.shard }, mouths = [CGPoint(x: 141, y: 84), CGPoint(x: 147, y: 115), CGPoint(x: 144, y: 152)]
            guard !shards.isEmpty else { return }
            let fly: TimeInterval = 0.34, first = Self.land(t) - fly
            for i in 0..<34 {
                let b = i % 3 == 2 && !sparks.isEmpty ? sparks[i % sparks.count] : shards[(i * 3) % shards.count], m = mouths[i % 3], s = piece(b, 440)
                let from = CGPoint(x: left + m.x * k, y: top - (m.y + .random(in: -10...10)) * k)
                let aim = i % 2 == 0 && !live.isEmpty ? chest(live[(i / 2) % live.count]) : CGPoint(x: size.width * 0.8, y: .random(in: size.height * 0.2...size.height * 0.8))
                let far = CGPoint(x: size.width + 60, y: from.y + (aim.y - from.y) * (size.width + 60 - from.x) / max(60, aim.x - from.x)), whole = fly * Double((far.x - from.x) / max(60, aim.x - from.x))
                s.position = from; s.isHidden = true
                s.run(.sequence([.wait(forDuration: first + 0.042 * Double(i)), .unhide(), .move(to: far, duration: min(0.9, whole)), .removeFromParent()]))
            }
            run(.sequence([.wait(forDuration: Self.land(t)), .run { [weak self] in self?.shake(10) }]))
            return
        }
        if t == .warm {                                          // light wells up from the floor and never comes down
            for (i, b) in (art.bits + art.bits.filter { $0.gold }).enumerated() {
                let s = piece(b, i % 3 == 0 ? 440 : 426), v = CGFloat.random(in: 60...150), span = size.height + 80, late = i >= art.bits.count
                let at = late ? CGPoint(x: .random(in: 0...size.width), y: .random(in: -20...size.height)) : picked(b)
                s.position = at
                s.run(.customAction(withDuration: stay + 0.4) { n, e in
                    n.position = CGPoint(x: at.x + sin(e * 3 + CGFloat(i)) * 8, y: (at.y + 40 + v * e).truncatingRemainder(dividingBy: span) - 40)
                })
            }
            return
        }
        for (i, b) in art.bits.enumerated() {                    // each one starts where it was painted; sparks of a fire rise, everything else falls
            let s = piece(b, 426), up = t == .ember && b.size.width * b.size.height < 60, v = CGFloat.random(in: up ? 50...110 : 190...330)
            let x = left + (b.at.x + b.size.width / 2) * k, y0 = top - (b.at.y + b.size.height / 2) * k, span = size.height + 80
            s.position = CGPoint(x: x, y: y0)
            s.run(.customAction(withDuration: stay + 0.4) { n, e in
                var y = y0 + (up ? v : -v) * e
                while y < -40 { y += span }; while y > span - 40 { y -= span }
                n.position = CGPoint(x: x + (up ? sin(e * 3 + CGFloat(i)) * 8 : 0), y: y)
            })
        }
        let big = art.bits.prefix(4)
        for (i, f) in live.enumerated() {
            let b = big[big.startIndex + i % big.count], s = piece(b, 440), to = chest(f), from = CGPoint(x: to.x - 40, y: size.height + 60)
            s.setScale(1.5); s.position = from
            s.run(.sequence([.wait(forDuration: 0.08), .customAction(withDuration: Self.land(t) - 0.08) { n, e in
                let g = e / CGFloat(Self.land(t) - 0.08); n.position = CGPoint(x: from.x + (to.x - from.x) * g, y: from.y + (to.y - from.y) * g * g)
            }, .removeFromParent()]))
        }
        run(.sequence([.wait(forDuration: Self.land(t)), .run { [weak self] in self?.shake(10) }]))
    }

    /// Its own voice (tools/audio/mix_five.py): a swell that ends on the blow, then the blow. It returns with every wave, so only the first of a fight is at full strength.
    private func fiveSound(_ t: InnTheme) {
        let level: Float = scenes == 0 ? 1 : 0.7
        scenes += 1
        FightSound.play(.cast, "five_" + t.rawValue, lead: seconds(Self.land(t) + (speed == 0 ? 0.07 : 0)), level: level)      // hitStop holds the picture for a moment
        run(.sequence([.wait(forDuration: Self.land(t)), .run { FightSound.play(.burst, "five_" + t.rawValue, level: level) }]))
    }

    /// The great scene over the whole room: the painted picture of the group.
    private func greatScene(_ t: InnTheme) {
        flash(t.name); if clock - awakeAt > 2 { news = [t.fiveName + "!"]; newsLeft = 1.4 }      // its name already stands large in the middle at the start of the fight
        shake(8); hitStop(0.07); InnHaptic.fire(.phase); fiveSound(t)
        dim(0.55, for: t == .step ? 2.1 : 1.6)
        let team = allies.filter { $0.alive }, live = foes.filter { $0.alive }
        switch t {
        case .ember:
            cover(.ember, over: live)
            for f in live { ult("dragon_b", at: feet(f), foot: CGPoint(x: 62, y: 118), 1.333, per: 0.07, from: 2, delay: Self.land(t) - 0.05) }
        case .wall:
            cover(.wall, over: live)
            for (i, a) in team.enumerated() { fx("syn_bastion", on: a, delay: 0.06 * Double(i)) }
            for f in live { ult("potter", at: chest(f), foot: Self.middle, 2, per: 0.1, from: 9, delay: Self.land(t)); fx("syn_shard", on: f, delay: Self.land(t) + 0.05) }      // only the cuts where it flies apart
        case .step:
            cover(.step, over: live)
            for f in live { f.busy = max(f.busy, Self.land(t)); f.pending = nil; ult("clockmaker", at: chest(f), foot: Self.middle, 1.667, per: 0.11, from: 3, delay: 0.15) }
            for (i, a) in team.enumerated() { fx("syn_dash", on: a, delay: 0.05 * Double(i)) }
        case .warm:
            cover(.warm, over: live)
            for (i, a) in team.enumerated() { fx("syn_warmth", on: a, delay: 0.06 * Double(i)); fx("cook_rescue", on: a, delay: 0.2) }
        }
    }

    // MARK: synergy helpers
    private func shieldBroke(_ u: Unit) {
        u.shieldBrokeUntil = clock + 1.2; FightSound.cue("ward_break", volume: 0.5)
        fx("ward_break", on: u)
        if u.sewn, u.alive, u.mended < 2, rules.contains("pc_mend"), ally("potter") != nil { u.mended += 1; ward(u, u.maxHp * 0.06, quiet: true); fx("potter_ward", on: u) }      // 깨져도 본전
        if u.sewn { u.sewn = false; fx("thread_break", on: u) }      // only a ward that 재단사 sewed comes apart in threads
        if u.spec.id == "potter", u.grown { gain(u, 40); fx("potter_bond", on: u) }       // 도공 인연
        if has(.wall, 3) {
            synFx("shard", at: u, name: InnTheme.wall.name)
            if has(.wall, 4), u.mendedWave != wave { u.mendedWave = wave; mended.append((clock + SynTune.again, u)) }      // 방벽 4
            needleBurst(from: u, name: "파편!", count: 2, dmg: SynTune.shard * damageBonus, color: UIColor(red: 0.85, green: 0.6, blue: 0.4, alpha: 1))
        }
        if rules.contains("sc_needle") { synFx("needle", at: u, name: InnTheme.wall.name); needleBurst(from: u, name: "바늘!", count: 3, dmg: 5 * damageBonus, color: .cyan, stunFor: 0.3) }
    }

    /// 토끼 스킬 leaves sure dodges. Returns true when the hit is avoided.
    private func tryDodge(_ u: Unit, attacker: Unit) -> Bool {
        guard u.dodges > 0 else { return false }
        u.dodges -= 1
        if u.spec.id == "rabbit" { tonight.dodged += 1 }
        pop("회피", at: u, .white); FightSound.cue("dodge", volume: 0.5, gap: 0.2); fx("dodge", on: u)
        if rules.contains("pc_brave"), u.spec.id == "rabbit", clock >= braveAt, attacker.alive, let g = ally("giant") {      // 간 큰 토끼
            braveAt = clock + 2; pop("내 친구를!", at: g, .yellow); fx("giant_spike", at: feet(attacker)); hurt(attacker, power(g) * 3, from: g, chain: 0)
        }
        return true
    }

    private func onFoeDown(_ u: Unit, by: Unit?) {
        kills += 1
        if u.strong { strongGold += NightLevel.strongGold; pop("+\(NightLevel.strongGold)G", at: u, .systemYellow) }
        streak = clock - streakAt < 2.5 ? streak + 1 : 1; streakAt = clock
        if streak >= 2 {                                       // one sign at a time: the next one takes its place
            world.childNode(withName: "streak")?.removeFromParent()
            let l = band("\(streak)연속"); l.name = "streak"
            l.position = CGPoint(x: u.x, y: min(size.height - 100, u.y + u.spec.top + 26)); l.zPosition = 940; world.addChild(l)
            l.run(.sequence([.scale(to: reduceMotion ? 1 : 1.35, duration: 0.07), .scale(to: 1, duration: 0.1), .wait(forDuration: 0.5), .fadeOut(withDuration: 0.2), .removeFromParent()]))
            FightSound.cue("streak\(min(4, streak))", volume: 0.5, gap: 0.1)
        }
        if let k = by, k.side == .ally { lastKiller = k.spec.id }
        if firstKiller == nil, let k = by, k.side == .ally { firstKiller = k; if rules.contains("k_first") { pop("첫 손님", at: k, .yellow) } }
        if rules.contains("x_blood") { if bloodWave != wave { bloodWave = wave; bloodN = 0 }; bloodN += 1; if bloodN <= 3 { for a in allies where a.alive { restore(a, a.maxHp * 0.04, from: nil) } } }   // 붉은 계약
        if by?.spec.id == "swordsman", !foes.contains(where: { $0.alive }) { fulfil("swordsman") }
        if u.focusUntil > clock {
            if let g = ally("guide"), g.grown { for (i, a) in allies.filter({ $0.alive }).enumerated() { gain(a, 15); fx("guide_lights", on: a, delay: 0.1 * Double(i)) }; pop("마나 +15", at: g, .systemBlue) }
        }
        if let k = by, k.side == .ally {
            if rules.contains("cc_relay") { for a in allies where a.alive { a.relayReady = true }; pop("이어달리기", at: k, .yellow) }
        }
        if rules.contains("sc_fire"), u.burn > 0 {
            for f in foes.filter({ $0.alive && $0 !== u }).sorted(by: { dist($0.spot, u.spot) < dist($1.spot, u.spot) }).prefix(2) { ignite(f, 5); pop("옮겨붙음", at: f, .orange) }   // 옮겨붙는 불
        }
        if has(.ember, 3), u.burn > 0 {                        // 불씨 3: a burning foe bursts
            chainN += 1; chainText = "연쇄 ×\(chainN)"
            pop("폭발!", at: u, .orange); synFx("blaze", at: u, name: InnTheme.ember.name)
            FightSound.play(.land, "dragon")
            let origin = u.spot
            shake(5); hitStop(0.06)
            for f in foes where f.alive && f !== u && dist(f.spot, origin) <= 150 {       // embers jump over, and burst there
                lob("ember_glob", from: chest(u), to: chest(f), height: 46, time: 0.3)
                after(0.3) { [weak self] in
                    guard let self, f.alive else { return }
                    self.fx("ember_catch", at: self.chest(f))
                    self.hurt(f, SynTune.pop * self.damageBonus, from: nil, chain: 9, color: .orange)
                    if f.alive { self.ignite(f, 3) }
                }
            }
            run(.sequence([.wait(forDuration: 1.2), .run { [weak self] in self?.chainText = ""; self?.chainN = 0 }]), withKey: "chainText")
        }
    }

    private func onAllyDown(_ u: Unit) {
        fallen += 1
        talk(allies.filter { $0.alive }.randomElement(), "fight.down", chance: 0.9)
        if rules.contains("k_quilt") { for m in allies where m.alive { ward(m, m.maxHp * 0.2) } }
        let up = allies.filter { $0.alive }
        if rules.contains("r_lastlamp"), !lampUsed, up.count == 1, allies.count > 1 { lampUsed = true; up[0].lampUntil = clock + 10; restore(up[0], up[0].maxHp * 0.3, from: nil); notice("r_lastlamp", "마지막 등불 · 10초") }
        if rules.contains("cu_lastcall") { for m in allies where m.alive { gain(m, m.manaMax) }; banner("마지막 주문!") }
    }

    private func die(_ u: Unit, by: Unit? = nil) {
        if u.spec.id == "dawn_guardian" { for a in allies where a.sealedBy === u { a.busy = 0; a.sealedBy = nil; thaw(a) } }   // 보스가 쓰러지면 봉인 해제
        clearWarning(u); u.queue = []; u.lock?.removeFromParent(); u.lock = nil
        u.alive = false; u.pending = nil; u.mana = 0
        dropAuras(u); u.sewn = false; u.trail = nil
        fx(u.side == .ally ? "fallen" : u.spec.isBoss ? "boss_down" : "poof", at: feet(u), delay: u.side == .foe && !u.spec.isBoss ? 0.12 : 0)
        if u.spec.isBoss { hitStop(0.14) }
        if u.side == .foe { onFoeDown(u, by: by) } else { onAllyDown(u) }
        u.overhead?.isHidden = true; u.swingAt = nil; u.dashTo = nil; u.shadow?.position.y = 0; if u.side == .ally { u.sprite.shader = nil }      // falls where it stands
        setPose(u, "down")
        u.node.zPosition = 0
        if u.side == .foe { FightSound.play(.down, u.spec.id) } else { FightSound.cue("fallen", volume: 0.75, gap: 0.2, major: true) }
        if u.spec.isBoss { shake(8) }
        if u.side == .foe {
            if !u.spec.isBoss { knockOut(u, from: by) }
            lastBlow(u)
        }
        u.node.run(.sequence([.wait(forDuration: max(1.1, (clip(u)?.length ?? 0) - 0.4)), .fadeOut(withDuration: 0.5), .removeFromParent()]))
    }

    // MARK: visuals
    /// 새벽 문 수호자 looks different in each phase: "p2idle", "p3idle" ...
    private func frames(_ u: Unit, _ pose: String) -> [SKTexture] {
        let now = (u.phase3 ? "p3" : u.phase2 ? "p2" : "") + pose
        return frames(spec: u.spec, u.spec.counts[now] == nil ? pose : now)
    }
    private func clip(_ u: Unit) -> MonsterArt.Clip? {
        let own = MonsterArt.clips[u.spec.art.isEmpty ? u.spec.base : u.spec.art]
        return own?[(u.phase3 ? "p3" : u.phase2 ? "p2" : "") + u.pose] ?? own?[u.pose]
    }

    /// Poses drawn with many cuts run on their own clock, bent so that the blow falls when the rules say so. Nil = the pose is over.
    private func cut(_ u: Unit, _ c: MonsterArt.Clip, of n: Int) -> Int? {
        let lead = 2.0 / 12, t = u.poseTime
        var at = t
        if u.tell != nil { at = min(t, c.wind) }                              // wound up until the move lands
        else {
            switch u.pose {
            case "idle", "walk": at = t.truncatingRemainder(dividingBy: c.length)
            case "attack":
                at = t < lead ? t / lead * c.hit : c.hit + t - lead
                if t > lead + min(0.6, c.length - c.hit) { return nil }
            case "hit":
                at = t * c.length / 0.3
                if t > 0.3 { return nil }
            case "seal", "summon", "close": if t > c.length { return nil }
            case "down": break                                              // the body waits for its own clip, see die()
            default:                                                         // boss moves run as drawn; in a phase change the boss stands still for 1.5 s
                if u.pose.hasPrefix("phase") || u.pose == "split" { at = t * max(1, c.length / 1.5) }
                if at > c.length { return nil }
            }
        }
        return c.cut(at: at, of: n)
    }

    /// Loads every pose of every unit of this fight before it starts, so no PNG is decoded in the middle of combat (wave spawn, first boss move).
    private func prewarm(_ ids: [String]) {
        var all: [SKTexture] = []
        for id in Set(ids) {
            guard let spec = Self.specs[id] else { continue }
            for pose in spec.counts.keys where !pose.hasPrefix("p3") && pose != "phase3" { all += frames(spec: spec, pose) }
        }
        SKTexture.preload(all) { }
    }

    private func frames(spec: Spec, _ pose: String) -> [SKTexture] {
        let artId = spec.art.isEmpty ? spec.base : spec.art
        let key = artId + pose
        if let t = textures[key] { return t }
        let n = spec.counts[pose] ?? 1
        let list = (0..<n).compactMap { InnArt.texture("b_\(artId)_\(pose)_\($0)") }
        if let dots = MonsterArt.table[artId]?.dots ?? (GuestArt.table[artId] == nil ? nil : GuestArt.dots), dots != 1, UIScreen.main.scale < 3 || dots != 1.5 { list.forEach { $0.filteringMode = .linear } }   // a dot is not a whole number of screen pixels
        textures[key] = list
        return list
    }

    /// Boss-only move clips (summon, breath, charge, phase2 ...). Plays once over the idle pose; silently skipped if the sheet has none.
    private static let basicPoses: Set<String> = ["idle", "walk", "attack", "attack_key", "attack_lantern", "hit", "down"]
    /// Lumière attacks with the key in the front row and the lantern in the back row (docs/game/19); everyone else uses `attack`.
    private static func attackPose(_ u: Unit) -> String {
        guard u.side == .ally, u.spec.id == "innkeeper", u.spec.counts["attack_key"] != nil else { return "attack" }   // 18컷 새 시트는 공격 한 줄뿐: 열쇠 공격 줄이 오기 전까지 같은 공격을 쓴다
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
        if let c = clip(u) {
            if let i = cut(u, c, of: list.count) { u.sprite.texture = list[i] } else { setPose(u, "idle") }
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

    /// Damage of a skill: one large number per target, hits of the same moment are added up.
    private func bigNumber(_ v: CGFloat, at u: Unit) {
        if let l = u.big, l.parent != nil, clock - u.bigAt < 0.4 { u.bigSum += v; l.text = "\(Int(u.bigSum.rounded()))"; l.removeAllActions(); l.alpha = 1; float(l, still: true); u.bigAt = clock; return }
        let l = SKLabelNode(text: "\(Int(v.rounded()))")
        l.fontName = InnFont.labelName; l.fontSize = 22; l.fontColor = UIColor(red: 1, green: 0.83, blue: 0.35, alpha: 1)
        l.position = CGPoint(x: u.x, y: wordTop(u) + 4); l.zPosition = 905; world.addChild(l)
        u.big = l; u.bigSum = v; u.bigAt = clock
        float(l, still: false)
    }
    private func float(_ l: SKLabelNode, still: Bool) {
        let jump: [SKAction] = reduceMotion ? [] : [.scale(to: 1.3, duration: 0.05), .scale(to: 1, duration: 0.1)]
        l.run(.sequence(jump + [.group([.moveBy(x: 0, y: still ? 10 : 16, duration: 0.7), .sequence([.wait(forDuration: 0.45), .fadeOut(withDuration: 0.25)])]), .removeFromParent()]))
    }
    /// Words and numbers begin above the plate; with 26 to rise they must stay under the boss bar.
    private func wordTop(_ u: Unit) -> CGFloat {
        let top = u.y + u.spec.top * u.node.yScale + (u.overhead == nil ? 18 : Plate.gap + (u.overhead?.size.height ?? 0) + 4)
        return min(top, size.height - (u.spec.isBoss ? 120 : 56))
    }

    private func pop(_ text: String, at u: Unit, _ color: UIColor, size big: CGFloat = 12) {
        let l = SKLabelNode(text: text)
        l.fontName = InnFont.labelName; l.fontSize = big; l.fontColor = color
        // Numbers may overlap a little, words may not: a word that follows another within 0.35 s starts one line higher.
        let number = text.first.map { $0.isNumber || $0 == "+" } ?? true
        if !number { u.wordStep = clock - u.wordAt < 0.35 ? (u.wordStep + 1) % 4 : 0; u.wordAt = clock }
        let top = wordTop(u), limit = size.height - 30, step = number ? 0 : CGFloat(u.wordStep) * 17
        l.position = CGPoint(x: u.x + (number ? CGFloat.random(in: -8...8) : 0), y: top + 77 <= limit || step == 0 ? top + step : top - step)
        l.zPosition = 900; world.addChild(l)
        l.run(.sequence([.group([.moveBy(x: 0, y: 26, duration: 0.7), .fadeOut(withDuration: 0.7)]), .removeFromParent()]))
    }

    // MARK: announcements. Everything important goes to the caption under the boss bar, small items to the top left.
    // One text at a time in each place, the next one waits.
    private struct News { let text: String, icon: String }
    private var showing: SKNode?, waiting: [News] = []

    private func banner(_ text: String) {
        guard phase == .fight else { return result(text) }
        guard news.last != text, news.count < 4 else { return }
        news.append(text)
        if news.count == 1 { newsLeft = 1.4 }
    }
    private func notice(_ relic: String, _ text: String) {
        let n = News(text: text, icon: (relic.hasPrefix("k_") ? "relic_" : "card_") + relic)
        if showing == nil { show(n) } else if waiting.last?.text != text, waiting.count < 4 { waiting.append(n) }
        FightSound.cue("item", volume: 0.45)
    }

    /// The last word of the night, large in the middle: the HUD is gone by then.
    private func result(_ text: String) {
        let l = SKLabelNode(text: text)
        l.fontName = InnFont.labelName; l.fontSize = 24; l.fontColor = UIColor(red: 0.95, green: 0.8, blue: 0.6, alpha: 1)
        l.position = CGPoint(x: size.width / 2, y: size.height * 0.68); l.zPosition = 1000; l.alpha = 0; world.addChild(l)
        l.run(.sequence([.fadeIn(withDuration: 0.25), .wait(forDuration: 1.1), .fadeOut(withDuration: 0.4), .removeFromParent()]))
    }

    private func show(_ news: News) {
        let holder = SKNode(), l = SKLabelNode(text: news.text)
        l.fontName = InnFont.labelName; l.fontSize = 14; l.fontColor = UIColor(red: 0.95, green: 0.8, blue: 0.6, alpha: 1)
        l.horizontalAlignmentMode = .left; l.verticalAlignmentMode = .center
        if let art = InnArt.texture(news.icon) {
            let s = SKSpriteNode(texture: art, size: CGSize(width: 22, height: 22))
            s.position.x = 11; holder.addChild(s); l.position.x = 28
        }
        holder.position = CGPoint(x: max(16, (view?.safeAreaInsets.left ?? 0) + 10), y: size.height - 46)      // under the night
        holder.addChild(l); holder.zPosition = 1000; holder.alpha = 0
        world.addChild(holder); showing = holder
        let next = SKAction.run { [weak self, weak holder] in
            guard let self, let holder, self.showing === holder else { return }
            self.showing = nil
            if !self.waiting.isEmpty { self.show(self.waiting.removeFirst()) }
        }
        holder.run(.sequence([.fadeIn(withDuration: 0.25), .wait(forDuration: waiting.isEmpty ? 1.1 : 0.7), .fadeOut(withDuration: 0.4), next, .removeFromParent()]))
    }

    // MARK: game feel (docs/game/05 §4). Everything here stays away with 동작 줄이기.
    private static let rays: [String: UIColor] = [InnTheme.ember.name: UIColor(red: 1, green: 0.55, blue: 0.25, alpha: 1), InnTheme.wall.name: UIColor(red: 0.5, green: 0.85, blue: 1, alpha: 1),
                                                  InnTheme.step.name: UIColor(red: 0.75, green: 0.95, blue: 0.6, alpha: 1), InnTheme.warm.name: UIColor(red: 1, green: 0.82, blue: 0.5, alpha: 1)]
    private var pace: CGFloat { slowLeft > 0 ? slowRate : 1 }
    private func setSpeed() { speed = halted || stopLeft > 0 ? 0 : speedMultiplier * pace }

    /// Moves in on a place and back. Skills come close together, so at most once in 1.2 s; `force` for a last blow.
    @discardableResult
    private func pushIn(on p: CGPoint, to k: CGFloat, hold: TimeInterval, force: Bool = false) -> Bool {
        guard !reduceMotion, force || clock - pushedAt > 1.2 else { return false }
        pushedAt = clock
        let near = SKAction.group([.scale(to: k, duration: 0.07), .move(to: CGPoint(x: p.x * (1 - k), y: p.y * (1 - k)), duration: 0.07)])
        let back = SKAction.group([.scale(to: 1, duration: 0.2), .move(to: .zero, duration: 0.2)])
        near.timingMode = .easeOut; back.timingMode = .easeInEaseOut
        stage.run(.sequence([near, .wait(forDuration: hold), back]), withKey: "push")
        return true
    }

    /// The last foe of a wave falls in slow motion; a boss longer and with a white flash. The last one of the night drops its gold.
    private func lastBlow(_ u: Unit) {
        let last = !foes.contains { $0.alive }
        guard last || u.spec.isBoss else { return }
        if last, wave + 1 >= encounter.waves.count { coins(from: chest(u), u.spec.isBoss ? 12 : 7) }
        guard !reduceMotion else { return }
        slowRate = 0.35; slowLeft = seconds(u.spec.isBoss ? 1 : 0.4); setSpeed()
        pushIn(on: chest(u), to: u.spec.isBoss ? 1.1 : 1.06, hold: u.spec.isBoss ? 0.25 : 0.08, force: true)
        if u.spec.isBoss {
            let s = SKSpriteNode(color: .white, size: CGSize(width: size.width + 60, height: size.height + 60))
            s.position = CGPoint(x: size.width / 2, y: size.height / 2); s.zPosition = 930; s.alpha = 0.6
            world.addChild(s); s.run(.sequence([.fadeOut(withDuration: 0.16), .removeFromParent()]))
        }
    }

    /// Thrown back the way the blow went, with a few crumbs.
    private func knockOut(_ u: Unit, from: Unit?) {
        guard !reduceMotion else { return }
        let way: CGFloat = (from.map { $0.x > u.x } ?? false) ? -1 : 1, at = chest(u)
        u.node.removeAction(forKey: "walkIn")
        let up = SKAction.moveBy(x: way * 16, y: 12, duration: 0.1), down = SKAction.moveBy(x: way * 16, y: -12, duration: 0.14)
        up.timingMode = .easeOut; down.timingMode = .easeIn
        u.node.run(.sequence([up, down]))
        for i in 0..<6 {
            let s = SKSpriteNode(color: i % 2 == 0 ? UIColor(red: 0.96, green: 0.86, blue: 0.7, alpha: 1) : UIColor(red: 0.45, green: 0.3, blue: 0.4, alpha: 1), size: CGSize(width: 4, height: 4))
            s.position = at; s.zPosition = 700; world.addChild(s)
            let fly = SKAction.moveBy(x: way * CGFloat.random(in: 14...62), y: CGFloat.random(in: -26...34), duration: 0.34); fly.timingMode = .easeOut
            s.run(.sequence([.group([fly, .sequence([.wait(forDuration: 0.18), .fadeOut(withDuration: 0.16)])]), .removeFromParent()]))
        }
    }

    /// Coins jump out and fly to the top right, where the next screen shows the gold.
    private func coins(from p: CGPoint, _ n: Int) {
        guard !reduceMotion else { return }
        let goal = CGPoint(x: size.width - 80, y: size.height - 20)
        for i in 0..<n {
            let c = SKSpriteNode(color: UIColor(red: 0.45, green: 0.26, blue: 0.1, alpha: 1), size: CGSize(width: 9, height: 9))
            let face = SKSpriteNode(color: UIColor(red: 1, green: 0.8, blue: 0.32, alpha: 1), size: CGSize(width: 6, height: 6)); face.zPosition = 0.1
            c.addChild(face); c.position = p; c.zPosition = 935; world.addChild(c)
            let out = SKAction.moveBy(x: CGFloat.random(in: -50...50), y: CGFloat.random(in: 4...56), duration: 0.16); out.timingMode = .easeOut
            let home = SKAction.move(to: goal, duration: 0.32); home.timingMode = .easeIn
            c.run(.sequence([out, .wait(forDuration: 0.06 + 0.03 * Double(i)), home, .run { if i == 0 { InnSound.play("buy", volume: 0.4) } }, .removeFromParent()]))
        }
    }

    /// A boss walks in between two black bars, and the floor feels every step.
    private func bossEntrance() {
        guard !reduceMotion else { return }
        let h = size.height * 0.13
        for low in [true, false] {
            // far bigger than the screen: only the inner edge matters
            let s = SKSpriteNode(color: .black, size: CGSize(width: 3000, height: 400)), out = low ? -200 : size.height + 200
            s.name = "bar"; s.zPosition = 925; s.position = CGPoint(x: size.width / 2, y: out); addChild(s)
            s.run(.sequence([.moveTo(y: low ? out + h : out - h, duration: 0.18), .wait(forDuration: 1.2), .moveTo(y: out, duration: 0.25), .removeFromParent()]))
        }
        run(.repeat(.sequence([.run { [weak self] in self?.shake(4) }, .wait(forDuration: 0.26)]), count: 3))
    }

    /// Somebody below a quarter of their HP: six heartbeats, then quiet until everybody has recovered.
    private func heartbeat() {
        guard allies.contains(where: { $0.alive && $0.hp <= $0.maxHp * Self.lowHp }) else { beats = 0; return }
        guard beats < 6, clock - beatAt > 1.1 else { return }
        beats += 1; beatAt = clock
        FightSound.cue("heart", volume: 0.55, gap: 0.5)
    }
    static let lowHp: CGFloat = 0.25

    private func shake(_ power: CGFloat) {
        guard !reduceMotion else { return }
        world.removeAction(forKey: "shake")
        let moves = (0..<6).map { _ in SKAction.moveBy(x: CGFloat.random(in: -power...power), y: CGFloat.random(in: -power...power), duration: 0.03) }
        world.run(.sequence(moves + [.move(to: .zero, duration: 0.03)]), withKey: "shake")
    }

    // MARK: controls
    func toggleSpeed() { stopLeft = 0; speedMultiplier = speedMultiplier == 1 ? 2 : 1; setSpeed() }
    func togglePause() { halted.toggle(); setSpeed() }
}
