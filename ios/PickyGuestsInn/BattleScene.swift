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
    }

    // MARK: data (docs/02_BATTLE_RULES.md)
    static let specs: [String: Spec] = [
        "innkeeper": Spec(id: "innkeeper", name: "여관주인", hp: 120, atk: 8, cooldown: 1.2, range: 150, speed: 70, height: 96,
                          frame: CGSize(width: 293, height: 289), anchorY: 0.986, counts: ["idle": 2, "walk": 4, "attack": 4, "hit": 2, "down": 4], ranged: true),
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
        "slime_king": Spec(id: "slime_king", name: "슬라임킹", hp: 460, atk: 16, cooldown: 1.7, range: 70, speed: 22, height: 220,
                           frame: CGSize(width: 423, height: 568), anchorY: 0.993, counts: ["idle": 2, "walk": 3, "attack": 4, "hit": 2, "down": 3], ranged: false),
    ]

    static let waves: [[String]] = [
        ["slime", "slime", "slime_warrior"],
        ["slime", "slime_mage", "slime_warrior", "slime_mage"],
        ["slime_king"],
    ]

    final class Unit {
        let spec: Spec, side: Side, node = SKNode(), sprite = SKSpriteNode(), bar = SKSpriteNode(color: .green, size: .zero)
        let shieldBar = SKSpriteNode(color: .cyan, size: .zero)
        var hp: CGFloat, shield: CGFloat = 0, burn: TimeInterval = 0, burnTick: TimeInterval = 0
        var cd: TimeInterval, home: CGFloat, attacks = 0, busy: TimeInterval = 0, alive = true
        var pending: (target: Unit, at: TimeInterval)?
        var pose = "", poseTime: TimeInterval = 0
        var x: CGFloat { get { node.position.x } set { node.position.x = newValue } }
        init(_ spec: Spec, _ side: Side, x: CGFloat, y: CGFloat) {
            self.spec = spec; self.side = side; hp = spec.hp; home = x
            cd = TimeInterval.random(in: 0.2...0.8)
            node.position = CGPoint(x: x, y: y)
            sprite.anchorPoint = CGPoint(x: 0.5, y: 1 - spec.anchorY)
            let s = spec.height / spec.frame.height
            sprite.size = CGSize(width: spec.frame.width * s, height: spec.frame.height * s)
            sprite.xScale = side == .foe ? -1 : 1
            node.addChild(sprite)
            let w = max(34, spec.height * 0.5)
            let back = SKSpriteNode(color: UIColor(white: 0.15, alpha: 0.9), size: CGSize(width: w, height: 5))
            back.position = CGPoint(x: 0, y: spec.height + 10); node.addChild(back)
            bar.anchorPoint = CGPoint(x: 0, y: 0.5); bar.position = CGPoint(x: -w / 2, y: spec.height + 10)
            bar.size = CGSize(width: w, height: 5); bar.color = side == .ally ? UIColor(red: 0.45, green: 0.85, blue: 0.5, alpha: 1) : UIColor(red: 0.9, green: 0.35, blue: 0.4, alpha: 1)
            node.addChild(bar)
            shieldBar.anchorPoint = CGPoint(x: 0, y: 0.5); shieldBar.position = CGPoint(x: -w / 2, y: spec.height + 15)
            shieldBar.size = CGSize(width: 0, height: 3); node.addChild(shieldBar)
            barWidth = w
        }
        var barWidth: CGFloat = 34
        func refreshBars() {
            bar.size.width = barWidth * min(1, max(0, hp / spec.hp))
            shieldBar.size.width = barWidth * min(1, shield / 30)
        }
    }

    // MARK: published state for SwiftUI
    @Published var phase = Phase.ready
    @Published var waveText = ""
    @Published var synergyText: [String] = []
    @Published var chainText = ""
    @Published var speedMultiplier: CGFloat = 1
    @Published var halted = false
    @Published var bonus: String? = nil

    private var allies: [Unit] = [], foes: [Unit] = []
    private var wave = 0, waveGap: TimeInterval = 0, clock: TimeInterval = 0, lastUpdate: TimeInterval = 0
    private var syn = (fire: false, needle: false)
    private var textures: [String: [SKTexture]] = [:]
    private let groundY: CGFloat = 92
    private let world = SKNode()
    private var damageBonus: CGFloat = 1, hpBonus: CGFloat = 1

    override init(size: CGSize) {
        super.init(size: size)
        scaleMode = .aspectFill; backgroundColor = .black
        addChild(world)
        drawGround()
    }
    required init?(coder: NSCoder) { fatalError() }

    private func drawGround() {
        let line = SKSpriteNode(color: UIColor(white: 0.22, alpha: 1), size: CGSize(width: size.width, height: 2))
        line.anchorPoint = .zero; line.position = CGPoint(x: 0, y: groundY - 4); line.zPosition = -10
        world.addChild(line)
        let floor = SKSpriteNode(color: UIColor(white: 0.07, alpha: 1), size: CGSize(width: size.width, height: groundY - 4))
        floor.anchorPoint = .zero; floor.zPosition = -11; world.addChild(floor)
    }

    // MARK: start
    func start(bonus: String? = nil) {
        world.children.filter { $0.zPosition > -5 }.forEach { $0.removeFromParent() }
        allies = []; foes = []; wave = 0; clock = 0; lastUpdate = 0; chainText = ""
        self.bonus = bonus
        let ids = ["tailor", "innkeeper", "hunter", "witch"]
        let xs: [CGFloat] = [250, 190, 120, 70]
        let ys: [CGFloat] = [groundY - 10, groundY, groundY + 8, groundY - 4]
        for (i, id) in ids.enumerated() {
            let u = Unit(Self.specs[id]!, .ally, x: xs[i], y: ys[i])
            allies.append(u); world.addChild(u.node); u.node.zPosition = 100 - ys[i]
            setPose(u, "idle")
        }
        syn.fire = true; syn.needle = true      // both pairs are in the prototype party
        synergyText = ["불꽃 사냥 · 사냥꾼+마녀: 3번째 화살이 불붙이고, 불붙은 적에게 마법이 닿으면 폭발",
                       "바늘 방벽 · 재단사+여관주인: 방벽이 깨지면 바늘이 튀어 적을 찌름"]
        waveText = "첫 번째 밤"
        speedMultiplier = 1; halted = false; speed = 1
        damageBonus = bonus == "attack" ? 1.2 : 1; hpBonus = bonus == "hp" ? 1.2 : 1
        for a in allies { a.hp *= hpBonus }
        phase = .fight
        spawnWave()
    }

    private func spawnWave() {
        guard wave < Self.waves.count else { return }
        let ids = Self.waves[wave]
        let boss = ids.first == "slime_king"
        waveText = boss ? "첫 번째 밤 · 보스 슬라임킹" : "첫 번째 밤 · \(wave + 1)/\(Self.waves.count - 1) 파도"
        for (i, id) in ids.enumerated() {
            let y = groundY + CGFloat([6, -8, 10, -2][i % 4])
            let u = Unit(Self.specs[id]!, .foe, x: size.width + 60 + CGFloat(i) * 54, y: y)
            u.home = 0
            foes.append(u); world.addChild(u.node); u.node.zPosition = 100 - y
            setPose(u, "walk")
        }
        if boss { banner("슬라임킹 등장!") ; shake(6) }
        else if wave == 0 { banner("슬라임이 몰려온다") }
    }

    // MARK: loop
    override func update(_ currentTime: TimeInterval) {
        guard phase == .fight, !halted else { lastUpdate = currentTime; return }
        var dt = lastUpdate == 0 ? 0 : currentTime - lastUpdate
        lastUpdate = currentTime
        dt = min(dt, 0.05) * Double(speedMultiplier)
        clock += dt
        step(dt)
    }

    private func step(_ dt: TimeInterval) {
        for u in allies + foes where u.alive {
            if u.burn > 0 {
                u.burn -= dt; u.burnTick -= dt
                if u.burnTick <= 0 { u.burnTick = 1; hurt(u, 3, from: nil, chain: 9, color: .orange) }
            }
            u.poseTime += dt
            if u.busy > 0 { u.busy -= dt }
            if let p = u.pending, clock >= p.at { u.pending = nil; strike(u, p.target) }
            guard u.alive, u.busy <= 0 else { animate(u); continue }
            u.cd -= dt
            let enemies = (u.side == .ally ? foes : allies).filter { $0.alive }
            guard let target = enemies.min(by: { abs($0.x - u.x) < abs($1.x - u.x) }) else { continue }
            let dist = abs(target.x - u.x)
            if dist <= u.spec.range {
                if u.cd <= 0 {
                    u.cd = u.spec.cooldown
                    u.busy = 0.34
                    setPose(u, "attack")
                    u.pending = (target, clock + 0.17)
                } else if u.pose != "attack" { setPose(u, "idle") }
            } else {
                // allies hold near home but step up to chase; foes always advance
                let dir: CGFloat = target.x > u.x ? 1 : -1
                let leash: CGFloat = u.side == .ally ? 330 : 9999
                if u.side == .foe || u.x < leash || dir < 0 {
                    u.x += dir * u.spec.speed * CGFloat(dt)
                    setPose(u, "walk")
                } else { setPose(u, "idle") }
            }
            animate(u)
        }
        allies.forEach { $0.refreshBars() }; foes.forEach { $0.refreshBars() }
        // separate overlapping same-side units a little
        for group in [allies, foes] {
            let alive = group.filter { $0.alive }.sorted { $0.x < $1.x }
            for (a, b) in zip(alive, alive.dropFirst()) where b.x - a.x < 28 { b.x += 14 * CGFloat(dt) }
        }
        // wave logic
        if foes.allSatisfy({ !$0.alive }) {
            waveGap += dt
            if waveGap > 1.0 {
                waveGap = 0; wave += 1
                if wave >= Self.waves.count { finish(true) } else { spawnWave() }
            }
        }
        if allies.allSatisfy({ !$0.alive }) { finish(false) }
    }

    private func finish(_ win: Bool) {
        guard phase == .fight else { return }
        phase = win ? .won : .lost
        banner(win ? "밤이 한 번 지났다" : "여관의 불이 꺼졌다")
        InnSound.play(win ? "victory" : "defeat")
    }

    // MARK: combat
    private func strike(_ u: Unit, _ target: Unit) {
        guard u.alive else { return }
        var t = target
        if !t.alive, let n = (u.side == .ally ? foes : allies).first(where: { $0.alive }) { t = n }
        u.attacks += 1
        let boost = u.side == .ally ? damageBonus : 1
        let dmg = u.spec.atk * boost
        let from = CGPoint(x: u.x + (u.side == .ally ? 24 : -24), y: u.node.position.y + u.spec.height * 0.55)
        let fly = { (color: UIColor, done: @escaping () -> Void) in
            let p = SKShapeNode(circleOfRadius: u.spec.id == "witch" ? 6 : 4)
            p.fillColor = color; p.strokeColor = .clear; p.position = from; p.zPosition = 500
            self.world.addChild(p)
            let to = CGPoint(x: t.x, y: t.node.position.y + t.spec.height * 0.5)
            let time = max(0.08, TimeInterval(hypot(to.x - from.x, to.y - from.y) / 520))
            p.run(.sequence([.move(to: to, duration: time), .removeFromParent()]), completion: done)
        }
        switch u.spec.id {
        case "hunter":
            let ignite = syn.fire && u.attacks % 3 == 0
            fly(ignite ? .orange : UIColor(red: 0.95, green: 0.9, blue: 0.7, alpha: 1)) { [weak self] in
                guard let self, t.alive else { return }
                self.hurt(t, dmg, from: u, chain: 0)
                if ignite { t.burn = 3; t.burnTick = 1; self.pop("불붙음", at: t, .orange) }
            }
        case "witch":
            fly(UIColor(red: 0.7, green: 0.5, blue: 1, alpha: 1)) { [weak self] in
                guard let self else { return }
                let burning = t.burn > 0
                self.blast(at: t.x, radius: 55, dmg: dmg, by: u, chain: 0)
                if burning && self.syn.fire { self.explode(t, chain: 1) }
            }
        case "innkeeper":
            fly(UIColor(red: 1, green: 0.85, blue: 0.4, alpha: 1)) { [weak self] in
                guard let self, t.alive else { return }
                self.hurt(t, dmg, from: u, chain: 0)
            }
            if u.attacks % 5 == 0 {
                for a in allies where a.alive { a.hp = min(a.spec.hp, a.hp + 5); pop("+5", at: a, .green) }
                InnSound.play("coin", volume: 0.5)
            }
        case "tailor":
            hurt(t, dmg, from: u, chain: 0)
            if u.attacks % 3 == 0, let ally = allies.filter({ $0.alive }).min(by: { $0.hp / $0.spec.hp < $1.hp / $1.spec.hp }) {
                ally.shield += 18; pop("방벽 +18", at: ally, .cyan)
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
                for a in allies where a.alive && abs(a.x - u.x) < 150 { hurt(a, dmg * 0.9, from: u, chain: 0) }
                pop("내려치기!", at: u, .yellow)
            } else { hurt(t, dmg, from: u, chain: 0) }
        default:
            hurt(t, dmg, from: u, chain: 0)
        }
        InnSound.play("tick", volume: 0.5)
    }

    private func blast(at x: CGFloat, radius: CGFloat, dmg: CGFloat, by: Unit?, chain: Int) {
        let ring = SKShapeNode(circleOfRadius: radius)
        ring.strokeColor = UIColor(red: 0.7, green: 0.5, blue: 1, alpha: 1); ring.fillColor = .clear; ring.lineWidth = 2
        ring.position = CGPoint(x: x, y: groundY + 20); ring.zPosition = 400; world.addChild(ring)
        ring.run(.sequence([.group([.fadeOut(withDuration: 0.3), .scale(to: 1.3, duration: 0.3)]), .removeFromParent()]))
        for f in foes where f.alive && abs(f.x - x) <= radius { hurt(f, dmg, from: by, chain: chain) }
    }

    /// Chain step: an exploding burning enemy hurts and ignites neighbours. Stops after 2 steps.
    private func explode(_ source: Unit, chain: Int) {
        guard chain <= 2 else { return }
        chainText = "연쇄 ×\(chain)"
        pop("폭발 ×\(chain)", at: source, .orange)
        let spark = SKShapeNode(circleOfRadius: 40)
        spark.fillColor = UIColor.orange.withAlphaComponent(0.35); spark.strokeColor = .clear
        spark.position = CGPoint(x: source.x, y: groundY + 20); spark.zPosition = 450; world.addChild(spark)
        spark.run(.sequence([.fadeOut(withDuration: 0.35), .removeFromParent()]))
        source.burn = 0
        for f in foes where f.alive && f !== source && abs(f.x - source.x) <= 75 {
            hurt(f, 10, from: nil, chain: chain, color: .orange)
            if chain < 2 { f.burn = 3; f.burnTick = 1; explode(f, chain: chain + 1) }
        }
        run(.sequence([.wait(forDuration: 1.2), .run { [weak self] in self?.chainText = "" }]), withKey: "chainText")
    }

    private func hurt(_ u: Unit, _ amount: CGFloat, from: Unit?, chain: Int, color: UIColor = .white) {
        guard u.alive else { return }
        var left = amount
        if u.shield > 0 {
            let soak = min(u.shield, left); u.shield -= soak; left -= soak
            if u.shield <= 0 && syn.needle && u.side == .ally { needleBurst(from: u) }
        }
        u.hp -= left
        pop("\(Int(amount.rounded()))", at: u, color)
        u.sprite.run(.sequence([.colorize(with: .white, colorBlendFactor: 0.8, duration: 0.04), .colorize(withColorBlendFactor: 0, duration: 0.1)]))
        if u.hp <= 0 { die(u) } else if u.busy <= 0 { u.busy = 0.18; setPose(u, "hit") }
    }

    private func needleBurst(from u: Unit) {
        pop("바늘!", at: u, .cyan)
        for f in foes.filter({ $0.alive }).sorted(by: { abs($0.x - u.x) < abs($1.x - u.x) }).prefix(2) {
            let n = SKShapeNode(rectOf: CGSize(width: 10, height: 2))
            n.fillColor = .cyan; n.strokeColor = .clear; n.position = CGPoint(x: u.x, y: u.node.position.y + 40); n.zPosition = 500
            world.addChild(n)
            n.run(.sequence([.move(to: CGPoint(x: f.x, y: f.node.position.y + 30), duration: 0.18), .removeFromParent()])) { [weak self] in
                self?.hurt(f, 9, from: nil, chain: 9, color: .cyan)
            }
        }
    }

    private func die(_ u: Unit) {
        u.alive = false; u.pending = nil
        u.bar.size.width = 0
        setPose(u, "down")
        u.node.zPosition = 0
        if u.side == .foe { InnSound.play("poof", volume: 0.4) }
        if u.spec.id == "slime_king" { shake(8) }
        u.node.run(.sequence([.wait(forDuration: 1.1), .fadeOut(withDuration: 0.5), .removeFromParent()]))
    }

    // MARK: visuals
    private func frames(_ u: Unit, _ pose: String) -> [SKTexture] {
        let key = u.spec.id + pose
        if let t = textures[key] { return t }
        let n = u.spec.counts[pose] ?? 1
        let list = (0..<n).compactMap { InnArt.texture("b_\(u.spec.id)_\(pose)_\($0)") }
        textures[key] = list
        return list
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
        let fps: Double = u.pose == "attack" ? 12 : (u.pose == "down" ? 7 : (u.pose == "hit" ? 10 : 5))
        var i = Int(u.poseTime * fps)
        i = (u.pose == "down" || u.pose == "attack" || u.pose == "hit") ? min(i, list.count - 1) : i % list.count
        u.sprite.texture = list[i]
        if u.pose == "attack" && u.poseTime > 0.34 { u.pose = "idle" }
        if u.pose == "hit" && u.poseTime > 0.2 { u.pose = "idle" }
    }

    private func pop(_ text: String, at u: Unit, _ color: UIColor) {
        let l = SKLabelNode(text: text)
        l.fontName = "AvenirNext-Bold"; l.fontSize = 13; l.fontColor = color
        l.position = CGPoint(x: u.x + CGFloat.random(in: -8...8), y: u.node.position.y + u.spec.height + 18)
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

    /// Stage 1 reward (2 pick 1), applied on the next run of the same fight for now.
    func apply(bonus: String) { self.bonus = bonus }
}
