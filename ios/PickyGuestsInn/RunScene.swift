import Combine
import SpriteKit
import UIKit

/// Party battle board: guests line up on the left (front on the right), monsters on the right.
/// The yard background is dusk during the day and night during the fight; without art it falls back to white.
final class RunScene: SKScene, ObservableObject {
    struct Live: Equatable {
        var wave = 0
        var waves = 0
        var kills = 0
        var fallen = 0
        var between = false
        var soupLeft = 0
        var soupAmount = 0
        var partyHP = 0
        var soupUsed: Bool { soupLeft == 0 }
    }

    @Published private(set) var run: RunState
    @Published private(set) var selected: Guest?
    @Published private(set) var battlePaused = false
    @Published private(set) var live = Live()

    /// Feet line: y=1012 of the 1512px yard art, at half scale and measured from the bottom.
    static let ground: CGFloat = 250
    static let partyFront: CGFloat = 600
    static let partyGap: CGFloat = 118
    static let foeFront: CGFloat = 790
    static let foeGap: CGFloat = 112

    private let world = SKNode()
    private let stage = SKNode()
    private let ghosts = SKNode()
    private let pieces = SKNode()
    private let overlay = SKNode()
    private var battle: PartyBattle?
    private var lastTime: TimeInterval?
    private var accumulator = 0.0
    private var built = false
    private var stageArt = ""
    private var hasYard = false
    /// Last drawn spot of every monster this night, so hits on a monster that just fell still show.
    private var foeSpots: [Int: (kind: EnemyKind, point: CGPoint)] = [:]
    /// A guest being dragged along the line: where the finger is and whether it has moved yet.
    private var drag: (guest: Guest, x: CGFloat, start: CGPoint, moved: Bool)?
    /// Hit stop after a kill, in seconds.
    private var freeze = 0.0
    private var lastKills = 0
    private var lastPartyHP = 0
    /// Effects already answered with sparks and sound.
    private var seenEffects = Set<Int>()
    /// Guests whose skill name already floated up this wave.
    private var calledOut = Set<Guest>()
    /// The night is over and the closing moment is playing; the fight no longer steps.
    private var finishing = false
    /// Banners and flashes that sit above the yard and do not zoom with it.
    private let finaleLayer = SKNode()
    private var lastFall: CGPoint?

    init(seed: UInt64 = UInt64.random(in: 1...UInt64.max)) {
        run = RunState(seed: seed)
        super.init(size: CGSize(width: InnBoard.width, height: InnBoard.height))
        scaleMode = .aspectFill
        backgroundColor = UIColor(red: 0.06, green: 0.06, blue: 0.13, alpha: 1)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("Use RunScene()") }

    override func didMove(to view: SKView) {
        guard !built else { return }
        built = true
        stage.zPosition = -10
        ghosts.zPosition = 4
        pieces.zPosition = 5
        overlay.zPosition = 20
        finaleLayer.zPosition = 30
        addChild(world)
        addChild(finaleLayer)
        [stage, ghosts, pieces, overlay].forEach(world.addChild)
        InnSound.music(.camp)
        repaint()
    }

    var inBattle: Bool { run.phase == .night && battle != nil }
    var canArrange: Bool { run.phase == .day || battle?.state == .between }
    /// The line as it stands now (the battle's line at night).
    var lineup: [Guest] { battle?.lineup ?? run.guests }

    func member(_ guest: Guest) -> PartyBattle.Member? { battle?.members[guest] }

    // MARK: - Commands from the panel

    func newRun() {
        battle = nil
        run = RunState(seed: UInt64.random(in: 1...UInt64.max))
        selected = nil
        battlePaused = false
        live = Live()
        foeSpots = [:]
        ghosts.removeAllChildren()
        resetFinale()
        repaint()
    }

    /// Shows or hides the guest's card.
    func select(_ guest: Guest?) {
        selected = guest == nil || selected == guest ? nil : guest
        repaint()
    }

    /// Moves a guest to a place in the line (0 is the front).
    func place(_ guest: Guest, at target: Int) {
        guard canArrange, var index = lineup.firstIndex(of: guest) else { return }
        let goal = max(0, min(lineup.count - 1, target))
        while index != goal {
            let step = goal > index ? 1 : -1
            move(guest, by: step)
            index += step
        }
    }

    func move(_ guest: Guest, by offset: Int) {
        guard canArrange else { return }
        if run.phase == .day {
            run.move(guest, by: offset)
        } else if var game = battle, let i = game.lineup.firstIndex(of: guest), game.lineup.indices.contains(i + offset) {
            var order = game.lineup
            order.swapAt(i, i + offset)
            game.reorder(order)
            battle = game
            objectWillChange.send()
        }
        repaint()
    }

    private func swap(_ a: Guest, _ b: Guest) {
        if run.phase == .day {
            run.swap(a, b)
        } else if var game = battle, let i = game.lineup.firstIndex(of: a), let j = game.lineup.firstIndex(of: b) {
            var order = game.lineup
            order.swapAt(i, j)
            game.reorder(order)
            battle = game
        }
    }

