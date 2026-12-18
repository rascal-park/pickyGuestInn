import Combine
import SpriteKit
import UIKit

/// Party battle board: guests line up on the left (front on the right), monsters on the right.
/// Prototype stage: plain white yard and placeholder monster art until the yard background arrives.
final class RunScene: SKScene, ObservableObject {
    struct Live: Equatable {
        var wave = 0
        var waves = 0
        var kills = 0
        var fallen = 0
        var between = false
        var soupUsed = false
        var partyHP = 0
    }

    @Published private(set) var run: RunState
    @Published private(set) var selected: Guest?
    @Published private(set) var battlePaused = false
    @Published private(set) var live = Live()

    static let ground: CGFloat = 250
    static let partyFront: CGFloat = 600
    static let partyGap: CGFloat = 118
    static let foeFront: CGFloat = 790
    static let foeGap: CGFloat = 112

    private let stage = SKNode()
    private let pieces = SKNode()
    private let overlay = SKNode()
    private var battle: PartyBattle?
    private var lastTime: TimeInterval?
    private var accumulator = 0.0
    private var built = false

    init(seed: UInt64 = UInt64.random(in: 1...UInt64.max)) {
        run = RunState(seed: seed)
        super.init(size: CGSize(width: InnBoard.width, height: InnBoard.height))
        scaleMode = .aspectFit
        backgroundColor = .white
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("Use RunScene()") }

    override func didMove(to view: SKView) {
        guard !built else { return }
        built = true
        stage.zPosition = -10
        pieces.zPosition = 5
        overlay.zPosition = 20
        [stage, pieces, overlay].forEach(addChild)
        paintStage()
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
        repaint()
    }

    func select(_ guest: Guest) {
        guard canArrange, lineup.contains(guest) else { return }
        if let current = selected, current != guest {
            swap(current, guest)
            selected = nil
        } else {
            selected = selected == guest ? nil : guest
        }
        repaint()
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
        repaint()
    }

    func welcome(_ guest: Guest) {
        run.welcome(guest)
        selected = nil
        repaint()
    }

    func skipOffer() {
        run.skipOffer()
        repaint()
    }

    func beginNight() {
        guard let next = run.battle() else { return }
        run.beginNight()
        battle = next
        selected = nil
        battlePaused = false
        lastTime = nil
        accumulator = 0
        publish(next)
        repaint()
    }

    func continueWave() {
        guard var game = battle else { return }
        game.continueWave()
        battle = game
        selected = nil
        lastTime = nil
        publish(game)
        repaint()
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
        repaint()
    }

    func nextDay() {
        run.nextDay()
        selected = nil
        repaint()
    }

    private func publish(_ game: PartyBattle) {
        let next = Live(wave: game.wave, waves: game.waves.count, kills: game.kills, fallen: game.fallen,
                        between: game.state == .between, soupUsed: game.soupUsed,
                        partyHP: game.members.values.reduce(0) { $0 + $1.hp })
        if next != live { live = next }
    }

