import SpriteKit
import SwiftUI
import UIKit

/// Battle effects. Every picture is drawn by code (art-src/battle-preview/fx-*.js) and baked by `node tools/art/bake_fx.js` into
/// `fxb_<name>.png` (in front of the body), `fxb_<name>_b.png` (behind it) and one table, `fxb_sheets.json`. One dot = 1/1.5 pt.
/// A second set under the same names, `fxd_...` (tools/art/bake_dot.js), replaces the skills and synergies while the test menu's switch is on.
enum FxArt {
    struct Cut { let texture: SKTexture, size: CGSize, anchor: CGPoint }

    final class Sheet {
        let starts: [TimeInterval], length: TimeInterval      // start of every cut, end of the last one
        let lead: TimeInterval                                // the blow lands this long after the first cut
        let front: [Cut?], back: [Cut?]
        fileprivate let atlases: [SKTexture]
        fileprivate init(_ name: String, _ raw: Raw, _ set: String) {
            starts = raw.ms.dropLast().map { TimeInterval($0) / 1000 }
            length = TimeInterval(raw.ms.last ?? 0) / 1000
            lead = TimeInterval(raw.lead ?? 0) / 1000
            var used: [SKTexture] = []
            let layer = { (cells: [[CGFloat]?]?, file: String) -> [Cut?] in
                guard let cells, let atlas = FxArt.atlas(file) else { return [] }
                used.append(atlas.texture)
                return cells.map { cell -> Cut? in
                    guard let c = cell, c.count == 6 else { return nil }
                    let w = atlas.size.width, h = atlas.size.height
                    let t = SKTexture(rect: CGRect(x: c[0] / w, y: 1 - (c[1] + c[3]) / h, width: c[2] / w, height: c[3] / h), in: atlas.texture)
                    t.filteringMode = .nearest
                    return Cut(texture: t, size: CGSize(width: c[2] * FxArt.dot, height: c[3] * FxArt.dot), anchor: CGPoint(x: c[4] / c[2], y: 1 - c[5] / c[3]))
                }
            }
            front = layer(raw.front, set + name)
            back = layer(raw.back, set + name + "_b")
            atlases = used
        }
        func index(at t: TimeInterval) -> Int { max(0, (starts.firstIndex { $0 > t } ?? starts.count) - 1) }
    }

    fileprivate struct Raw: Decodable { let ms: [Int], lead: Int?, file: String?, front: [[CGFloat]?]?, back: [[CGFloat]?]? }

    static let dot: CGFloat = 1 / 1.5
    /// On a whole dot, so that the dots stay sharp.
    static func snap(_ p: CGPoint) -> CGPoint { CGPoint(x: (p.x / dot).rounded() * dot, y: (p.y / dot).rounded() * dot) }

    /// Test menu: the new dot effects instead of the old ones. What the new set does not have stays old.
    static let testKey = "inn.fx.dot"
    static var dotted: Bool { TestMode.available && UserDefaults.standard.bool(forKey: testKey) }

    private static let table = read("fxb_sheets"), dotTable = TestMode.available ? read("fxd_sheets") : [:]
    private static func read(_ file: String) -> [String: Raw] {
        guard let url = Bundle.main.url(forResource: file, withExtension: "json", subdirectory: "Art"),
              let data = try? Data(contentsOf: url), let t = try? JSONDecoder().decode([String: Raw].self, from: data) else { return [:] }
        return t
    }
    private static var sheets: [String: Sheet] = [:]                 // the new ones under "dot " + name
    private static func key(_ name: String) -> String { dotted && dotTable[name] != nil ? "dot " + name : name }

    fileprivate static func atlas(_ file: String) -> (texture: SKTexture, size: CGSize)? {
        guard let url = Bundle.main.url(forResource: file, withExtension: "png", subdirectory: "Art"),
              let image = UIImage(contentsOfFile: url.path)?.cgImage else { return nil }
        let t = SKTexture(cgImage: image)
        t.filteringMode = .nearest
        return (t, CGSize(width: image.width, height: image.height))
    }

    static func sheet(_ name: String) -> Sheet? {
        let key = key(name), new = key != name
        if let s = sheets[key] { return s }
        guard let raw = new ? dotTable[name] : table[name] else {
            #if INN_TEST
            print("[fx] no sheet:", name)
            #endif
            return nil
        }
        let s = Sheet(raw.file ?? name, raw, new ? "fxd_" : "fxb_")
        sheets[key] = s
        return s
    }

