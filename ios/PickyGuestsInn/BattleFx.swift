import SpriteKit
import UIKit

/// Battle effects. Every picture is drawn by code (docs/battle-preview/fx-*.js) and baked by `node tools/art/bake_fx.js` into
/// `fxb_<name>.png` (in front of the body), `fxb_<name>_b.png` (behind it) and one table, `fxb_sheets.json`. One dot = 1/1.5 pt.
enum FxArt {
    struct Cut { let texture: SKTexture, size: CGSize, anchor: CGPoint }

    final class Sheet {
        let starts: [TimeInterval], length: TimeInterval      // start of every cut, end of the last one
        let lead: TimeInterval                                // the blow lands this long after the first cut
        let front: [Cut?], back: [Cut?]
        fileprivate let atlases: [SKTexture]
        fileprivate init(_ name: String, _ raw: Raw) {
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
            front = layer(raw.front, "fxb_" + name)
            back = layer(raw.back, "fxb_" + name + "_b")
            atlases = used
        }
        func index(at t: TimeInterval) -> Int { max(0, (starts.firstIndex { $0 > t } ?? starts.count) - 1) }
    }

    fileprivate struct Raw: Decodable { let ms: [Int], lead: Int?, front: [[CGFloat]?]?, back: [[CGFloat]?]? }

    static let dot: CGFloat = 1 / 1.5
    /// On a whole dot, so that the dots stay sharp.
    static func snap(_ p: CGPoint) -> CGPoint { CGPoint(x: (p.x / dot).rounded() * dot, y: (p.y / dot).rounded() * dot) }

    private static let table: [String: Raw] = {
        guard let url = Bundle.main.url(forResource: "fxb_sheets", withExtension: "json", subdirectory: "Art"),
              let data = try? Data(contentsOf: url), let t = try? JSONDecoder().decode([String: Raw].self, from: data) else { return [:] }
        return t
    }()
    private static var sheets: [String: Sheet] = [:]

    fileprivate static func atlas(_ file: String) -> (texture: SKTexture, size: CGSize)? {
        guard let url = Bundle.main.url(forResource: file, withExtension: "png", subdirectory: "Art"),
              let image = UIImage(contentsOfFile: url.path)?.cgImage else { return nil }
        let t = SKTexture(cgImage: image)
        t.filteringMode = .nearest
        return (t, CGSize(width: image.width, height: image.height))
    }

    static func sheet(_ name: String) -> Sheet? {
        if let s = sheets[name] { return s }
        guard let raw = table[name] else {
            #if INN_TEST
            print("[fx] no sheet:", name)
            #endif
            return nil
        }
        let s = Sheet(name, raw)
        sheets[name] = s
        return s
    }

    static func names(where match: (String) -> Bool) -> [String] { table.keys.filter(match) }
    static func has(_ name: String) -> Bool { table[name] != nil }

    /// Loads the sheets of the coming fight and lets go of the others: all of them unpacked would take 400 MB.
    static func prepare(_ names: Set<String>) {
        sheets = sheets.filter { names.contains($0.key) }
        SKTexture.preload(names.compactMap { sheet($0) }.flatMap { $0.atlases }) { }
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
    /// Point of the attack cut (pixels of the guest's own cut) where a shot leaves.
    static let muzzle: [String: CGPoint] = [
        "dragon": CGPoint(x: 365, y: 77), "bard": CGPoint(x: 305, y: 234), "librarian": CGPoint(x: 329, y: 127), "clockmaker": CGPoint(x: 326, y: 142),
        "courier": CGPoint(x: 307, y: 112), "rabbit": CGPoint(x: 333, y: 204), "guide": CGPoint(x: 442, y: 135), "ferryman": CGPoint(x: 333, y: 408),
        "hunter": CGPoint(x: 262, y: 92), "witch": CGPoint(x: 262, y: 105), "innkeeper": CGPoint(x: 251, y: 132)]
    /// Hand that gathers strength before a skill. Not listed: at the feet.
    static let hand: [String: CGPoint] = [
        "witch": CGPoint(x: 275, y: 135), "cook": CGPoint(x: 420, y: 190), "bard": CGPoint(x: 270, y: 265), "tailor": CGPoint(x: 311, y: 100),
        "bathkeeper": CGPoint(x: 330, y: 150), "librarian": CGPoint(x: 355, y: 135), "clockmaker": CGPoint(x: 326, y: 142), "guide": CGPoint(x: 442, y: 135),
        "hunter": CGPoint(x: 262, y: 92), "potter": CGPoint(x: 293, y: 165), "dragon": CGPoint(x: 326, y: 156)]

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

    /// Attack of an ordinary monster: `foe_<kind>` for a blow, `foe_<kind>_shot` and `foe_<kind>_pop` for a shot.
    static let kind: [String: String] = [
        "slime": "goo", "slime_warrior": "blade", "slime_mage": "goo", "skeleton": "stab", "zombie": "claw_rot", "ghost": "wisp",
        "ant": "pincer", "ant_soldier": "pincer", "ant_winged": "acid", "wolf": "claw", "wolf_pup": "bite", "bat": "sonic",
        "mushroom": "spore", "mushroom_toxic": "spore_tox", "mushroom_vine": "seed", "orc": "blunt", "orc_warrior": "axe", "orc_shaman": "hex",
        "nol": "blade", "nol_soldier": "axe", "nol_archer": "arrow", "gear": "blunt_gear", "gear_soldier": "stab_gear", "gear_knight": "dart",
        "dragon_red": "claw_fire", "dragon_black": "claw_dark", "dragon_blue": "frost", "shade": "claw_void", "tentacle": "whip", "eyeball": "gaze"]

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
        for b in bosses { out.formUnion(FxArt.names { $0.hasPrefix("boss_" + b + "_") }) }
        if !bosses.isEmpty { out.formUnion(["warn_hit", "warn_stop", "warn_spawn", "warn_shout", "spawn", "phase", "boss_down"]) }
        if bosses.contains("wolf_alpha") { out.insert("boss_howl") }
        if bosses.contains("wolf_alpha") || bosses.contains("nol_captain") { out.insert("howl") }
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
        if rules.contains("sc_table") { out.insert("syn_meal") }
        if rules.contains("sc_needle") { out.formUnion(["syn_needle", "needle_bit"]) }
        if rules.contains("e_keys") { out.formUnion(["lantern_fall", "key_ward", "bless"]) }
        return out.filter { FxArt.has($0) }
    }
}
