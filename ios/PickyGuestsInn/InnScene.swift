import Combine
import SpriteKit
import UIKit

final class InnScene: SKScene, ObservableObject {
    enum Phase: Equatable { case prepare, battle, won, lost }

    struct Report: Equatable {
        var spawned = 0
        var killed = 0
        var leaked = 0
        var slowed = 0
        var health = NightRules.fullHealth

        init() {}
        init(_ round: NightRules) {
            spawned = round.spawned
            killed = round.killed
            leaked = round.leaked
            slowed = round.slowed
            health = round.health
        }
    }

    @Published private(set) var phase = Phase.prepare
    @Published private(set) var report = Report()
    @Published private(set) var placement: [Guest: InnSlot] = [:]
    @Published private(set) var selected = Guest.dragon
    @Published private(set) var battlePaused = false

    private let guides = SKNode()
    private let pieces = SKNode()
    private let motion = SKNode()
    private var round: NightRules?
    private var lastTime: TimeInterval?
    private var accumulator = 0.0
    private var built = false

    override init() {
        super.init(size: CGSize(width: InnBoard.width, height: InnBoard.height))
        scaleMode = .aspectFit
        backgroundColor = UIColor(red: 0.11, green: 0.09, blue: 0.15, alpha: 1)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("Use InnScene()") }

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
        paintGuides()
        paintGuests()
    }

    var ready: Bool { placement[.dragon] != nil && placement[.giant] != nil }

    func select(_ guest: Guest) {
        guard phase == .prepare, guest == .dragon || guest == .giant else { return }
        selected = guest
        paintGuides()
    }

    func place(in slot: InnSlot) {
        guard phase == .prepare, InnBoard.slots.contains(slot) else { return }
        if let occupant = placement.first(where: { $0.value == slot })?.key, occupant != selected {
            select(occupant)
            return
        }
        placement[selected] = slot
        if placement[.dragon] == nil { selected = .dragon }
        else if placement[.giant] == nil { selected = .giant }
        paintGuides()
        paintGuests()
    }

    func recommend() {
        guard phase == .prepare else { return }
        placement = [.dragon: InnSlot(row: 2, column: 2), .giant: InnSlot(row: 2, column: 3)]
        paintGuides()
        paintGuests()
    }

    func begin() {
        guard let dragon = placement[.dragon], let giant = placement[.giant],
              let game = NightRules(dragon: dragon, giant: giant), phase == .prepare else { return }
        round = game
        phase = .battle
        report = Report()
        battlePaused = false
        lastTime = nil
        accumulator = 0
        paintGuides()
        paintGuests()
    }

    func togglePause() {
        guard phase == .battle else { return }
        battlePaused.toggle()
        lastTime = nil
    }

    func reset() {
        round = nil
        phase = .prepare
        battlePaused = false
        report = Report()
        motion.removeAllChildren()
        paintGuides()
        paintGuests()
    }

    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard phase == .prepare, let touch = touches.first else { return }
        let p = touch.location(in: self)
        let point = InnPoint(x: p.x, y: InnBoard.height - p.y)
        guard let slot = InnBoard.slots.min(by: { $0.point.distance(to: point) < $1.point.distance(to: point) }),
              slot.point.distance(to: point) <= 43 else { return }
        place(in: slot)
    }

    override func update(_ currentTime: TimeInterval) {
        guard phase == .battle, !battlePaused, var game = round else { return }
        defer { lastTime = currentTime }
        guard let lastTime else { return }
        accumulator += min(0.10, currentTime - lastTime)
        let step = 1.0 / 60
        while accumulator >= step && game.state == .fighting {
            game.step(step)
            accumulator -= step
        }
        round = game
        let next = Report(game)
        if next != report { report = next }
        paintGuests(game)
        paintMotion(game)
        if game.state == .won { phase = .won }
        if game.state == .lost { phase = .lost }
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

    private func paintGuides() {
        guides.removeAllChildren()
        let road = CGMutablePath()
        road.addLines(between: InnBoard.path.map(screen))
        let trail = SKShapeNode(path: road)
        trail.strokeColor = UIColor(red: 0.92, green: 0.82, blue: 0.63, alpha: phase == .prepare ? 0.32 : 0.13)
        trail.lineWidth = 3
        guides.addChild(trail)

        for slot in InnBoard.slots {
            if let rug = InnArt.texture("rug", crop: CGRect(x: 206, y: 170, width: 1109, height: 665)) {
                let node = SKSpriteNode(texture: rug, size: CGSize(width: 75, height: 40))
                node.position = screen(slot.point)
                node.alpha = 0.8
                guides.addChild(node)
            }
        }
        guard phase == .prepare else { return }
        if let slot = placement[selected] {
            let frost = selected == .giant
            let color = frost ? UIColor.systemTeal : UIColor.systemOrange
            guides.addChild(circle(frost ? NightRules.giantRange : NightRules.dragonRange, at: slot.point,
                                   fill: color.withAlphaComponent(0.10), stroke: color.withAlphaComponent(0.55)))
        }
    }

    private func paintGuests(_ game: NightRules? = nil) {
        pieces.removeAllChildren()
        for (guest, slot) in placement.sorted(by: { $0.value.point.y < $1.value.point.y }) {
            var frame = 0
            var facing = 1.0
            if let game {
                if guest == .dragon {
                    frame = game.cast > 0 ? 1 : game.recoil > 0.11 ? 2 : game.recoil > 0 ? 3 : 0
                    facing = game.facing
                } else if game.slimes.contains(where: { $0.slowed }) {
                    frame = Int(game.elapsed * 5) % 4
                }
            }
            guard let image = InnArt.cel(guest, frame) else { continue }
            let node = SKSpriteNode(texture: image.texture, size: image.size)
            node.anchorPoint = CGPoint(x: image.anchor / image.size.width, y: 0)
            node.position = screen(slot.point)
            node.xScale = facing
            pieces.addChild(node)
        }
    }

    private func paintMotion(_ game: NightRules) {
        motion.removeAllChildren()
        for slime in game.slimes {
            let hop = slime.warning == nil ? max(0, sin(game.elapsed * 11 + Double(slime.id))) * 10 : 0
            var position = slime.point
            position.y -= hop
            if let skin = InnArt.texture("slime_idle_01", crop: CGRect(x: 141, y: 194, width: 232, height: 272)) {
                let node = SKSpriteNode(texture: skin, size: CGSize(width: 34, height: 40))
                node.anchorPoint = CGPoint(x: 0.5, y: 0)
                node.position = screen(position)
                node.color = .white
                node.colorBlendFactor = slime.flash > 0 ? 0.45 : 0
                motion.addChild(node)
            }
            if slime.slowed {
                motion.addChild(circle(15, at: slime.point, fill: .clear, stroke: UIColor.systemTeal.withAlphaComponent(0.8)))
            }
            if slime.warning != nil {
                let icon = SKLabelNode(fontNamed: "AvenirNext-DemiBold")
                icon.text = "!"
                icon.fontSize = 24
                icon.fontColor = .systemYellow
                icon.position = screen(.init(x: slime.point.x, y: slime.point.y - 48))
                motion.addChild(icon)
            }
        }
        for shot in game.shots {
            let mouth = InnArt.cel(.dragon, 2)?.effect ?? CGPoint(x: 54, y: 43)
            let start = InnPoint(x: game.dragon.point.x + mouth.x * shot.direction, y: game.dragon.point.y - mouth.y)
            let tip = 1 - shot.remaining / 0.29
            let end = InnPoint(x: shot.destination.x, y: shot.destination.y - 15)
            for i in 0..<15 {
                let offset = Double(i) / 30
                var point = start.toward(end, max(0, tip - offset))
                point.y += sin(Double(i) * 2.5 + game.elapsed * 18) * (4 + Double(i % 4))
                let size = CGFloat(i < 5 ? 6 : 4)
                let ember = SKSpriteNode(color: i < 5 ? .systemYellow : .systemOrange, size: CGSize(width: size, height: size))
                ember.position = screen(point)
                ember.alpha = 0.9 - CGFloat(i) * 0.035
                motion.addChild(ember)
            }
        }
        for spark in game.sparks {
            let age = 1 - spark.remaining / 0.34
            let color: UIColor = spark.kind == .frost ? .systemTeal : .systemOrange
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