    static func names(where match: (String) -> Bool) -> [String] { table.keys.filter(match) }
    static func has(_ name: String) -> Bool { table[name] != nil }

    /// Loads the sheets of the coming fight and lets go of the others: all of them unpacked would take 400 MB.
    static func prepare(_ names: Set<String>) {
        let keys = Set(names.map { key($0) })
        sheets = sheets.filter { keys.contains($0.key) }
        SKTexture.preload(names.compactMap { sheet($0) }.flatMap { $0.atlases }) { }
    }
}

/// The painted skills (assets/fx/ult, packed by docs/design/make_ult.py): `ult_<name>.png` is a strip of square cuts, about eleven.
/// `five_<group>.png` is the picture of a synergy of five on 384 x 216 dots, `five_<group>_bits.png` its loose pieces in one row.
enum UltArt {
    struct Bit { let texture: SKTexture, size: CGSize, at: CGPoint, gold: Bool, shard: Bool }       // in dots; `at`: left top corner in the picture; `gold`: a piece of warm light; `shard`: a copy of one crystal of the barrier
    private static var strips: [String: (cuts: [SKTexture], side: CGFloat)] = [:]
    private static func load(_ file: String) -> SKTexture? {
        guard let url = Bundle.main.url(forResource: file, withExtension: "png", subdirectory: "Art"), let img = UIImage(contentsOfFile: url.path)?.cgImage else {
            #if INN_TEST
            print("[ult] no picture:", file)
            #endif
            return nil
        }
        let t = SKTexture(cgImage: img); t.filteringMode = .nearest; return t
    }
    static func strip(_ name: String) -> (cuts: [SKTexture], side: CGFloat)? {
        if let s = strips[name] { return s }
        guard let all = load("ult_" + name) else { return nil }
        let side = all.size().height, n = Int(all.size().width / side)
        let cuts = (0..<n).map { i -> SKTexture in
            let t = SKTexture(rect: CGRect(x: CGFloat(i) / CGFloat(n), y: 0, width: 1 / CGFloat(n), height: 1), in: all); t.filteringMode = .nearest; return t
        }
        strips[name] = (cuts, side)
        return (cuts, side)
    }
    private static var fives: [InnTheme: (whole: SKTexture, bits: [Bit])] = [:]
    private static let table: [String: [[CGFloat]]] = {
        guard let url = Bundle.main.url(forResource: "five_bits", withExtension: "json", subdirectory: "Art"), let d = try? Data(contentsOf: url) else { return [:] }
        return (try? JSONDecoder().decode([String: [[CGFloat]]].self, from: d)) ?? [:]
    }()
    /// nil while the picture of this group has not been painted yet.
    static func five(_ t: InnTheme) -> (whole: SKTexture, bits: [Bit])? {
        if let f = fives[t] { return f }
        guard let rows = table[t.rawValue], let whole = load("five_" + t.rawValue), let row = load("five_\(t.rawValue)_bits") else { return nil }
        let w = row.size().width, h = row.size().height
        let bits = rows.filter { $0.count == 6 }.map { b -> Bit in
            let x = SKTexture(rect: CGRect(x: b[0] / w, y: 1 - b[2] / h, width: b[1] / w, height: b[2] / h), in: row); x.filteringMode = .nearest
            return Bit(texture: x, size: CGSize(width: b[1], height: b[2]), at: CGPoint(x: b[3], y: b[4]), gold: b[5] == 1, shard: b[5] == 2)
        }
        fives[t] = (whole, bits)
        return (whole, bits)
    }
    /// 불씨: the flames waver, charred wood holds still. 발걸음: everything stands still, only light runs along the cracks. 온기: the hearth fire and the steam sway slowly, stones and lamps hold still. 방벽: light runs over the crystals and the blows flash, the inn never moves. Whole dots, no new colours.
    private static var shaders: [InnTheme: SKShader] = [:]
    static func shader(_ t: InnTheme) -> SKShader {
        if let s = shaders[t] { return s }
        let s = SKShader(source: """
        float hs(vec2 p) { return fract(sin(dot(p, vec2(12.71, 31.17))) * 437.585); }
        float nz(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f);
            return mix(mix(hs(i), hs(i + vec2(1.0, 0.0)), f.x), mix(hs(i + vec2(0.0, 1.0)), hs(i + vec2(1.0, 1.0)), f.x), f.y); }
        float held(vec2 d) {
            float y = 215.0 - d.y;
            if (y > 160.0 || (y > 104.0 && (d.x < 28.0 || (y < 123.0 && d.x < 60.0)))) { return 1.0; }
            if (y < 49.0 && ((d.x > 28.0 && d.x < 51.0) || (d.x > 326.0 && d.x < 346.0))) { return 1.0; }
            if (y < 37.0 && ((d.x > 122.0 && d.x < 136.0) || (d.x > 225.0 && d.x < 240.0) || (d.x > 310.0 && d.x < 323.0))) { return 1.0; }
            return 0.0;
        }
        void main() {
            vec2 dots = vec2(384.0, 216.0), d = floor(v_tex_coord * dots);
            float q = floor(mod(u_time, 60.0) * 15.0) / 15.0;
            vec4 c = texture2D(u_texture, (d + 0.5) / dots);
            float lit = max(c.r, max(c.g, c.b));
            if (u_fire > 2.5) {
                vec2 o = floor(vec2((nz(vec2(d.x / 14.0, d.y / 16.0 - q * 1.6)) - 0.5) * 6.0, (nz(vec2(d.x / 12.0 + 40.0, d.y / 14.0 - q * 2.2)) - 0.6) * 6.0) + 0.5);
                vec2 e = clamp(d + o, vec2(0.0), dots - 1.0);
                if (held(d) < 0.5 && held(e) < 0.5) { c = texture2D(u_texture, (e + 0.5) / dots); }
            } else if (u_fire > 1.5) {
                float run = fract((d.x + d.y * 0.35) / 170.0 - q * 1.5);
                if (c.a > 0.5 && c.b > 0.85 && run > 0.86) { c = vec4(1.0); }
            } else if (u_fire > 0.5) {
                if (c.a < 0.5 || lit > 0.3) {
                    vec2 o = floor(vec2((nz(vec2(d.x / 11.0, d.y / 13.0 - q * 3.2)) - 0.5) * 7.0, (nz(vec2(d.x / 9.0 + 40.0, d.y / 11.0 - q * 4.0)) - 0.65) * 8.0) + 0.5);
                    vec4 m = texture2D(u_texture, (clamp(d + o, vec2(0.0), dots - 1.0) + 0.5) / dots);
                    if (m.a < 0.5 || max(m.r, max(m.g, m.b)) > 0.3) { c = m; }
                }
            } else if (c.a > 0.5) {
                float run = fract((d.x * 0.6 + d.y) / 150.0 - q * 1.4), k = nz(d / 14.0 + vec2(q * 5.0, -q * 3.0));
                if (c.g > c.r + 0.15 && c.g > 0.6 && run > 0.92) { c = vec4(1.0, 0.96, 0.81, 1.0); }
                else if (c.r > 0.9 && d.y < 160.0 && d.x > 55.0 && d.x < 215.0) { c = k > 0.62 ? vec4(1.0, 0.96, 0.81, 1.0) : k < 0.3 ? vec4(1.0, 0.72, 0.29, 1.0) : c; }
            }
            gl_FragColor = c * v_color_mix.a;
        }
        """)
        s.uniforms = [SKUniform(name: "u_fire", float: t == .ember ? 1 : t == .step ? 2 : t == .warm ? 3 : 0)]
        shaders[t] = s
        return s
    }
}

