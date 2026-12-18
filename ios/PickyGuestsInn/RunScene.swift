import Combine
import SpriteKit
import UIKit

/// Board for the roguelite run: day placement, night battle, morning results.
final class RunScene: SKScene, ObservableObject {
    struct Live: Equatable {
        var killed = 0
        var leaked = 0
        var total = 0
        var health = 0
    }

    @Published private(set) var run: RunState
    @Published private(set) var selected: Guest?
    @Published private(set) var pendingRoom: InnSlot?
    @Published private(set) var battlePaused = false
    @Published private(set) var live = Live()

    private let guides = SKNode()
    private let pieces = SKNode()
    private let motion = SKNode()
    private var battle: NightBattle?
    private var lastTime: TimeInterval?
    private var accumulator = 0.0
    private var built = false

    init(seed: UInt64 = UInt64.random(in: 1...UInt64.max)) {
        run = RunState(seed: seed)
        super.init(size: CGSize(width: InnBoard.width, height: InnBoard.height))
        scaleMode = .aspectFit
        backgroundColor = UIColor(red: 0.11, green: 0.09, blue: 0.15, alpha: 1)
        selected = run.unplaced.first
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("Use RunScene()") }

    override func didMove(to view: SKView) {
        guard !built else { return }
        built = true
        if let floor = InnArt.texture("floor") {
            let node = SKSpriteNode(texture: floor, size: size)
            node.position = CGPoint(x: size.width / 2, y: size.height / 2)
            node.zPosition = -20
            addChild(node)
        }
        addDecor("table", at: .init(x: 313, y: 480), size: CGSize(width: 122, height: 101),
                 crop: CGRect(x: 445, y: 241, width: 628, height: 548))
        addDecor("luggage", at: .init(x: 579, y: 341), size: CGSize(width: 92, height: 78),
                 crop: CGRect(x: 377, y: 197, width: 761, height: 666))
        addDecor("lantern", at: InnBoard.destination, size: CGSize(width: 41, height: 84),
                 crop: CGRect(x: 372, y: 244, width: 280, height: 572))
        guides.zPosition = -9
        pieces.zPosition = 5
        motion.zPosition = 20
        [guides, pieces, motion].forEach(addChild)
        repaint()
    }

    // MARK: - Commands from the panel

    func newRun() {
        battle = nil
        run = RunState(seed: UInt64.random(in: 1...UInt64.max))
        selected = run.unplaced.first
        pendingRoom = nil
        battlePaused = false
        live = Live()
        motion.removeAllChildren()
        repaint()
    }

    func select(_ guest: Guest) {
        guard run.phase == .day, run.guests.contains(guest) else { return }
        selected = guest
        pendingRoom = nil
        repaint()
    }

    func unplaceSelected() {
        guard let guest = selected else { return }
        run.unplace(guest)
        repaint()
    }

    func openPendingRoom() {
        guard let slot = pendingRoom, run.openRoom(slot) else { return }
        pendingRoom = nil
        if let guest = selected, run.placement[guest] == nil { run.place(guest, in: slot) }
        selected = run.unplaced.first ?? selected
        repaint()
    }

    func cancelRoom() {
        pendingRoom = nil
        repaint()
    }

    func welcome(_ guest: Guest) {
        run.welcome(guest)
        selected = guest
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
        pendingRoom = nil
        battlePaused = false
        lastTime = nil
        accumulator = 0
        live = Live(killed: 0, leaked: 0, total: next.wave.count, health: next.health)
        repaint()
    }

    func togglePause() {
        guard battle != nil else { return }
        battlePaused.toggle()
        lastTime = nil
    }

    func farewell(_ guest: Guest) {
        run.farewell(guest)
        repaint()
    }

    func nextDay() {
        run.nextDay()
        selected = run.unplaced.first
        motion.removeAllChildren()
        repaint()
    }