    func openRoom() {
        run.openRoom()
        InnSound.play("coin")
        repaint()
    }

    func welcome(_ guest: Guest) {
        run.welcome(guest)
        InnSound.play("welcome")
        InnRecord.meet(guest)
        selected = nil
        repaint()
    }

    func skipOffer() {
        run.skipOffer()
        repaint()
    }

    func beginNight() {
        guard let next = run.battle() else { return }
        InnRecord.see(run.tonight.flatMap { $0 })
        run.beginNight()
        lastKills = 0
        lastPartyHP = next.members.values.reduce(0) { $0 + $1.hp }
        freeze = 0
        battle = next
        selected = nil
        battlePaused = false
        lastTime = nil
        accumulator = 0
        foeSpots = [:]
        seenEffects = []
        calledOut = []
        ghosts.removeAllChildren()
        resetFinale()
        publish(next)
        repaint()
        banner("\(run.night)째 밤 · 무리 1/\(next.waves.count)", size: 30)
        InnSound.play("wave_start")
        InnSound.music(.battle)
    }

    func continueWave() {
        guard var game = battle else { return }
        game.continueWave()
        battle = game
        selected = nil
        lastTime = nil
        calledOut = []
        publish(game)
        repaint()
        banner("무리 \(game.wave + 1)/\(game.waves.count)", size: 30)
        InnSound.play("wave_start")
    }

    func serveSoup() {
        guard var game = battle else { return }
        game.serveSoup()
        battle = game
        publish(game)
        repaint()
    }

    func togglePause() {
        guard battle?.state == .fighting else { return }
        battlePaused.toggle()
        lastTime = nil
    }

    func farewell(_ guest: Guest) {
        run.farewell(guest)
        InnRecord.farewell(guest)
        InnSound.play("farewell")
        repaint()
    }

    func nextDay() {
        run.nextDay()
        InnSound.music(.camp)
        selected = nil
        repaint()
    }

    private func publish(_ game: PartyBattle) {
        let next = Live(wave: game.wave, waves: game.waves.count, kills: game.kills, fallen: game.fallen,
                        between: game.state == .between, soupLeft: game.soupLeft, soupAmount: game.soupAmount,
                        partyHP: game.members.values.reduce(0) { $0 + $1.hp })
        if next != live { live = next }
    }