/// One running effect: a picture in front of the body and one behind it, stepped together.
final class FxNode: SKNode {
    let sheet: FxArt.Sheet
    private let front = SKSpriteNode(), back = SKSpriteNode()
    private var shown = -1

    /// `front`, `back`: depth of the two layers, added to the depth of the node.
    init(_ sheet: FxArt.Sheet, front f: CGFloat, back b: CGFloat) {
        self.sheet = sheet
        super.init()
        front.zPosition = f; back.zPosition = b
        if !sheet.back.isEmpty { addChild(back) }
        if !sheet.front.isEmpty { addChild(front) }
        show(cut: 0)
    }
    required init?(coder: NSCoder) { fatalError() }

    func show(cut i: Int) {
        guard i != shown else { return }
        shown = i
        put(sheet.back, i, on: back); put(sheet.front, i, on: front)
    }
    private func put(_ cuts: [FxArt.Cut?], _ i: Int, on s: SKSpriteNode) {
        guard cuts.indices.contains(i), let c = cuts[i] else { s.isHidden = true; return }
        s.isHidden = false; s.texture = c.texture; s.size = c.size; s.anchorPoint = c.anchor
    }
    /// 0...1, for warnings that fill up.
    func show(progress k: CGFloat) { show(cut: min(sheet.starts.count - 1, max(0, Int(k * CGFloat(sheet.starts.count))))) }