    // MARK: - Input and loop

    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard canArrange, let touch = touches.first else { return }
        let p = touch.location(in: self)
        let order = lineup
        guard let index = order.indices.min(by: { abs(partyX($0) - p.x) < abs(partyX($1) - p.x) }),
              abs(partyX(index) - p.x) < Self.partyGap / 2, p.y > Self.ground - 30, p.y < Self.ground + 170 else { return }
        select(order[index])
    }

    override func update(_ currentTime: TimeInterval) {
        guard run.phase == .night, !battlePaused, var game = battle, game.state == .fighting else {
            lastTime = nil
            return
        }
        defer { lastTime = currentTime }
        guard let lastTime else { return }
        accumulator += min(0.10, currentTime - lastTime)
        let step = 1.0 / 60
        while accumulator >= step && game.state == .fighting {
            game.step(step)
            accumulator -= step
        }
        publish(game)
        switch game.state {
        case .won, .lost:
            battle = nil
            run.finish(game)
            selected = nil
            repaint()
        case .between:
            battle = game
            accumulator = 0
            repaint()
        case .fighting:
            battle = game
            paint(game)
        }
    }

    // MARK: - Layout

    private func partyX(_ index: Int) -> CGFloat { Self.partyFront - CGFloat(index) * Self.partyGap }
    private func foeX(_ index: Int) -> CGFloat { Self.foeFront + CGFloat(index) * Self.foeGap }

    // MARK: - Drawing

    private func repaint() {
        paint(battle)
    }

    private func label(_ text: String, at point: CGPoint, size: CGFloat, color: UIColor, bold: Bool = true) -> SKLabelNode {
        let node = SKLabelNode(fontNamed: bold ? "AvenirNext-DemiBold" : "AvenirNext-Regular")
        node.text = text
        node.fontSize = size
        node.fontColor = color
        node.verticalAlignmentMode = .center
        node.position = point
        return node
    }

    private func bar(_ fraction: Double, at point: CGPoint, width: CGFloat, color: UIColor) -> SKNode {
        let node = SKNode()
        node.position = point
        let back = SKSpriteNode(color: UIColor(white: 0.85, alpha: 1), size: CGSize(width: width, height: 7))
        node.addChild(back)
        let fill = SKSpriteNode(color: color, size: CGSize(width: width * CGFloat(max(0, min(1, fraction))), height: 7))
        fill.anchorPoint = CGPoint(x: 0, y: 0.5)
        fill.position = CGPoint(x: -width / 2, y: 0)
        node.addChild(fill)
        return node
    }

    private func paintStage() {
        stage.removeAllChildren()
        let line = SKShapeNode(rectOf: CGSize(width: size.width - 80, height: 2))
        line.fillColor = UIColor(white: 0.75, alpha: 1)
        line.strokeColor = .clear
        line.position = CGPoint(x: size.width / 2, y: Self.ground)
        stage.addChild(line)
        stage.addChild(label("여관", at: CGPoint(x: 70, y: Self.ground + 60), size: 20,
                             color: UIColor(white: 0.55, alpha: 1)))
        let lamp = SKShapeNode(circleOfRadius: 14)
        lamp.fillColor = UIColor.systemOrange.withAlphaComponent(0.8)
        lamp.strokeColor = .clear
        lamp.position = CGPoint(x: 70, y: Self.ground + 110)
        stage.addChild(lamp)
        stage.addChild(label("숲길 →", at: CGPoint(x: size.width - 90, y: Self.ground + 60), size: 18,
                             color: UIColor(white: 0.6, alpha: 1), bold: false))
    }

    private func paint(_ game: PartyBattle?) {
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
        if guest.spec.ability.attacks && member.cooldown < 0.3 { return 1 }
        return 0
    }

    private func paintParty(_ game: PartyBattle?) {
        let order = lineup
        let disturbedSet = game?.disturbed ?? PartyBattle.disturbedGuests(in: order)
        let slots = run.phase == .night ? order.count : max(run.rooms, order.count)
        for index in 0..<RunState.maxRooms {
            let x = partyX(index)
            if index >= slots || index >= order.count {
                let open = index < slots
                let pad = SKShapeNode(rectOf: CGSize(width: 86, height: 14), cornerRadius: 7)
                pad.fillColor = open ? UIColor(white: 0.93, alpha: 1) : .clear
                pad.strokeColor = UIColor(white: open ? 0.8 : 0.88, alpha: 1)
                pad.position = CGPoint(x: x, y: Self.ground)
                pieces.addChild(pad)
                if run.phase == .day {
                    pieces.addChild(label(open ? "빈 방" : "잠김", at: CGPoint(x: x, y: Self.ground - 22), size: 13,
                                          color: UIColor(white: 0.6, alpha: 1), bold: false))
                }
                continue
            }
            let guest = order[index]
            let member = game?.members[guest]
            let alive = member?.alive ?? true
            let disturbed = disturbedSet.contains(guest)
            var position = CGPoint(x: x, y: Self.ground)
            if let member, member.lunge > 0 { position.x += CGFloat(min(member.lunge, 0.35) * 40) }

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
                if !alive {
                    node.alpha = 0.3
                    node.zRotation = .pi / 2
                }
                pieces.addChild(node)
            }
            let top = Self.ground + CGFloat(guest.logicalHeight) * 2 + 14
            let hp = member.map { Double($0.hp) / Double($0.maxHP) } ?? 1
            pieces.addChild(bar(hp, at: CGPoint(x: x, y: top), width: 70,
                                color: hp > 0.35 ? .systemGreen : .systemRed))
            if let member {
                pieces.addChild(label("\(member.hp)", at: CGPoint(x: x + 46, y: top), size: 12,
                                      color: UIColor(white: 0.35, alpha: 1)))
            }
            pieces.addChild(label(index == 0 ? "앞줄" : "\(index + 1)번째", at: CGPoint(x: x, y: Self.ground - 22),
                                  size: 13, color: UIColor(white: 0.45, alpha: 1), bold: index == 0))
            if disturbed && alive {
                pieces.addChild(label("방해", at: CGPoint(x: x, y: top + 20), size: 14, color: .systemOrange))
            } else if run.wishesMet.contains(guest) && run.phase != .night {
                pieces.addChild(label("소원", at: CGPoint(x: x, y: top + 20), size: 14, color: .systemYellow))
            }
        }
    }

    private func foeArt(_ kind: EnemyKind) -> (String, CGRect, CGSize, UIColor) {
        switch kind {
        case .slime: return ("slime", CGRect(x: 397, y: 131, width: 936, height: 657), CGSize(width: 62, height: 44), .systemGreen)
        case .imp: return ("imp", CGRect(x: 250, y: 137, width: 770, height: 870), CGSize(width: 48, height: 54), .systemRed)
        case .moth: return ("moth", CGRect(x: 203, y: 113, width: 1131, height: 699), CGSize(width: 66, height: 41), .systemPurple)
        }
    }

    private func paintFoes(_ game: PartyBattle?) {
        let foes: [PartyBattle.Foe]
        let preview: Bool
        if let game {
            foes = game.foes
            preview = game.state == .between
        } else if run.phase == .day, let first = run.tonight.first {
            foes = first.enumerated().map { PartyBattle.Foe(id: -$0.offset - 1, kind: $0.element, hp: $0.element.hp, cooldown: 1) }
            preview = true
        } else {
            return
        }
        for (index, foe) in foes.enumerated() {
            let (name, crop, art, tint) = foeArt(foe.kind)
            var position = CGPoint(x: foeX(index), y: Self.ground + (foe.kind.flying ? 24 : 0))
            if foe.lunge > 0 { position.x -= CGFloat(min(foe.lunge, 0.35) * 40) }
            if let game, foe.kind.flying { position.y += CGFloat(sin(game.elapsed * 6 + Double(foe.id)) * 5) }
            let node: SKSpriteNode
            if let texture = InnArt.texture(name, crop: crop) {
                node = SKSpriteNode(texture: texture, size: art)
            } else {
                node = SKSpriteNode(color: tint, size: art)
            }
            node.anchorPoint = CGPoint(x: 0.5, y: 0)
            node.position = position
            node.color = .red
            node.colorBlendFactor = foe.hurt > 0 ? 0.5 : 0
            node.alpha = preview ? 0.35 : (foe.visible ? 1 : 0.15)
            pieces.addChild(node)
            if preview { continue }
            let top = position.y + art.height + 14
            pieces.addChild(bar(Double(foe.hp) / Double(foe.kind.hp), at: CGPoint(x: position.x, y: top), width: 56,
                                color: .systemRed))
            pieces.addChild(label(foe.kind.targetsBack ? "뒤" : "앞", at: CGPoint(x: position.x + 38, y: top), size: 12,
                                  color: foe.kind.targetsBack ? .systemPurple : UIColor(white: 0.4, alpha: 1)))
            if foe.chill > 0 {
                pieces.addChild(label("❄︎", at: CGPoint(x: position.x - 36, y: top), size: 14, color: .systemTeal))
            }
            if foe.kind.hidden && !foe.visible {
                pieces.addChild(label("?", at: CGPoint(x: position.x, y: position.y + art.height / 2), size: 22,
                                      color: .systemPurple))
            }
        }
    }

    private func paintEffects(_ game: PartyBattle) {
        for effect in game.effects {
            let age = 1 - effect.remaining / 0.7
            let rise = CGFloat(age * 34)
            let fade = CGFloat(effect.remaining / 0.7)
            switch effect.kind {
            case .slash, .fire, .bolt:
                guard let foeID = effect.foe, let index = game.foes.firstIndex(where: { $0.id == foeID }) else {
                    continue
                }
                let x = foeX(index)
                let color: UIColor = effect.kind == .fire ? .systemOrange : effect.kind == .bolt ? .brown : .systemTeal
                let text = label("-\(effect.amount)", at: CGPoint(x: x, y: Self.ground + 80 + rise), size: 20, color: color)
                text.alpha = fade
                overlay.addChild(text)
                if age < 0.35, let guest = effect.guest, let from = game.lineup.firstIndex(of: guest) {
                    let path = CGMutablePath()
                    let start = CGPoint(x: partyX(from) + 20, y: Self.ground + 50)
                    let end = CGPoint(x: x, y: Self.ground + 30)
                    path.move(to: start)
                    path.addLine(to: CGPoint(x: start.x + (end.x - start.x) * CGFloat(age / 0.35),
                                             y: start.y + (end.y - start.y) * CGFloat(age / 0.35)))
                    let streak = SKShapeNode(path: path)
                    streak.strokeColor = color.withAlphaComponent(0.7)
                    streak.lineWidth = effect.kind == .fire ? 8 : 3
                    overlay.addChild(streak)
                }
            case .bite:
                guard let guest = effect.guest, let index = game.lineup.firstIndex(of: guest) else { continue }
                let text = label("-\(effect.amount)", at: CGPoint(x: partyX(index), y: Self.ground + 90 + rise),
                                 size: 18, color: .systemRed)
                text.alpha = fade
                overlay.addChild(text)
            case .heal, .soup:
                guard let guest = effect.guest, let index = game.lineup.firstIndex(of: guest) else { continue }
                let text = label("+\(effect.amount)", at: CGPoint(x: partyX(index), y: Self.ground + 100 + rise),
                                 size: 18, color: .systemGreen)
                text.alpha = fade
                overlay.addChild(text)
            }
        }
    }
}