    // MARK: - Input and loop

    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard let touch = touches.first else { return }
        let p = touch.location(in: self)
        let order = lineup
        guard let index = order.indices.min(by: { abs(partyX($0) - p.x) < abs(partyX($1) - p.x) }),
              abs(partyX(index) - p.x) < Self.partyGap / 2, p.y > Self.ground - 40, p.y < Self.ground + 180 else {
            if selected != nil { select(nil) }
            return
        }
        drag = (order[index], p.x, p, false)
    }

    override func touchesMoved(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard let touch = touches.first, var current = drag, canArrange else { return }
        let p = touch.location(in: self)
        if !current.moved && hypot(p.x - current.start.x, p.y - current.start.y) < 14 { return }
        current.moved = true
        current.x = p.x
        drag = current
        repaint()
    }

    override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard let current = drag else { return }
        drag = nil
        if current.moved {
            place(current.guest, at: slot(for: current.x))
            repaint()
        } else {
            select(current.guest)
        }
    }

    override func touchesCancelled(_ touches: Set<UITouch>, with event: UIEvent?) {
        drag = nil
        repaint()
    }

    /// The place in the line nearest to a point on the ground.
    private func slot(for x: CGFloat) -> Int {
        let index = Int(((Self.partyFront - x) / Self.partyGap).rounded())
        return max(0, min(lineup.count - 1, index))
    }

    /// The line as drawn: while dragging, the dragged guest already sits where it would land.
    private var shownLine: [Guest] {
        var order = lineup
        guard let current = drag, current.moved, let from = order.firstIndex(of: current.guest) else { return order }
        order.remove(at: from)
        order.insert(current.guest, at: min(order.count, slot(for: current.x)))
        return order
    }

    private func shake(_ strength: CGFloat) {
        guard world.action(forKey: "shake") == nil else { return }
        let moves = (0..<4).map { i -> SKAction in
            let side: CGFloat = i % 2 == 0 ? 1 : -1
            return SKAction.moveTo(x: side * strength * CGFloat(4 - i) / 4, duration: 0.035)
        }
        world.run(SKAction.sequence(moves + [SKAction.moveTo(x: 0, duration: 0.035)]), withKey: "shake")
    }

    override func update(_ currentTime: TimeInterval) {
        guard run.phase == .night, !battlePaused, !finishing, var game = battle, game.state == .fighting else {
            lastTime = nil
            return
        }
        defer { lastTime = currentTime }
        guard let lastTime else { return }
        let delta = min(0.10, currentTime - lastTime)
        if freeze > 0 {
            freeze -= delta
            return
        }
        accumulator += delta
        let step = 1.0 / 60
        while accumulator >= step && game.state == .fighting {
            game.step(step)
            accumulator -= step
        }
        publish(game)
        let partyHP = game.members.values.reduce(0) { $0 + $1.hp }
        if game.kills > lastKills {
            freeze = 0.06
            shake(3)
        } else if partyHP < lastPartyHP {
            shake(2)
        }
        lastKills = game.kills
        lastPartyHP = partyHP
        react(to: game)
        switch game.state {
        case .won, .lost:
            battle = game
            paint(game) // lets the last monster fall
            startFinale(game)
        case .between:
            battle = game
            accumulator = 0
            repaint()
            banner("무리를 물리쳤어요", size: 28)
            InnSound.play("wave_clear")
        case .fighting:
            battle = game
            paint(game)
        }
    }

    // MARK: - Layout

    private func partyX(_ index: Int) -> CGFloat { Self.partyFront - CGFloat(index) * Self.partyGap }
    private func foeX(_ index: Int) -> CGFloat { Self.foeFront + CGFloat(index) * Self.foeGap }

    // MARK: - Drawing

    private var ink: UIColor { hasYard ? UIColor(red: 0.98, green: 0.93, blue: 0.84, alpha: 1) : UIColor(white: 0.3, alpha: 1) }
    private var faint: UIColor { hasYard ? UIColor(white: 0.85, alpha: 0.8) : UIColor(white: 0.6, alpha: 1) }

    private func repaint() {
        paint(battle)
    }

    private func label(_ text: String, at point: CGPoint, size: CGFloat, color: UIColor, bold: Bool = true) -> SKNode {
        let node = SKNode()
        node.position = point
        if hasYard {
            let shadow = SKLabelNode(fontNamed: InnFont.spriteName(bold: bold))
            shadow.text = text
            shadow.fontSize = size
            shadow.fontColor = UIColor(white: 0, alpha: 0.65)
            shadow.verticalAlignmentMode = .center
            shadow.position = CGPoint(x: 1.5, y: -2)
            node.addChild(shadow)
        }
        let face = SKLabelNode(fontNamed: InnFont.spriteName(bold: bold))
        face.text = text
        face.fontSize = size
        face.fontColor = color
        face.verticalAlignmentMode = .center
        node.addChild(face)
        return node
    }

    /// HP bar in the hand-drawn frame (96x16 art, fill area 78x6 at 9,5) or a plain bar without art.
    private func bar(_ fraction: Double, at point: CGPoint, width: CGFloat, color: UIColor) -> SKNode {
        let node = SKNode()
        node.position = point
        let amount = CGFloat(max(0, min(1, fraction)))
        if let frame = InnArt.icon("ui_hp_frame") {
            let scale = width / 96
            let back = SKSpriteNode(color: UIColor(white: 0.1, alpha: 0.8), size: CGSize(width: 78 * scale, height: 6 * scale))
            back.position = CGPoint(x: 0, y: 0)
            node.addChild(back)
            let fill = SKSpriteNode(color: color, size: CGSize(width: 78 * scale * amount, height: 6 * scale))
            fill.anchorPoint = CGPoint(x: 0, y: 0.5)
            fill.position = CGPoint(x: -width / 2 + 9 * scale, y: 0)
            node.addChild(fill)
            node.addChild(SKSpriteNode(texture: frame, size: CGSize(width: width, height: 16 * scale)))
        } else {
            node.addChild(SKSpriteNode(color: UIColor(white: 0.85, alpha: 1), size: CGSize(width: width, height: 7)))
            let fill = SKSpriteNode(color: color, size: CGSize(width: width * amount, height: 7))
            fill.anchorPoint = CGPoint(x: 0, y: 0.5)
            fill.position = CGPoint(x: -width / 2, y: 0)
            node.addChild(fill)
        }
        return node
    }

    private func paintStage() {
        let wanted = run.phase == .night ? "battle_yard_night_01" : "battle_yard_dusk_01"
        guard wanted != stageArt else { return }
        stageArt = wanted
        stage.removeAllChildren()
        if let yard = InnArt.texture(wanted) {
            hasYard = true
            yard.filteringMode = .linear
            let node = SKSpriteNode(texture: yard, size: size)
            node.position = CGPoint(x: size.width / 2, y: size.height / 2)
            stage.addChild(node)
            return
        }
        hasYard = false
        let line = SKShapeNode(rectOf: CGSize(width: size.width - 80, height: 2))
        line.fillColor = UIColor(white: 0.75, alpha: 1)
        line.strokeColor = .clear
        line.position = CGPoint(x: size.width / 2, y: Self.ground)
        stage.addChild(line)
        stage.addChild(label("여관", at: CGPoint(x: 70, y: Self.ground + 60), size: 20, color: UIColor(white: 0.55, alpha: 1)))
        stage.addChild(label("숲길 →", at: CGPoint(x: size.width - 90, y: Self.ground + 60), size: 18,
                             color: UIColor(white: 0.6, alpha: 1), bold: false))
    }

    private func paint(_ game: PartyBattle?) {
        paintStage()
        pieces.removeAllChildren()
        overlay.removeAllChildren()
        paintParty(game)
        paintFoes(game)
        if let game { paintEffects(game) }
    }

    private func frame(for guest: Guest, member: PartyBattle.Member?, disturbed: Bool) -> Int {
        guard let member, member.alive, !disturbed else { return 0 }
        if member.lunge > 0.2 { return 2 }
        if member.lunge > 0 { return 3 }
        if guest.spec.ability.timed && member.cooldown < 0.3 { return 1 }
        return 0
    }

    private func paintParty(_ game: PartyBattle?) {
        let order = shownLine
        let disturbedSet = game?.disturbed ?? PartyBattle.disturbedGuests(in: order)
        let slots = run.phase == .night ? order.count : max(run.rooms, order.count)
        for index in 0..<RunState.maxRooms {
            let x = partyX(index)
            if index >= slots || index >= order.count {
                let open = index < slots
                let pad = SKShapeNode(ellipseOf: CGSize(width: 86, height: 18))
                pad.fillColor = open ? UIColor(white: 1, alpha: hasYard ? 0.12 : 0.9) : .clear
                pad.strokeColor = UIColor(white: hasYard ? 1 : 0.8, alpha: open ? 0.45 : 0.15)
                pad.position = CGPoint(x: x, y: Self.ground)
                pieces.addChild(pad)
                if run.phase == .day && open {
                    pieces.addChild(label("빈 방", at: CGPoint(x: x, y: Self.ground - 22), size: 13, color: faint, bold: false))
                }
                continue
            }
            let guest = order[index]
            let member = game?.members[guest]
            let alive = member?.alive ?? true
            let disturbed = disturbedSet.contains(guest)
            var position = CGPoint(x: x, y: Self.ground)
            if let member, member.lunge > 0, guest.spec.ability.attacks { position.x += CGFloat(min(member.lunge, 0.35) * 40) }
            let lifted = drag?.moved == true && drag?.guest == guest
            if lifted, let current = drag {
                position = CGPoint(x: current.x, y: Self.ground + 14)
            }

            let shade = SKShapeNode(ellipseOf: CGSize(width: 70, height: 14))
            shade.fillColor = UIColor(white: 0, alpha: 0.3)
            shade.strokeColor = .clear
            shade.position = CGPoint(x: x, y: Self.ground)
            pieces.addChild(shade)
            if selected == guest {
                let ring = SKShapeNode(ellipseOf: CGSize(width: 96, height: 22))
                ring.fillColor = UIColor.systemYellow.withAlphaComponent(0.25)
                ring.strokeColor = .systemOrange
                ring.lineWidth = 2
                ring.position = CGPoint(x: x, y: Self.ground)
                pieces.addChild(ring)
            }
            if let cel = InnArt.cel(guest, frame(for: guest, member: member, disturbed: disturbed)) ?? InnArt.cel(guest, 0) {
                let node = SKSpriteNode(texture: cel.texture, size: cel.size)
                node.anchorPoint = CGPoint(x: cel.anchor / cel.size.width, y: 0)
                node.position = position
                if lifted { node.setScale(1.08) }
                if game?.effects.contains(where: { $0.kind == .bite && $0.guest == guest && $0.remaining > 0.56 }) == true {
                    node.color = .white
                    node.colorBlendFactor = 0.75
                }
                if !alive {
                    node.alpha = 0.35
                    node.zRotation = .pi / 2
                }
                pieces.addChild(node)
            }
            let top = Self.ground + CGFloat(guest.logicalHeight) * 2 + 14
            let hp = member.map { Double($0.hp) / Double($0.maxHP) } ?? 1
            pieces.addChild(bar(hp, at: CGPoint(x: x, y: top), width: 72,
                                color: hp > 0.35 ? .systemGreen : .systemRed))
            if let member {
                pieces.addChild(label("\(member.hp)", at: CGPoint(x: x + 48, y: top), size: 12, color: ink))
            }
            if index == 0 && run.phase == .day {
                pieces.addChild(label("앞줄", at: CGPoint(x: x, y: Self.ground - 22), size: 13, color: ink))
            }
            if disturbed && alive {
                pieces.addChild(label("방해", at: CGPoint(x: x, y: top + 20), size: 14, color: .systemOrange))
            } else if run.wishesMet.contains(guest) && run.phase != .night {
                pieces.addChild(label("소원", at: CGPoint(x: x, y: top + 20), size: 14, color: .systemYellow))
            }
        }
    }

    /// Picks the frame for a monster from its state: hurt, attacking (by lunge time), or idle loop.
    private func foeFrame(_ foe: PartyBattle.Foe, clock: Double) -> String {
        if foe.hurt > 0 { return foe.kind.frames(.hit)[0] }
        if foe.lunge > 0 {
            let attack = foe.kind.frames(.attack)
            let played = 0.35 - foe.lunge
            return attack[played < 0.12 ? 0 : played < 0.2 ? 1 : min(2, attack.count - 1)]
        }
        let idle = foe.kind.frames(.idle)
        let beat = foe.kind == .moth ? 0.1 : 0.4
        let index = Int((clock + Double(foe.id) * 0.13) / beat) % idle.count
        return idle[max(0, index)]
    }

    private func paintFoes(_ game: PartyBattle?) {
        let foes: [PartyBattle.Foe]
        let preview: Bool
        if let game {
            foes = game.foes
            preview = false
        } else if run.phase == .day, let first = run.tonight.first {
            foes = first.enumerated().map { PartyBattle.Foe(id: -$0.offset - 1, kind: $0.element, hp: $0.element.hp, cooldown: 1) }
            preview = true
        } else {
            return
        }
        let clock = game?.elapsed ?? 0
        if let game, !foeSpots.isEmpty {
            let present = Set(foes.map(\.id))
            // A monster that was drawn last frame and is gone now has just fallen: play it once, then mark it.
            for (id, spot) in foeSpots where !present.contains(id) && spot.point.y > -999 {
                fall(spot.kind, at: spot.point)
                foeSpots[id] = (spot.kind, CGPoint(x: spot.point.x, y: -999))
            }
            _ = game
        }
        for (index, foe) in foes.enumerated() {
            var position = CGPoint(x: foeX(index), y: Self.ground + CGFloat(foe.kind.art.hover * 2))
            if foe.kind.flying { position.y += CGFloat(sin(clock * 6 + Double(foe.id)) * 5) }
            if !preview { foeSpots[foe.id] = (foe.kind, position) }
            let shade = SKShapeNode(ellipseOf: CGSize(width: 50, height: 10))
            shade.fillColor = UIColor(white: 0, alpha: preview ? 0.12 : 0.3)
            shade.strokeColor = .clear
            shade.position = CGPoint(x: position.x, y: Self.ground)
            pieces.addChild(shade)
            let visualHeight = CGFloat(foe.kind.art.height * 2)
            if let cel = InnArt.foe(foe.kind, foeFrame(foe, clock: clock)) {
                let node = SKSpriteNode(texture: cel.texture, size: cel.size)
                node.anchorPoint = CGPoint(x: cel.anchor / cel.size.width, y: 0)
                node.position = position
                node.color = .white
                node.colorBlendFactor = foe.hurt > 0 ? 0.7 : 0
                node.alpha = preview ? 0.4 : (foe.visible ? 1 : 0.15)
                pieces.addChild(node)
            } else {
                let node = SKSpriteNode(color: .systemPurple, size: CGSize(width: visualHeight, height: visualHeight))
                node.anchorPoint = CGPoint(x: 0.5, y: 0)
                node.position = position
                node.alpha = preview ? 0.35 : (foe.visible ? 1 : 0.15)
                pieces.addChild(node)
            }
            if preview { continue }
            let top = position.y + visualHeight + 16
            pieces.addChild(bar(Double(foe.hp) / Double(foe.kind.hp), at: CGPoint(x: position.x, y: top), width: 58,
                                color: .systemRed))
            if let mark = InnArt.icon(foe.kind.targetsBack ? "ui_target_back" : "ui_target_front") {
                let icon = SKSpriteNode(texture: mark, size: CGSize(width: 20, height: 20))
                icon.position = CGPoint(x: position.x + 42, y: top)
                pieces.addChild(icon)
            } else {
                pieces.addChild(label(foe.kind.targetsBack ? "뒤" : "앞", at: CGPoint(x: position.x + 38, y: top), size: 12,
                                      color: foe.kind.targetsBack ? .systemPurple : ink))
            }
            if foe.chill > 0 {
                pieces.addChild(label("❄︎", at: CGPoint(x: position.x - 40, y: top), size: 14, color: .systemTeal))
            }
            if foe.kind.hidden && !foe.visible {
                pieces.addChild(label("?", at: CGPoint(x: position.x, y: position.y + visualHeight / 2), size: 22,
                                      color: .systemPurple))
            }
        }
    }

    /// Plays the monster's fall frames once and fades it out (lives outside the per-frame redraw).
    private func fall(_ kind: EnemyKind, at point: CGPoint) {
        let textures = kind.frames(.down).compactMap { InnArt.foe(kind, $0) }
        guard let first = textures.first else { return }
        let node = SKSpriteNode(texture: first.texture, size: first.size)
        node.anchorPoint = CGPoint(x: first.anchor / first.size.width, y: 0)
        node.position = CGPoint(x: point.x, y: Self.ground)
        ghosts.addChild(node)
        lastFall = CGPoint(x: point.x, y: Self.ground + 50)
        sparks(at: CGPoint(x: point.x, y: Self.ground + 30), color: UIColor(white: 0.92, alpha: 1), count: 10, reach: 70, size: 7)
        InnSound.play("poof")
        node.run(.sequence([
            .animate(with: textures.map(\.texture), timePerFrame: 0.2, resize: false, restore: false),
            .wait(forDuration: 0.3),
            .fadeOut(withDuration: 0.4),
            .removeFromParent()
        ]))
    }

    private func fx(_ prefix: String, age: Double, step: Double, at point: CGPoint, anchor: CGPoint) {
        let index = min(3, Int(age / step))
        guard index >= 0, let texture = InnArt.icon("\(prefix)_0\(index + 1)") else { return }
        let node = SKSpriteNode(texture: texture, size: CGSize(width: 64, height: 64))
        node.anchorPoint = anchor
        node.position = point
        overlay.addChild(node)
    }

    private func paintEffects(_ game: PartyBattle) {
        for effect in game.effects {
            let seconds = 0.7 - effect.remaining
            let age = seconds / 0.7
            let rise = CGFloat(age * 34)
            let fade = CGFloat(effect.remaining / 0.7)
            switch effect.kind {
            case .slash, .fire, .bolt, .hex, .shove, .frost:
                guard let foeID = effect.foe, let spot = foeSpots[foeID], spot.point.y > -999 || seconds < 0.5 else { continue }
                let x = spot.point.x
                if effect.kind == .fire {
                    // Fire art: 128px, anchor (13, 64) from the top-left, flame to the right.
                    fx("fx_fire", age: seconds, step: 0.09, at: CGPoint(x: x - 34, y: Self.ground + 26),
                       anchor: CGPoint(x: 13.0 / 128, y: 0.5))
                }
                var chills = effect.kind == .frost
                if let ability = effect.guest?.spec.ability, case .strike = ability { chills = true }
                if chills {
                    // Frost art: 128px, anchor (63, 106) from the top-left.
                    fx("fx_frost", age: seconds, step: 0.11, at: CGPoint(x: x, y: Self.ground),
                       anchor: CGPoint(x: 63.0 / 128, y: 1 - 106.0 / 128))
                }
                if effect.amount > 0 {
                    let color: UIColor
                    switch effect.kind {
                    case .fire: color = .systemOrange
                    case .bolt: color = UIColor(red: 0.95, green: 0.8, blue: 0.45, alpha: 1)
                    case .hex: color = .systemPurple
                    default: color = .systemTeal
                    }
                    let text = label("-\(effect.amount)", at: CGPoint(x: x, y: Self.ground + 90 + rise), size: 22, color: color)
                    text.alpha = fade
                    text.setScale(1 + CGFloat(max(0, 0.15 - seconds)) * 4)
                    overlay.addChild(text)
                }
                if effect.kind == .shove && age < 0.4 {
                    let text = label("밀어냄", at: CGPoint(x: x, y: Self.ground + 120), size: 13, color: ink)
                    text.alpha = fade
                    overlay.addChild(text)
                }
                if age < 0.35, effect.kind == .bolt || effect.kind == .hex, let guest = effect.guest,
                   let from = game.lineup.firstIndex(of: guest) {
                    let path = CGMutablePath()
                    let start = CGPoint(x: partyX(from) + 20, y: Self.ground + 50)
                    let end = CGPoint(x: x, y: Self.ground + 30)
                    let t = CGFloat(age / 0.35)
                    let tail = max(0, t - 0.3)
                    func along(_ u: CGFloat) -> CGPoint {
                        let lift = effect.kind == .bolt ? sin(u * .pi) * 40 : 0
                        return CGPoint(x: start.x + (end.x - start.x) * u, y: start.y + (end.y - start.y) * u + lift)
                    }
                    path.move(to: along(tail))
                    path.addLine(to: along(t))
                    let streak = SKShapeNode(path: path)
                    streak.strokeColor = (effect.kind == .hex ? UIColor.systemPurple : UIColor.systemYellow).withAlphaComponent(0.8)
                    streak.lineWidth = 3
                    overlay.addChild(streak)
                }
            case .bite:
                guard let guest = effect.guest, let index = game.lineup.firstIndex(of: guest) else { continue }
                let text = label("-\(effect.amount)", at: CGPoint(x: partyX(index), y: Self.ground + 100 + rise),
                                 size: 18, color: .systemRed)
                text.alpha = fade
                overlay.addChild(text)
            case .heal, .soup:
                guard effect.amount > 0, let guest = effect.guest, let index = game.lineup.firstIndex(of: guest) else { continue }
                let text = label("+\(effect.amount)", at: CGPoint(x: partyX(index), y: Self.ground + 110 + rise),
                                 size: 18, color: .systemGreen)
                text.alpha = fade
                overlay.addChild(text)
            }
        }
    }
}