    /// Plays once and goes. `still` (동작 줄이기): one cut is held and fades.
    func play(from start: TimeInterval, delay: TimeInterval, still: Bool) {
        let left = max(0.05, sheet.length - start), show: [SKAction]
        if still {
            self.show(cut: sheet.index(at: start + 0.12))
            show = [.wait(forDuration: min(0.35, left * 0.6)), .fadeOut(withDuration: 0.2)]
        } else {
            self.show(cut: sheet.index(at: start))
            show = [.customAction(withDuration: left) { node, t in
                guard let n = node as? FxNode else { return }
                n.show(cut: n.sheet.index(at: start + TimeInterval(t)))
            }]
        }
        isHidden = delay > 0
        let steps: [SKAction] = [SKAction.wait(forDuration: max(0, delay)), SKAction.unhide()] + show + [SKAction.removeFromParent()]
        run(.sequence(steps))
    }

    /// Lights up for a moment.
    func flare() {
        front.blendMode = .add; back.blendMode = .add
        run(.sequence([.wait(forDuration: 0.16), .run { [weak self] in self?.front.blendMode = .alpha; self?.back.blendMode = .alpha }]), withKey: "flare")
    }

    func loop(still: Bool) {
        guard !still else { return show(cut: sheet.starts.count / 3) }
        run(.repeatForever(.customAction(withDuration: max(0.05, sheet.length)) { node, t in
            guard let n = node as? FxNode else { return }
            n.show(cut: n.sheet.index(at: TimeInterval(t)))
        }))
    }
}

/// Which sheets belong to whom.
enum FxBook {
    /// What gathers in the hand before the skill.
    static func charge(_ voice: String, grown: Bool) -> String? {
        switch voice {
        case "innkeeper_key": return "key_charge"
        case "innkeeper_lantern": return "lantern_charge"
        case "cook": return "cook_steam"
        case "dragon": return grown ? "dragon_inhale2" : "dragon_inhale"
        case "swordsman", "rabbit": return nil               // they run at once
        default: return voice + "_charge"
        }
    }

    /// Prefix of a guest's own sheets.
    static func own(_ voice: String) -> String { voice == "innkeeper_key" ? "key" : voice == "innkeeper_lantern" ? "lantern" : voice }

    /// Kind of weapon by voice: which mark an ordinary attack leaves (`fxhit_<kind>_0..4`).
    static let weapon: [String: String] = [
        "swordsman": "slash", "tailor": "slash",
        "innkeeper_key": "blunt", "giant": "blunt", "cook": "blunt", "potter": "blunt", "bathkeeper": "blunt",
        "hunter": "shot", "courier": "shot", "guide": "shot", "rabbit": "shot",
        "innkeeper_lantern": "magic", "witch": "magic", "dragon": "magic", "librarian": "magic", "clockmaker": "magic", "bard": "magic", "ferryman": "magic"]

    /// Attack of an ordinary monster: `foe_<kind>` for a blow, `foe_<kind>_shot` and `foe_<kind>_pop` for a shot.
    static let kind: [String: String] = [
        "slime": "goo", "slime_warrior": "blade", "slime_mage": "goo", "skeleton": "stab", "zombie": "claw_rot", "ghost": "wisp",
        "ant": "pincer", "ant_soldier": "pincer", "ant_winged": "acid", "wolf": "claw", "wolf_pup": "bite", "bat": "sonic",
        "mushroom": "spore", "mushroom_toxic": "spore_tox", "mushroom_vine": "seed", "orc": "blunt", "orc_warrior": "axe", "orc_shaman": "hex",
        "nol": "blade", "nol_soldier": "axe", "nol_archer": "arrow", "gear": "blunt_gear", "gear_soldier": "stab_gear", "gear_knight": "dart",
        "dragon_red": "claw_fire", "dragon_black": "claw_dark", "dragon_blue": "frost", "shade": "claw_void", "tentacle": "whip", "eyeball": "gaze",
        "slime_honey": "goo", "coffin_keeper": "blunt", "ant_honey": "pincer", "boar": "claw", "mushroom_shaman": "seed", "orc_drummer": "blunt", "egg_keeper": "hex", "rope_crab": "pincer", "cuckoo": "blunt_gear", "name_eater": "claw_void",
        "snowball": "blunt", "frost_fox": "claw", "icicle_hunter": "frost", "ice_porter": "blunt", "puppet": "blade", "jack_box": "blunt_gear", "mask_dancer": "claw", "candle_tech": "gaze",
        "bookworm": "bite", "biting_book": "bite", "ink_ghost": "wisp", "paper_knight": "stab", "quilt_ghost": "claw_void", "walking_bag": "bite", "lamp_servant": "dart", "chair_guard": "blunt",
        "key_soldier": "stab_gear", "lock_guard": "blunt_gear", "door_plate": "gaze", "dead_lantern": "wisp"]