    // MARK: - Input and loop

    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard run.phase == .day, let touch = touches.first else { return }
        let p = touch.location(in: self)
        let point = InnPoint(x: p.x, y: InnBoard.height - p.y)
        guard let slot = InnBoard.slots.min(by: { $0.point.distance(to: point) < $1.point.distance(to: point) }),
              slot.point.distance(to: point) <= 43 else { return }
        tap(slot)
    }

    func tap(_ slot: InnSlot) {
        guard run.phase == .day else { return }
        guard run.rooms.contains(slot) else {
            pendingRoom = slot
            repaint()
            return
        }
        pendingRoom = nil
        let occupant = run.placement.first(where: { $0.value == slot })?.key
        if let occupant, occupant != selected, selected == nil || run.placement[selected!] != nil {
            selected = occupant
        } else if let guest = selected {
            run.place(guest, in: slot)
            selected = run.unplaced.first ?? guest
        }
        repaint()
    }

    override func update(_ currentTime: TimeInterval) {
        guard run.phase == .night, !battlePaused, var game = battle else { return }
        defer { lastTime = currentTime }
        guard let lastTime else { return }
        accumulator += min(0.10, currentTime - lastTime)
        let step = 1.0 / 60
        while accumulator >= step && game.state == .fighting {
            game.step(step)
            accumulator -= step
        }
        let next = Live(killed: game.killed, leaked: game.leaked, total: game.wave.count, health: max(0, game.health))
        if next != live { live = next }
        if game.state == .fighting {
            battle = game
            paintGuests(game)
            paintMotion(game)
        } else {
            battle = nil
            run.finish(game)
            selected = nil
            motion.removeAllChildren()
            repaint()
        }
    }

    // MARK: - Drawing

    private func repaint() {
        paintGuides()
        paintGuests(battle)
    }

    private func screen(_ point: InnPoint) -> CGPoint {
        CGPoint(x: point.x, y: InnBoard.height - point.y)
    }

    private func addDecor(_ name: String, at point: InnPoint, size: CGSize, crop: CGRect) {
        guard let tex = InnArt.texture(name, crop: crop) else { return }
        let node = SKSpriteNode(texture: tex, size: size)
        node.anchorPoint = CGPoint(x: 0.5, y: 0)
        node.position = screen(point)
        node.zPosition = -4
        addChild(node)
    }

    private func circle(_ radius: CGFloat, at point: InnPoint, fill: UIColor, stroke: UIColor) -> SKShapeNode {
        let node = SKShapeNode(circleOfRadius: radius)
        node.fillColor = fill
        node.strokeColor = stroke
        node.lineWidth = 2
        node.position = screen(point)
        return node
    }

    private func label(_ text: String, at point: InnPoint, size: CGFloat, color: UIColor) -> SKLabelNode {
        let node = SKLabelNode(fontNamed: "AvenirNext-DemiBold")
        node.text = text
        node.fontSize = size
        node.fontColor = color
        node.verticalAlignmentMode = .center
        node.position = screen(point)
        return node
    }

    private func rangeColor(_ guest: Guest) -> UIColor {
        switch guest.spec.ability {
        case .frost: return .systemTeal
        case .lantern: return .systemYellow
        case .bolt: return .systemGreen
        default: return .systemOrange
        }
    }

    private func paintGuides() {
        guides.removeAllChildren()
        let day = run.phase == .day
        let road = CGMutablePath()
        road.addLines(between: InnBoard.path.map(screen))
        let trail = SKShapeNode(path: road)
        trail.strokeColor = UIColor(red: 0.92, green: 0.82, blue: 0.63, alpha: day ? 0.32 : 0.13)
        trail.lineWidth = 3
        guides.addChild(trail)

        let rug = InnArt.texture("rug", crop: CGRect(x: 206, y: 170, width: 1109, height: 665))
        for slot in InnBoard.slots {
            let open = run.rooms.contains(slot)
            if let rug {
                let node = SKSpriteNode(texture: rug, size: CGSize(width: 75, height: 40))
                node.position = screen(slot.point)
                node.alpha = open ? 0.8 : 0.16
                guides.addChild(node)
            }
            if !open && day {
                let picked = pendingRoom == slot
                guides.addChild(label(picked ? "\(run.roomCost)은화" : "잠김", at: slot.point,
                                      size: picked ? 15 : 12,
                                      color: picked ? .systemYellow : UIColor.white.withAlphaComponent(0.4)))
                if picked {
                    guides.addChild(circle(30, at: slot.point, fill: .clear, stroke: .systemYellow))
                }
            }
        }
        // A guest still needs a room: make the empty open rooms glow.
        if day, run.offer.isEmpty, let guest = selected, run.placement[guest] == nil {
            let taken = Set(run.placement.values)
            for slot in InnBoard.slots where run.rooms.contains(slot) && !taken.contains(slot) {
                let glow = circle(27, at: slot.point, fill: UIColor.systemYellow.withAlphaComponent(0.12),
                                  stroke: UIColor.systemYellow.withAlphaComponent(0.85))
                glow.run(.repeatForever(.sequence([.fadeAlpha(to: 0.35, duration: 0.6),
                                                   .fadeAlpha(to: 1, duration: 0.6)])))
                guides.addChild(glow)
            }
        }
        guard day, let guest = selected, let slot = run.placement[guest],
              let range = NightBattle.range(of: guest, relics: run.relicSet) else { return }
        let color = rangeColor(guest)
        guides.addChild(circle(range, at: slot.point, fill: color.withAlphaComponent(0.10),
                               stroke: color.withAlphaComponent(0.55)))
    }

    private func frame(for guest: Guest, in game: NightBattle?) -> (Int, Double) {
        guard let game, !game.disturbed.contains(guest), let slot = game.placement[guest] else { return (0, 1) }
        let beat = Int(game.elapsed * 5) % 4
        switch guest.spec.ability {
        case .breath:
            guard let c = game.casters[guest] else { return (0, 1) }
            return (c.cast > 0 ? 1 : c.recoil > 0.11 ? 2 : c.recoil > 0 ? 3 : 0, c.facing)
        case .bolt:
            guard let c = game.casters[guest] else { return (0, 1) }
            return (c.cast > 0 ? 2 : c.recoil > 0.25 ? 3 : c.recoil > 0 ? 1 : 0, c.facing)
        case let .frost(range, _):
            let busy = game.foes.contains { $0.slowed && $0.point.distance(to: slot.point) <= range }
            return (busy ? beat : 0, 1)
        case let .lantern(range):
            let busy = game.foes.contains { $0.kind.hidden && $0.point.distance(to: slot.point) <= range }
            return (busy ? 2 : 0, 1)
        case .tempo:
            return (beat, 1)
        case .herbs:
            return (0, 1)
        }
    }

    private func paintGuests(_ game: NightBattle? = nil) {
        pieces.removeAllChildren()
        let disturbed = game?.disturbed ?? NightBattle.disturbedGuests(in: run.placement)
        for (guest, slot) in run.placement.sorted(by: { $0.value.point.y < $1.value.point.y }) {
            let (index, facing) = frame(for: guest, in: game)
            guard let image = InnArt.cel(guest, index) ?? InnArt.cel(guest, 0) else { continue }
            let node = SKSpriteNode(texture: image.texture, size: image.size)
            node.anchorPoint = CGPoint(x: image.anchor / image.size.width, y: 0)
            node.position = screen(slot.point)
            node.xScale = facing
            if run.phase == .day, selected == guest {
                node.color = .white
                node.colorBlendFactor = 0.18
            }
            pieces.addChild(node)
            let top = InnPoint(x: slot.point.x, y: slot.point.y - guest.logicalHeight * 2 - 12)
            if disturbed.contains(guest) {
                pieces.addChild(label("방해", at: top, size: 13, color: .systemOrange))
            } else if run.wishesMet.contains(guest) && run.phase != .night {
                pieces.addChild(label("소원", at: top, size: 13, color: .systemYellow))
            }
        }
    }

    private func foeArt(_ kind: EnemyKind) -> (String, CGRect, CGSize) {
        switch kind {
        case .slime: return ("slime", CGRect(x: 397, y: 131, width: 936, height: 657), CGSize(width: 48, height: 34))
        case .imp: return ("imp", CGRect(x: 250, y: 137, width: 770, height: 870), CGSize(width: 36, height: 41))
        case .moth: return ("moth", CGRect(x: 203, y: 113, width: 1131, height: 699), CGSize(width: 50, height: 31))
        }
    }

    private func paintMotion(_ game: NightBattle) {
        motion.removeAllChildren()
        for foe in game.foes {
            var position = foe.point
            if foe.warning == nil {
                switch foe.kind {
                case .slime: position.y -= max(0, sin(game.elapsed * 11 + Double(foe.id))) * 10
                case .imp: position.y -= max(0, sin(game.elapsed * 17 + Double(foe.id))) * 6
                case .moth: position.y -= 22 + sin(game.elapsed * 6 + Double(foe.id)) * 5
                }
            }
            let (name, crop, size) = foeArt(foe.kind)
            if let skin = InnArt.texture(name, crop: crop) {
                let node = SKSpriteNode(texture: skin, size: size)
                node.anchorPoint = CGPoint(x: 0.5, y: 0)
                node.position = screen(position)
                node.color = .white
                node.colorBlendFactor = foe.flash > 0 ? 0.45 : 0
                node.alpha = foe.kind.hidden && !foe.revealed ? 0.2 : 1
                motion.addChild(node)
            }
            if foe.slowed {
                motion.addChild(circle(15, at: foe.point, fill: .clear, stroke: UIColor.systemTeal.withAlphaComponent(0.8)))
            }
            if foe.warning != nil {
                motion.addChild(label("!", at: .init(x: foe.point.x, y: foe.point.y - 48), size: 24, color: .systemYellow))
            }
        }
        for shot in game.shots {
            let tip = max(0, min(1, shot.progress))
            if case .breath = shot.guest.spec.ability {
                let facing = game.casters[shot.guest]?.facing ?? 1
                let mouth = InnArt.cel(shot.guest, 2)?.effect ?? CGPoint(x: 54, y: 43)
                let start = InnPoint(x: shot.origin.x + mouth.x * facing, y: shot.origin.y - mouth.y)
                let end = InnPoint(x: shot.destination.x, y: shot.destination.y - 15)
                for i in 0..<15 {
                    var point = start.toward(end, max(0, tip - Double(i) / 30))
                    point.y += sin(Double(i) * 2.5 + game.elapsed * 18) * (4 + Double(i % 4))
                    let side = CGFloat(i < 5 ? 6 : 4)
                    let ember = SKSpriteNode(color: i < 5 ? .systemYellow : .systemOrange, size: CGSize(width: side, height: side))
                    ember.position = screen(point)
                    ember.alpha = 0.9 - CGFloat(i) * 0.035
                    motion.addChild(ember)
                }
            } else {
                let start = InnPoint(x: shot.origin.x, y: shot.origin.y - 48)
                let end = InnPoint(x: shot.destination.x, y: shot.destination.y - 15)
                let bolt = SKSpriteNode(color: UIColor(red: 0.86, green: 0.74, blue: 0.52, alpha: 1),
                                        size: CGSize(width: 16, height: 3))
                bolt.position = screen(start.toward(end, tip))
                bolt.zRotation = CGFloat(atan2(start.y - end.y, end.x - start.x))
                motion.addChild(bolt)
            }
        }
        for spark in game.sparks {
            let age = 1 - spark.remaining / 0.34
            let color: UIColor
            switch spark.kind {
            case .frost: color = .systemTeal
            case .reveal: color = .systemYellow
            case .hit, .lantern: color = .systemOrange
            }
            for i in 0..<8 {
                let angle = Double(i) * .pi / 4
                let p = InnPoint(x: spark.point.x + cos(angle) * age * 34,
                                 y: spark.point.y - 15 + sin(angle) * age * 28)
                let fragment = SKSpriteNode(color: color, size: CGSize(width: 4, height: 4))
                fragment.position = screen(p)
                fragment.alpha = spark.remaining / 0.34
                motion.addChild(fragment)
            }
        }
    }
}