// MARK: - Hit feedback and the closing moment

extension RunScene {
    /// Answers every new effect once: sparks where it lands, the guest's skill name, and its sound.
    fileprivate func react(to game: PartyBattle) {
        for effect in game.effects where !seenEffects.contains(effect.id) {
            burst(effect, in: game)
            InnSound.effect(effect, foe: effect.foe.flatMap { foeSpots[$0]?.kind })
            if let guest = effect.guest, effect.kind != .bite, !calledOut.contains(guest),
               let index = game.lineup.firstIndex(of: guest) {
                calledOut.insert(guest)
                callout(guest.skillName, at: CGPoint(x: partyX(index), y: Self.ground + CGFloat(guest.logicalHeight) * 2 + 44))
            }
        }
        seenEffects = Set(game.effects.map(\.id))
    }

    private func burst(_ effect: PartyBattle.Effect, in game: PartyBattle) {
        let icy = UIColor(red: 0.70, green: 0.92, blue: 1.0, alpha: 1)
        switch effect.kind {
        case .slash, .fire, .bolt, .hex, .shove, .frost:
            guard let id = effect.foe, let spot = foeSpots[id], spot.point.y > -999 else { return }
            let point = CGPoint(x: spot.point.x, y: Self.ground + 50)
            var chilly = effect.kind == .frost
            if let ability = effect.guest?.spec.ability, case .strike = ability { chilly = true }
            switch effect.kind {
            case .slash:
                slashArc(at: point, color: chilly ? icy : .white, heavy: chilly)
                sparks(at: point, color: chilly ? icy : UIColor(red: 1, green: 0.95, blue: 0.75, alpha: 1), count: chilly ? 10 : 7, reach: chilly ? 60 : 45, size: 6)
            case .fire:
                sparks(at: point, color: UIColor(red: 1, green: 0.62, blue: 0.2, alpha: 1), count: 9, reach: 50, size: 6)
                sparks(at: point, color: UIColor(red: 1, green: 0.9, blue: 0.4, alpha: 1), count: 4, reach: 30, size: 5)
            case .bolt:
                sparks(at: point, color: UIColor(red: 1, green: 0.88, blue: 0.5, alpha: 1), count: 5, reach: 35, size: 5)
            case .hex:
                sparks(at: point, color: UIColor(red: 0.78, green: 0.5, blue: 1, alpha: 1), count: 7, reach: 40, size: 5, rise: true)
            case .shove:
                slashArc(at: point, color: UIColor(red: 0.55, green: 0.8, blue: 1, alpha: 1), heavy: true)
                sparks(at: point, color: UIColor(red: 0.6, green: 0.85, blue: 1, alpha: 1), count: 10, reach: 55, size: 6)
            default:
                sparks(at: point, color: icy, count: 8, reach: 45, size: 5, rise: true)
            }
        case .bite:
            guard let guest = effect.guest, let index = game.lineup.firstIndex(of: guest) else { return }
            sparks(at: CGPoint(x: partyX(index) + 14, y: Self.ground + 60), color: UIColor(red: 1, green: 0.35, blue: 0.3, alpha: 1),
                   count: 6, reach: 40, size: 6)
        case .heal, .soup:
            guard let guest = effect.guest, let index = game.lineup.firstIndex(of: guest) else { return }
            sparks(at: CGPoint(x: partyX(index), y: Self.ground + 40), color: UIColor(red: 0.55, green: 1, blue: 0.55, alpha: 1),
                   count: 7, reach: 30, size: 6, rise: true)
        }
    }