    private static let always = ["ward", "ward_break", "dodge", "mana", "heal", "poof", "fallen", "stun", "link", "stop_on"]
    private static let extra: [String: [String]] = [
        "swordsman": [], "giant": ["taunt_on"], "hunter": ["burn"], "witch": [], "dragon": ["burn", "burn_mark"], "bard": ["song"], "tailor": ["thread_ring", "thread_break"],
        "bathkeeper": ["regen"], "librarian": ["mark"], "clockmaker": ["clock_stop"], "guide": ["focus"], "courier": ["haste_up", "haste"], "rabbit": ["evade"],
        "innkeeper_key": ["taunt", "taunt_on"], "innkeeper_lantern": ["bless"]]
    /// Sheets that only the open bond uses.
    private static let bond: Set<String> = [
        "swordsman_bond", "giant_slam2", "giant_spike2", "potter_bond", "cook_rescue", "hunter_aim", "hunter_unlock", "witch_circle2", "witch_fall2", "witch_fall3", "witch_burst2",
        "dragon_inhale2", "dragon_breath2", "dragon_burst2", "burn_mark", "bard_door", "bard_staff2", "bard_song2", "tailor_sew2", "bathkeeper_water2", "librarian_mark2",
        "ferryman_wave2", "clockmaker_dial2", "clockmaker_wind2", "guide_lights"]

    /// Everything the coming fight can show. A sheet that is missing here still works: it is loaded when it is first needed.
    static func needed(guests: [(voice: String, mayGrow: Bool)], foes: Set<String>, bosses: Set<String>, themes: [InnTheme: Int], rules: Set<String>, elite: String?) -> Set<String> {
        var out = Set(always)
        for g in guests {
            let sheets = FxArt.names { $0.hasPrefix(own(g.voice) + "_") } + (extra[g.voice] ?? [])
            out.formUnion(sheets.filter { g.mayGrow || !bond.contains($0) })
        }
        for f in foes { if let k = kind[f] { out.formUnion(["foe_" + k, "foe_" + k + "_shot", "foe_" + k + "_pop"]) } }
        for b in bosses { out.formUnion(FxArt.names { $0.hasPrefix("boss_" + BossMove.look(b) + "_") }) }
        if bosses.contains("frost_stag") { out.formUnion(["boss_orc_chief_crash", "boss_orc_chief_dust", "syn_dash_wind"]) }
        if bosses.contains("puppet_master") || bosses.contains("empty_butler") { out.insert("boss_abyss_being_grab") }
        if bosses.contains("puppet_master") || bosses.contains("blank_archivist") { out.insert("boss_skeleton_captain_sweep") }
        if bosses.contains("blank_archivist") { out.insert("poof") }
        if !bosses.isEmpty { out.formUnion(["warn_hit", "warn_stop", "warn_spawn", "warn_shout", "spawn", "phase", "boss_down"]) }
        if bosses.contains("wolf_alpha") { out.insert("boss_howl") }
        if bosses.contains("wolf_alpha") || bosses.contains("nol_captain") { out.insert("howl") }
        if bosses.contains("nol_captain") { out.insert("poof") }
        if bosses.contains("dragon_king") { out.formUnion(["burn", "syn_dash_wind"]) }
        if bosses.contains("wolf_alpha") || bosses.contains("clock_keeper") { out.insert("heal") }
        if bosses.contains("skeleton_captain") { out.insert("ward") }
        if bosses.contains("dawn_guardian") { out.insert("phase_dawn") }
        if let elite { out.formUnion(elite == "charge" ? ["warn_hit", "boss_orc_chief_crash", "boss_orc_chief_dust"] : elite == "summon" ? ["warn_spawn", "spawn"] : elite == "rage" ? ["howl"] : []) }
        let n = { (t: InnTheme) in themes[t] ?? 0 }
        if n(.ember) >= 2 { out.insert("burn") }
        if n(.ember) >= 3 { out.formUnion(["syn_blaze", "ember_glob", "ember_catch"]) }
        if n(.wall) >= 2 { out.formUnion(["syn_bastion", "syn_bastion_ring"]) }
        if n(.wall) >= 3 { out.formUnion(["syn_shard", "shard_bit"]) }
        if n(.step) >= 2 { out.formUnion(["syn_dash", "syn_dash_wind"]) }
        if n(.step) >= 3 { out.insert("syn_express") }
        if n(.warm) >= 2 { out.formUnion(["syn_warmth", "syn_warmth_fire"]) }
        if n(.ember) >= 5 { out.insert("dragon_burst2") }
        if n(.wall) >= 5 { out.insert("giant_spike2") }
        if n(.step) >= 5 { out.formUnion(["clockmaker_dial", "clockmaker_dial2", "clockmaker_wind2", "boss_clock_keeper_stop"]) }
        if n(.warm) >= 4 { out.insert("cook_rescue") }
        if n(.warm) >= 5 { out.formUnion(["lantern_fall", "syn_blaze"]) }
        if rules.contains("sc_table") { out.insert("syn_meal") }
        if rules.contains("sc_needle") { out.formUnion(["syn_needle", "needle_bit"]) }
        if rules.contains("e_gatekey") { out.insert("giant_spike") }
        if rules.contains("e_keys") { out.formUnion(["lantern_fall", "key_ward", "bless"]) }
        return out.filter { FxArt.has($0) }
    }
}