    /// Square pixel bits flying out from a point (they live on after the per-frame redraw).
    fileprivate func sparks(at point: CGPoint, color: UIColor, count: Int, reach: CGFloat, size: CGFloat, rise: Bool = false) {
        let core = SKSpriteNode(color: .white, size: CGSize(width: size * 3, height: size * 3))
        core.position = point
        core.zRotation = .pi / 4
        ghosts.addChild(core)
        core.run(.sequence([.group([.scale(to: 0.2, duration: 0.12), .fadeOut(withDuration: 0.12)]), .removeFromParent()]))
        for i in 0..<count {
            let bit = SKSpriteNode(color: color, size: CGSize(width: size, height: size))
            bit.position = point
            ghosts.addChild(bit)
            let angle = rise ? CGFloat.random(in: 0.3...(.pi - 0.3)) : CGFloat(i) / CGFloat(count) * 2 * .pi + CGFloat.random(in: -0.3...0.3)
            let distance = reach * CGFloat.random(in: 0.55...1)
            let time = Double.random(in: 0.22...0.36)
            let move = SKAction.moveBy(x: cos(angle) * distance, y: sin(angle) * distance + (rise ? 20 : -6), duration: time)
            move.timingMode = .easeOut
            bit.run(.sequence([.group([move, .sequence([.wait(forDuration: time * 0.5), .fadeOut(withDuration: time * 0.5)])]),
                               .removeFromParent()]))
        }
    }