/// HP and mana over the head (docs/game/05 §3): a small plate with a brass rim, for monsters an iron-red one with HP only.
/// Every dot is one point. A ward goes on behind the HP in mint.
final class Plate: SKNode {
    static let guestSize = CGSize(width: 54, height: 14), foeSize = CGSize(width: 42, height: 9)
    /// Room between the hat and the plate.
    static let gap: CGFloat = 10
    let size: CGSize
    private let hp = SKSpriteNode(), ward = SKSpriteNode(), mana = SKSpriteNode()
    private let guest: Bool
    private var look = ""

    private static func ink(_ hex: Int) -> UIColor { UIColor(red: CGFloat(hex >> 16 & 255) / 255, green: CGFloat(hex >> 8 & 255) / 255, blue: CGFloat(hex & 255) / 255, alpha: 1) }
    private static let dark = ink(0x170B10)
    private static var pictures: [String: SKTexture] = [:]
    private static func picture(_ key: String, _ size: CGSize, _ draw: (CGContext) -> Void) -> SKTexture {
        if let t = pictures[key] { return t }
        let f = UIGraphicsImageRendererFormat(); f.scale = 3; f.opaque = false
        let t = SKTexture(image: UIGraphicsImageRenderer(size: size, format: f).image { draw($0.cgContext) })
        t.filteringMode = .nearest; pictures[key] = t
        return t
    }
    /// One column of a bar: a light line on top, a dark one at the bottom.
    private static func fill(_ name: String, _ rows: Int) -> SKTexture {
        let c: [Int] = ["hp": [0xC9EC8C, 0x86BF4E, 0x4F7F34], "low": [0xFFC09A, 0xE2694C, 0x9C3A30], "foe": [0xFFB09A, 0xD95A4C, 0x8F3034],
                        "ward": [0xE4FFF4, 0x8FD9C4, 0x4F9C8C], "mana": [0xCFE2FF, 0x6D9DF0, 0x6D9DF0], "hot": [0xFFFFFF, 0xFFFFFF, 0xFFFFFF]][name]!
        return picture("\(name)\(rows)", CGSize(width: 1, height: rows)) { g in
            for y in 0..<rows { g.setFillColor(ink(y == 0 ? c[0] : (y == rows - 1 && rows > 3 ? c[2] : c[1])).cgColor); g.fill(CGRect(x: 0, y: y, width: 1, height: 1)) }
        }
    }
    private static func frame(_ guest: Bool) -> SKTexture {
        let s = guest ? guestSize : foeSize, w = s.width, h = s.height, rim = guest ? (ink(0x8F5A2C), ink(0xE0AA5C)) : (ink(0x8A4A42), ink(0xC9786A))
        return picture(guest ? "guest" : "foes", CGSize(width: w + 6, height: h)) { g in
            func put(_ c: UIColor, _ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat) { g.setFillColor(c.cgColor); g.fill(CGRect(x: x + 3, y: y, width: w, height: h)) }
            func box(_ i: CGFloat, _ c: UIColor) { put(c, i + 1, i, w - 2 * i - 2, h - 2 * i); put(c, i, i + 1, w - 2 * i, h - 2 * i - 2) }
            box(0, dark); box(1, rim.0); put(rim.1, 2, 1, w - 4, 1); put(dark, 2, 2, w - 4, h - 4)
            put(ink(0x3A2026), 3, 3, w - 6, guest ? 5 : 3)
            if guest { put(ink(0x1D2440), 3, 9, w - 6, 2) }
            for e in [-2, w - 2] {                                    // the two knobs
                let m = (h / 2).rounded(.down)
                put(dark, e, m - 3, 4, 6); put(dark, e - 1, m - 2, 6, 4); put(rim.1, e, m - 2, 4, 4); put(rim.0, e + 2, m, 2, 2)
            }
        }
    }