    private func slashArc(at point: CGPoint, color: UIColor, heavy: Bool) {
        let path = CGMutablePath()
        path.addArc(center: .zero, radius: heavy ? 46 : 36, startAngle: .pi * 0.75, endAngle: -.pi * 0.2, clockwise: true)
        let arc = SKShapeNode(path: path)
        arc.strokeColor = color
        arc.lineWidth = heavy ? 9 : 6
        arc.lineCap = .square
        arc.position = point
        arc.zRotation = CGFloat.random(in: -0.4...0.4)
        ghosts.addChild(arc)
        arc.run(.sequence([.group([.scale(to: 1.25, duration: 0.16), .fadeOut(withDuration: 0.16)]), .removeFromParent()]))
    }

    private func callout(_ text: String, at point: CGPoint) {
        let node = label(text, at: point, size: 15, color: UIColor(red: 1, green: 0.9, blue: 0.6, alpha: 1))
        node.setScale(0.6)
        ghosts.addChild(node)
        node.run(.sequence([
            .scale(to: 1.05, duration: 0.1),
            .scale(to: 1, duration: 0.06),
            .group([.moveBy(x: 0, y: 18, duration: 0.9), .sequence([.wait(forDuration: 0.6), .fadeOut(withDuration: 0.3)])]),
            .removeFromParent()
        ]))
    }