    init(guest: Bool) {
        self.guest = guest; size = guest ? Self.guestSize : Self.foeSize
        super.init()
        zPosition = 380                                             // over every body, under the words
        let back = SKSpriteNode(texture: Self.frame(guest)); back.size = CGSize(width: size.width + 6, height: size.height); addChild(back)
        let rows: CGFloat = guest ? 5 : 3
        for (n, y, h) in [(hp, CGFloat(3), rows), (ward, 3, rows), (mana, 9, 2)] {
            n.anchorPoint = CGPoint(x: 0, y: 0.5); n.position = CGPoint(x: 3 - size.width / 2, y: size.height / 2 - y - h / 2); n.zPosition = 0.1
            n.size = CGSize(width: 0, height: h); addChild(n)
        }
        mana.isHidden = !guest; ward.texture = Self.fill("ward", Int(rows)); ward.size = CGSize(width: 0, height: rows)
    }
    required init?(coder: NSCoder) { fatalError() }

    /// Shares of the maximum. `hot`: mana has just gone up.
    func show(hp h: CGFloat, ward w: CGFloat, mana m: CGFloat, hot: Bool) {
        let full = size.width - 6, a = h <= 0 ? 0 : max(1, (full * min(1, h)).rounded()), b = w <= 0 ? 0 : min(full, max(2, (full * w).rounded())), c = (full * min(1, max(0, m))).rounded()
        // A ward on full HP lies over the end of the bar, otherwise it would not be seen.
        let from = min(a, full - b), name = guest ? (h < 0.35 ? "low" : "hp") : "foe", now = "\(a) \(b) \(c) \(name) \(hot)"
        guard now != look else { return }
        look = now
        hp.texture = Self.fill(name, guest ? 5 : 3); hp.size.width = a
        ward.size.width = b; ward.position.x = 3 - size.width / 2 + from
        if guest { mana.texture = Self.fill(hot || m >= 1 ? "hot" : "mana", 2); mana.size.width = c }
    }
}

/// A line of one point round the body: cream for guests, red for 강화 몬스터.
enum BodyRim {
    static func shader(_ color: UIColor, size: CGSize) -> SKShader {
        var r: CGFloat = 0, g: CGFloat = 0, b: CGFloat = 0, a: CGFloat = 0; color.getRed(&r, green: &g, blue: &b, alpha: &a)
        let s = SKShader(source: """
        void main() {
            vec4 c = SKDefaultShading();
            float n = max(max(texture2D(u_texture, v_tex_coord + vec2(u_dot.x, 0.0)).a, texture2D(u_texture, v_tex_coord - vec2(u_dot.x, 0.0)).a),
                          max(texture2D(u_texture, v_tex_coord + vec2(0.0, u_dot.y)).a, texture2D(u_texture, v_tex_coord - vec2(0.0, u_dot.y)).a));
            float k = n * (1.0 - texture2D(u_texture, v_tex_coord).a) * v_color_mix.a;
            gl_FragColor = c + vec4(u_rim.rgb * k, k) * u_rim.a;
        }
        """)
        s.uniforms = [SKUniform(name: "u_dot", vectorFloat2: vector_float2(Float(1 / size.width), Float(1 / size.height))),
                      SKUniform(name: "u_rim", vectorFloat4: vector_float4(Float(r), Float(g), Float(b), Float(a)))]
        return s
    }
}