    /// A big word in the middle of the yard that pops in and fades.
    fileprivate func banner(_ text: String, size fontSize: CGFloat, color: UIColor = UIColor(red: 1, green: 0.93, blue: 0.72, alpha: 1),
                            hold: Double = 0.8) {
        let node = label(text, at: CGPoint(x: size.width / 2, y: size.height * 0.64), size: fontSize, color: color)
        node.setScale(0.3)
        finaleLayer.addChild(node)
        node.run(.sequence([
            .scale(to: 1.15, duration: 0.12),
            .scale(to: 1, duration: 0.08),
            .wait(forDuration: hold),
            .group([.fadeOut(withDuration: 0.3), .moveBy(x: 0, y: 14, duration: 0.3)]),
            .removeFromParent()
        ]))
    }

    /// The last monster falls in slow motion with the yard leaning in; then the morning comes.
    fileprivate func startFinale(_ game: PartyBattle) {
        finishing = true
        let won = game.state == .won
        world.removeAction(forKey: "shake")
        world.position = .zero
        let veil = SKSpriteNode(color: won ? .white : .black, size: size)
        veil.position = CGPoint(x: size.width / 2, y: size.height / 2)
        finaleLayer.addChild(veil)
        if won {
            ghosts.speed = 0.35
            let focus = lastFall ?? CGPoint(x: Self.foeFront, y: Self.ground + 50)
            let zoom: CGFloat = 1.18
            let lean = SKAction.group([
                .scale(to: zoom, duration: 0.3),
                .move(to: CGPoint(x: focus.x * (1 - zoom), y: focus.y * (1 - zoom)), duration: 0.3)
            ])
            lean.timingMode = .easeOut
            world.run(lean, withKey: "finale")
            veil.alpha = 0.75
            veil.run(.fadeOut(withDuration: 0.4))
            let last = run.night >= RunState.nights
            banner(last ? "여정을 지켜냈어요!" : "밤을 지켜냈어요!", size: 40, hold: 1.3)
            InnSound.play("victory")
        } else {
            veil.alpha = 0
            veil.run(.fadeAlpha(to: 0.45, duration: 0.6))
            banner("등불이 흔들려요…", size: 34, color: UIColor(red: 1, green: 0.6, blue: 0.55, alpha: 1), hold: 1.0)
            InnSound.play("defeat")
        }
        finaleLayer.run(.sequence([.wait(forDuration: won ? 2.1 : 1.7), .run { [weak self] in self?.endFinale(game) }]), withKey: "finale")
    }

    private func endFinale(_ game: PartyBattle) {
        resetFinale()
        battle = nil
        run.finish(game)
        selected = nil
        repaint()
        InnSound.music(.camp)
    }

    fileprivate func resetFinale() {
        finishing = false
        ghosts.speed = 1
        world.removeAllActions()
        world.setScale(1)
        world.position = .zero
        finaleLayer.removeAllActions()
        finaleLayer.removeAllChildren()
        lastFall = nil
    }
}

extension Guest {
    /// The skill name that floats up the first time a guest acts in a wave.
    var skillName: String {
        switch self {
        case .giant: return "서리 강타"
        case .dragon: return "불꽃 숨결"
        case .hunt: return "조준 사격"
        case .guide: return "등불"
        case .bard: return "빠른 박자"
        case .rabbit: return "약초 처방"
        case .swordsman: return "받아치기"
        case .witch: return "저주 안개"
        case .tailor: return "맞춤 옷"
        case .ferryman: return "물살 밀치기"
        case .courier: return "속달 투척"
        case .potter: return "흙 갑옷"
        case .librarian: return "옛 지식"
        case .bathkeeper: return "온천수"
        case .cook: return "따뜻한 수프"
        case .clockmaker: return "시간 멈춤"
        }
    }
}