/// Speech bubbles of UI 시트 4 (kit_bubble, kit_bubble_left), one dot = 1 pt. The sheet has the tail baked into the rim, so the box is put
/// together from the parts beside it and the tail is laid on top: it can point at any spot. Nothing is redrawn.
enum BubbleArt {
    /// Box without its tail, 12 dots of corner.
    static let box: CGImage? = joined("kit_bubble", [CGRect(x: 0, y: 0, width: 20, height: 32), CGRect(x: 38, y: 0, width: 20, height: 32)], across: true)
    /// The tail below, with the 5 rows of rim it opens.
    static let tail: CGImage? = InnArt.image("kit_bubble")?.cgImage?.cropping(to: CGRect(x: 22, y: 27, width: 14, height: 10))
    static let sideBox: CGImage? = joined("kit_bubble_left", [CGRect(x: 5, y: 0, width: 42, height: 10), CGRect(x: 5, y: 22, width: 42, height: 10)], across: false)
    /// The tail on the left, with the 4 columns of rim it opens.
    static let sideTail: CGImage? = InnArt.image("kit_bubble_left")?.cgImage?.cropping(to: CGRect(x: 0, y: 9, width: 9, height: 14))

    static func boxTexture(_ size: CGSize) -> SKTexture? {
        guard let box else { return nil }
        let f = UIGraphicsImageRendererFormat(); f.scale = 3; f.opaque = false
        // Nine parts by hand: corners of 13 x 12 dots keep their size, the rest stretches between them.
        let w = CGFloat(box.width), h = CGFloat(box.height)
        let fx: [CGFloat] = [0, 13, w - 13, w], fy: [CGFloat] = [0, 12, h - 12, h]
        let tx: [CGFloat] = [0, 13, size.width - 13, size.width], ty: [CGFloat] = [0, 12, size.height - 12, size.height]
        let t = SKTexture(image: UIGraphicsImageRenderer(size: size, format: f).image { g in
            g.cgContext.interpolationQuality = .none
            for i in 0..<3 { for j in 0..<3 {
                guard let part = box.cropping(to: CGRect(x: fx[i], y: fy[j], width: fx[i + 1] - fx[i], height: fy[j + 1] - fy[j])) else { continue }
                UIImage(cgImage: part).draw(in: CGRect(x: tx[i], y: ty[j], width: tx[i + 1] - tx[i], height: ty[j + 1] - ty[j]))
            } }
        })
        t.filteringMode = .nearest
        return t
    }
    static func tailTexture() -> SKTexture? {
        guard let tail else { return nil }
        let t = SKTexture(cgImage: tail); t.filteringMode = .nearest
        return t
    }
    private static func joined(_ name: String, _ parts: [CGRect], across: Bool) -> CGImage? {
        guard let art = InnArt.image(name)?.cgImage else { return nil }
        let w = across ? parts.reduce(0) { $0 + $1.width } : parts[0].width, h = across ? parts[0].height : parts.reduce(0) { $0 + $1.height }
        guard let ctx = CGContext(data: nil, width: Int(w), height: Int(h), bitsPerComponent: 8, bytesPerRow: 0, space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else { return nil }
        ctx.interpolationQuality = .none
        var at: CGFloat = 0
        for p in parts {
            guard let c = art.cropping(to: p) else { return nil }
            ctx.draw(c, in: across ? CGRect(x: at, y: 0, width: p.width, height: p.height) : CGRect(x: 0, y: h - at - p.height, width: p.width, height: p.height))
            at += across ? p.width : p.height
        }
        return ctx.makeImage()
    }
}

/// A bubble whose tail points left at whoever speaks (the tutorial line). The tail hangs 5 pt out of the box.
struct SideBubble: View {
    var body: some View {
        if let box = BubbleArt.sideBox, let tail = BubbleArt.sideTail {
            Image(uiImage: UIImage(cgImage: box, scale: 1, orientation: .up)).interpolation(.none)
                .resizable(capInsets: EdgeInsets(top: 9, leading: 9, bottom: 9, trailing: 9), resizingMode: .stretch)
                .overlay(alignment: .leading) { Image(decorative: tail, scale: 1).interpolation(.none).offset(x: -5) }
                .allowsHitTesting(false).accessibilityHidden(true)
        }
    }
}
