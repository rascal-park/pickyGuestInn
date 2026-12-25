import SpriteKit
import SwiftUI

/// Title picture (art-src/title-preview/v7.html): the painted inn with a living fire, candles, door and guests. 1344 x 618 dots, always filling the screen.
/// Two pictures exist: `six` is the title of the game, `hall` is the alternative that the test menu can switch on.
struct TitlePicture {
    static let width: CGFloat = 1344, height: CGFloat = 618
    static let testKey = "inn.title.concert"

    let name: String                     // assets/title/stage/title_<name>.jpg, _still.jpg
    let song: String                     // assets/audio/<song>.m4a
    let top: CGFloat                     // first row of the 1344 x 756 painting that is shown; every number below is counted in the painting
    let candles: [CGPoint], lamps: [(x: CGFloat, y: CGFloat, s: CGFloat)], stars: [CGPoint]
    let fire: CGPoint, fireBox: CGRect, fireWide: CGFloat, steam: CGPoint
    let lampLight: CGFloat, ray: CGFloat, mist: CGFloat
    let door: [CGPoint]
    var lantern: CGPoint? = nil          // painted lantern of Lumière
    var eyes: [CGPoint] = []             // painted skeleton behind the door
    var breathing: [[CGFloat]] = []      // painted guests: left, right, top, chest, feet, amount
    var cast: [(id: String, x: CGFloat, y: CGFloat, flipped: Bool, anchors: [CGPoint])] = []     // drawn guests, two cuts each
    var notes: CGPoint? = nil
    /// In-game dot guests (b_<id>_idle_0...3, the 18-cut sheets) standing in the painting: feet at (x, y), `flipped` = facing left.
    var dots: [(id: String, x: CGFloat, y: CGFloat, flipped: Bool)] = []
    /// Painting pixels per guest dot.
    var dotScale: CGFloat = 1.5
    /// Monster shadows (walk cuts in black, two eyes lit) that go past outside the open door now and then.
    var prowl = false
    /// Picture shown under the scene and with Reduce Motion (nil = title_<name>_still).
    var stillName: String? = nil

    /// Where the camera dives in, as a part of the shown picture.
    var hole: CGPoint { CGPoint(x: 385 / Self.width, y: (345 - top) / Self.height) }
    var still: String { stillName ?? "title_\(name)_still" }

    /// Points of the screen per dot: the picture covers the whole screen.
    static func unit(_ screen: CGSize) -> CGFloat { max(screen.width / width, screen.height / height) }
    /// 2026-12-26 대표 지시: the title is the inn with the in-game guests (`inn`). The test menu switch brings back 6번 네 사람의 밤.
    static var current: TitlePicture { TestMode.available && UserDefaults.standard.bool(forKey: testKey) ? six : inn }

    private static func points(_ list: [[CGFloat]]) -> [CGPoint] { list.map { CGPoint(x: $0[0], y: $0[1]) } }

    static let six = TitlePicture(
        name: "six", song: "bgm_title_night", top: 98,
        candles: points([[894, 232], [913, 232], [934, 240], [1057, 216], [118, 524], [1207, 558]]),
        lamps: [(224, 152, 1), (602, 187, 1), (161, 287, 0.8), (519, 290, 0.8), (1211, 103, 0.9), (1311, 296, 0.8)], stars: [],
        fire: CGPoint(x: 1034, y: 498), fireBox: CGRect(x: 1006, y: 444, width: 62, height: 46), fireWide: 0.62, steam: CGPoint(x: 1030, y: 402),
        lampLight: 0.25, ray: 0.5, mist: 0.28,
        door: points([[300, 208], [325, 204], [350, 205], [372, 216], [396, 234], [411, 260], [419, 285], [420, 475], [419, 507], [349, 501], [349, 300], [344, 267], [335, 245], [325, 229]]),
        lantern: CGPoint(x: 510, y: 471), eyes: points([[382.5, 325.5], [391, 326.5]]),
        breathing: [[545, 700, 360, 470, 606, 1.8], [690, 806, 360, 460, 590, 1.2], [806, 922, 355, 460, 598, 1.1], [925, 1006, 380, 480, 606, 1.2]])

    static let hall = TitlePicture(
        name: "hall", song: "bgm_title", top: 72,
        candles: points([[710, 268], [728, 270], [744, 277], [853, 262], [932, 414], [118, 527], [1207, 558]]),
        lamps: [(224, 152, 1), (601, 187, 1), (161, 287, 0.8), (520, 290, 0.8), (1211, 102, 0.9), (1095, 137, 0.5), (1311, 296, 0.8)],
        stars: points([[346, 219], [329, 215], [372, 254], [359, 237], [393, 269], [363, 285], [402, 289], [360, 307], [371, 273], [383, 279], [367, 225], [382, 243], [354, 246], [369, 330]]),
        fire: CGPoint(x: 811, y: 470), fireBox: CGRect(x: 772, y: 441, width: 80, height: 40), fireWide: 1, steam: CGPoint(x: 809, y: 400),
        lampLight: 1, ray: 0.3, mist: 0.16,
        door: points([[300, 207], [330, 203], [344, 206], [374, 216], [395, 233], [411, 259], [418, 287], [419, 320], [419, 506], [349, 502], [349, 285], [342, 257], [330, 235], [315, 217]]),
        cast: [("tailor", 500, 508, false, points([[56, 191], [54, 190]])), ("bard", 672, 512, false, points([[88, 225], [88, 228]])),
               ("innkeeper", 912, 492, true, points([[69, 214], [68, 210]])), ("bathkeeper", 972, 576, true, points([[46, 203], [46, 203]]))],
        notes: CGPoint(x: 715, y: 320))

    /// 타이틀 구성안 (디자이너 2026-12-25): 여관 홀 + 대기 손님 4명 (여관주인 화롯가 쪽 가운데, 바드 문 옆, 용 바 의자, 요리사 왼쪽 탁자)
    /// + 열린 문 틈으로 몬스터 그림자가 지나감. Effects are the hall's (fire, candles, lamps, stars, mist).
    static let inn = TitlePicture(
        name: "hall", song: "bgm_title_night", top: 72,
        candles: hall.candles, lamps: hall.lamps, stars: hall.stars,
        fire: hall.fire, fireBox: hall.fireBox, fireWide: hall.fireWide, steam: hall.steam,
        lampLight: hall.lampLight, ray: hall.ray, mist: hall.mist * 0.8,
        door: hall.door,
        notes: CGPoint(x: 590, y: 380),
        dots: [("cook", 190, 606, false), ("bard", 545, 590, false), ("innkeeper", 705, 600, true), ("dragon", 975, 568, true)],
        prowl: true, stillName: "title_hall")
}

/// Sprites that are placed anew on every frame.
private final class TitleBrush {
    let node = SKNode()
    private var pool: [SKSpriteNode] = []
    private var used = 0
    static let soft: SKTexture = {
        let side = 128, space = CGColorSpaceCreateDeviceRGB()
        let picture = UIGraphicsImageRenderer(size: CGSize(width: side, height: side)).image { c in
            let colors = [1, 0.565, 0.157, 0].map { UIColor(white: 1, alpha: $0).cgColor } as CFArray
            guard let g = CGGradient(colorsSpace: space, colors: colors, locations: [0, 0.25, 0.6, 1]) else { return }
            let mid = CGPoint(x: side / 2, y: side / 2)
            c.cgContext.drawRadialGradient(g, startCenter: mid, startRadius: 0, endCenter: mid, endRadius: CGFloat(side) / 2, options: [])
        }
        return SKTexture(image: picture)
    }()

    func begin() { used = 0 }
    func end() { for i in used..<max(used, pool.count) { pool[i].isHidden = true } }
    func put(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat, _ color: UIColor, _ alpha: CGFloat, soft: Bool, add: Bool = true, turn: CGFloat = 0) {
        guard alpha > 0.004 else { return }
        if used == pool.count { let s = SKSpriteNode(); s.colorBlendFactor = 1; pool.append(s); node.addChild(s) }
        let s = pool[used]
        used += 1
        s.isHidden = false
        s.texture = soft ? Self.soft : nil
        s.size = CGSize(width: w, height: h)
        s.position = CGPoint(x: x, y: TitlePicture.height - y)
        s.zRotation = turn
        s.color = color
        s.alpha = min(1, alpha)
        s.blendMode = add ? .add : .alpha
    }
    func glow(_ x: CGFloat, _ y: CGFloat, _ r: CGFloat, _ color: UIColor, _ alpha: CGFloat) { put(x, y, r * 2, r * 2, color, alpha, soft: true) }
}

final class TitleScene: SKScene {
    private let pic: TitlePicture
    private let time = SKUniform(name: "u_t", float: 0), light = SKUniform(name: "u_k", float: 0)
    private let inDoor = TitleBrush(), back = TitleBrush(), front = TitleBrush()
    private var ray: SKSpriteNode?
    private var guests: [(cuts: [(low: SKSpriteNode, high: SKSpriteNode, chest: CGFloat)], base: CGFloat)] = []
    private var notes: [(ink: SKLabelNode, gold: SKLabelNode)] = []
    private var dotGuests: [(node: SKSpriteNode, cuts: [SKTexture])] = []
    private var prowler: SKSpriteNode?
    private var prowlEyes: [SKSpriteNode] = []
    private var prowlCuts: [[SKTexture]] = []
    /// Screen captures: start the clock where a monster stands in the doorway (`-shot title+prowl`).
    private let clockStart: CGFloat = TestMode.shotPanel == "prowl" ? 20 + 7.8 : 20      // capture.sh waits about 4.5 s: the walk is half done then
    private var start: TimeInterval?

    private static let moon = UIColor(Color(hex: 0x4A78E0)), haze = UIColor(Color(hex: 0x7A94C8)), star = UIColor(Color(hex: 0xCFE4FF)), eye = UIColor(Color(hex: 0x8FF0FF))
    private static let fly = UIColor(Color(hex: 0xA8D8FF)), ember = UIColor(Color(hex: 0xFFB050)), flame = UIColor(Color(hex: 0xFFC040)), flameEnd = UIColor(Color(hex: 0xFF6A20))
    private static let hearth = UIColor(Color(hex: 0xFF8A30)), steam = UIColor(Color(hex: 0xD8C8B8)), wick = UIColor(Color(hex: 0xFFE08A)), amber = UIColor(Color(hex: 0xFF9A38))
    private static let lampCore = UIColor(Color(hex: 0xFFC868)), dust = UIColor(Color(hex: 0xFFD898)), dark = UIColor(Color(hex: 0x07080C))

    init(_ picture: TitlePicture) {
        pic = picture
        super.init(size: CGSize(width: TitlePicture.width, height: TitlePicture.height))
        scaleMode = .aspectFill
        backgroundColor = .black
        build()
    }
    required init?(coder: NSCoder) { fatalError("not used") }

    private func texture(_ name: String) -> SKTexture? {
        guard let art = PixelArt.cgImage(name) else { return nil }
        let t = SKTexture(cgImage: art)
        t.filteringMode = .linear
        return t
    }

    private func build() {
        if let room = texture("title_" + pic.name) {
            let node = SKSpriteNode(texture: room, size: size)
            node.anchorPoint = .zero
            let lit = texture("title_\(pic.name)_lit") ?? room
            node.shader = SKShader(source: Self.shader(pic), uniforms: [time, light, SKUniform(name: "u_lit", texture: lit)])
            addChild(node)
        }
        let path = CGMutablePath()
        path.addLines(between: pic.door.map { CGPoint(x: $0.x, y: TitlePicture.height - ($0.y - pic.top)) })
        path.closeSubpath()
        let mask = SKShapeNode(path: path)
        mask.fillColor = .white
        mask.strokeColor = .clear
        let crop = SKCropNode()
        crop.maskNode = mask
        crop.zPosition = 1
        crop.addChild(inDoor.node)
        addChild(crop)
        if let t = texture("title_ray") {
            let r = SKSpriteNode(texture: t)
            r.anchorPoint = CGPoint(x: 0, y: 1)
            r.position = CGPoint(x: 320, y: TitlePicture.height - (460 - pic.top))
            r.blendMode = .add
            r.zPosition = 2
            addChild(r)
            ray = r
        }
        back.node.zPosition = 3
        front.node.zPosition = 30
        addChild(back.node)
        addChild(front.node)
        for (i, g) in pic.cast.enumerated() {
            var cuts: [(low: SKSpriteNode, high: SKSpriteNode, chest: CGFloat)] = []
            for (n, a) in g.anchors.enumerated() {
                guard let t = texture("title_cast_\(g.id)_\(n)") else { continue }
                let w = t.size().width, h = t.size().height, chest = (h * 0.54).rounded(), part = (h - chest) / h
                let low = SKSpriteNode(texture: SKTexture(rect: CGRect(x: 0, y: 0, width: 1, height: part), in: t), size: CGSize(width: w, height: h - chest))
                let high = SKSpriteNode(texture: SKTexture(rect: CGRect(x: 0, y: part, width: 1, height: 1 - part), in: t), size: CGSize(width: w, height: chest))
                let left = (g.x - a.x).rounded(), foot = TitlePicture.height - ((g.y - a.y).rounded() + h)
                for s in [high, low] { s.anchorPoint = .zero; s.zPosition = 5 + CGFloat(i) * 2; addChild(s) }
                low.position = CGPoint(x: left, y: foot)
                high.position = CGPoint(x: left, y: foot + h - chest - 0.6)
                cuts.append((low, high, chest))
            }
            guests.append((cuts, CGFloat(i)))
        }
        for (i, g) in pic.dots.enumerated() {
            let cuts = (0..<4).compactMap { InnArt.texture("b_\(g.id)_idle_\($0)") }
            guard let first = cuts.first, let e = GuestArt.table[g.id] else { continue }
            let w = first.size().width * pic.dotScale, h = first.size().height * pic.dotScale
            let shadow = SKShapeNode(ellipseOf: CGSize(width: e.box.width * pic.dotScale * 0.9, height: 14))
            shadow.fillColor = UIColor(white: 0, alpha: 0.38); shadow.strokeColor = .clear
            shadow.position = CGPoint(x: g.x, y: TitlePicture.height - (g.y - pic.top)); shadow.zPosition = 4 + CGFloat(i) * 2
            addChild(shadow)
            let node = SKSpriteNode(texture: first, size: CGSize(width: w, height: h))
            node.anchorPoint = CGPoint(x: (e.box.midX) / first.size().width, y: 1 - e.feet)       // feet on (x, y), body centred
            node.position = shadow.position
            node.xScale = g.flipped ? -1 : 1
            node.color = UIColor(Color(hex: 0xFFB060)); node.colorBlendFactor = 0.1     // the room's warm light on them
            node.zPosition = 5 + CGFloat(i) * 2
            addChild(node)
            dotGuests.append((node, cuts))
        }
        if pic.prowl {
            prowlCuts = ["wolf", "skeleton"].map { id in (0..<8).compactMap { InnArt.texture("b_\(id)_walk_\($0)") } }
            let m = SKSpriteNode(); m.color = Self.dark; m.colorBlendFactor = 1; m.isHidden = true
            inDoor.node.parent?.addChild(m)
            prowler = m
            for _ in 0..<2 {
                let e = SKSpriteNode(texture: TitleBrush.soft, size: CGSize(width: 9, height: 9)); e.color = Self.eye; e.colorBlendFactor = 1; e.blendMode = .add; e.isHidden = true
                m.parent?.addChild(e); prowlEyes.append(e)
            }
        }
        if pic.notes != nil {
            for i in 0..<5 {
                let pair = [UIColor(Color(hex: 0x2A120E)), UIColor(Color(hex: 0xFFE08A))].map { color -> SKLabelNode in
                    let l = SKLabelNode(fontNamed: InnFont.labelName)
                    l.text = i % 2 == 1 ? "♪" : "♫"
                    l.fontSize = 26
                    l.fontColor = color
                    l.horizontalAlignmentMode = .left
                    l.zPosition = 20
                    addChild(l)
                    return l
                }
                notes.append((pair[0], pair[1]))
            }
        }
    }

    /// The painting itself moves: flames sway, candle tips lean, painted guests breathe. `u_lit` is the same room near its fires.
    private static func shader(_ p: TitlePicture) -> String {
        func f(_ v: CGFloat) -> String { String(format: "%.3f", Double(v)) }
        var s = "void main() {\n vec2 p = vec2(v_tex_coord.x * 1344.0, (1.0 - v_tex_coord.y) * 618.0 + \(f(p.top)));\n vec2 q = p;\n float t = u_t;\n"
        for (i, m) in p.breathing.enumerated() {
            s += " if (p.x > \(f(m[0])) && p.x < \(f(m[1])) && p.y > \(f(m[2])) && p.y < \(f(m[4]))) {\n"
            s += "  float e = clamp((p.x - \(f(m[0]))) / 16.0, 0.0, 1.0) * clamp((\(f(m[1])) - p.x) / 16.0, 0.0, 1.0);\n"
            s += "  float d = \(f(m[5])) * e * sin(t * 1.9 + \(f(CGFloat(i) * 1.7)) - (p.x - \(f(m[0]))) * 0.012);\n"
            s += "  float c = \(f(m[3])) + d;\n"
            s += "  if (p.y < c) { q.y = \(f(m[2])) + (p.y - \(f(m[2]))) * \(f(m[3] - m[2])) / (\(f(m[3] - m[2])) + d); }\n"
            s += "  else { q.y = \(f(m[3])) + (p.y - c) * \(f(m[4] - m[3])) / (\(f(m[4] - m[3])) - d); }\n }\n"
        }
        let b = p.fireBox
        s += " if (p.x > \(f(b.minX)) && p.x < \(f(b.maxX)) && p.y > \(f(b.minY)) && p.y < \(f(b.maxY))) {\n  float y = p.y - \(f(b.minY));\n"
        s += "  float h = clamp(y / 6.0, 0.0, 1.0) * clamp((\(f(b.height)) - y) / 16.0, 0.0, 1.0) * clamp((p.x - \(f(b.minX))) / 6.0, 0.0, 1.0) * clamp((\(f(b.maxX)) - p.x) / 6.0, 0.0, 1.0);\n"
        s += "  q = vec2(p.x - (sin(y * 0.32 + t * 9.0) * 2.6 + sin(y * 0.17 + t * 5.3) * 2.0) * h, p.y + sin(y * 0.25 + t * 11.0) * 1.6 * h);\n }\n"
        for (i, c) in p.candles.enumerated() {
            s += " if (abs(p.x - \(f(c.x))) < 8.0 && p.y > \(f(c.y - 13)) && p.y < \(f(c.y + 10))) {\n  float r = p.y - \(f(c.y - 13));\n"
            s += "  q.x = p.x - sin(t * 6.0 + \(f(CGFloat(i) * 3)) + r * 0.2) * 1.7 * clamp((20.0 - r) / 14.0, 0.0, 1.0) * clamp(r / 3.0, 0.0, 1.0) * clamp((8.0 - abs(p.x - \(f(c.x)))) / 3.0, 0.0, 1.0);\n }\n"
        }
        s += " vec2 uv = vec2(q.x / 1344.0, 1.0 - (q.y - \(f(p.top))) / 618.0);\n"
        s += " gl_FragColor = vec4(mix(texture2D(u_texture, uv).rgb, texture2D(u_lit, uv).rgb, u_k), 1.0);\n}"
        return s
    }

    private func hash(_ a: CGFloat, _ b: CGFloat = 0) -> CGFloat { let s = sin(a * 127.1 + b * 311.7) * 43758.5453; return s - s.rounded(.down) }
    private func noise(_ x: CGFloat, _ s: CGFloat) -> CGFloat {
        let i = x.rounded(.down), f = x - i, u = f * f * (3 - 2 * f)
        return hash(i, s) * (1 - u) + hash(i + 1, s) * u
    }
    private func part(_ v: CGFloat) -> CGFloat { v - v.rounded(.down) }
    private func lamp(_ t: CGFloat, _ i: CGFloat) -> CGFloat { 0.82 + 0.18 * noise(t * 4 + i * 9, i) }

    override func update(_ now: TimeInterval) {
        if start == nil { start = now }
        let t = clockStart + CGFloat(now - (start ?? now))
        let flicker = 0.8 + 0.2 * noise(t * 7, 1) + 0.12 * sin(t * 13) * noise(t * 3, 2)
        time.floatValue = Float(t)
        light.floatValue = Float(0.55 + 0.35 * flicker)
        drawDoor(t)
        back.begin()
        drawNight(t)
        drawFire(t, flicker)
        drawLights(t)
        back.end()
        drawGuests(t)
        drawProwl(t)
        drawFront(t)
    }

    /// Every 9 s a wolf or a skeleton (in turn) walks past outside the door, right to left, black against the moonlit mist.
    private func drawProwl(_ t: CGFloat) {
        guard let m = prowler else { return }
        let round = Int(t / 9), k = (t.truncatingRemainder(dividingBy: 9) - 3) / 4.6       // 0...1 while it walks
        let cuts = prowlCuts.isEmpty ? [] : prowlCuts[round % prowlCuts.count]
        guard k > 0, k < 1, !cuts.isEmpty else { m.isHidden = true; prowlEyes.forEach { $0.isHidden = true }; return }
        let wolf = round % prowlCuts.count == 0, scale: CGFloat = wolf ? 0.62 : 0.78
        let tex = cuts[Int(t * 10) % cuts.count], w = tex.size().width * scale, h = tex.size().height * scale
        let x = 455 - k * 190, ground = TitlePicture.height - ((wolf ? 488 : 492) - pic.top)
        m.texture = tex; m.size = CGSize(width: w, height: h); m.anchorPoint = CGPoint(x: 0.5, y: 0.06)
        m.position = CGPoint(x: x, y: ground)
        m.alpha = min(1, min(k, 1 - k) * 6) * 0.92
        m.isHidden = false
        // eyes: near the front of the head (cuts face left)
        let eye = wolf ? CGPoint(x: -0.30, y: 0.66) : CGPoint(x: -0.12, y: 0.86), blink = part(t * 0.7) > 0.93 ? 0 : 1.0
        for (i, e) in prowlEyes.enumerated() {
            e.isHidden = false
            e.position = CGPoint(x: x + eye.x * w + CGFloat(i) * 5, y: ground + eye.y * h)
            e.alpha = m.alpha * blink
        }
    }

    private func drawDoor(_ t: CGFloat) {
        let y0 = pic.top
        inDoor.begin()
        for (i, p) in pic.stars.enumerated() {
            let n = CGFloat(i), k = max(0, sin(t * (1 + hash(n) * 1.6) + n * 2.4))
            inDoor.glow(p.x, p.y - y0, 5 + 5 * k, Self.star, 0.75 * k)
            if k > 0.7 {
                inDoor.put(p.x, p.y - y0, 8 * k, 0.8, .white, (k - 0.7) * 3, soft: false)
                inDoor.put(p.x, p.y - y0, 0.8, 8 * k, .white, (k - 0.7) * 3, soft: false)
            }
        }
        let fall = t.truncatingRemainder(dividingBy: 7) / 0.8
        if fall < 1, !pic.stars.isEmpty { inDoor.put(428 - fall * 75, 204.5 + fall * 60 - y0, 40, 3.4, .white, sin(fall * .pi), soft: true, turn: atan2(21, 26)) }
        let skeleton = !pic.eyes.isEmpty
        if skeleton {
            let open = min(1, max(0, sin(t * 0.8) * 3 + 1.6)) * (part(t * 0.31) > 0.96 ? 0 : 1)
            inDoor.put(386.5, 326 - y0, 17, 7, Self.dark, 1 - open, soft: false, add: false)
            inDoor.glow(396, 270 - y0, 70, Self.moon, 0.3 + 0.1 * sin(t))
            for e in pic.eyes {
                inDoor.glow(e.x, e.y - y0, 16, Self.eye, 0.8 * open)
                inDoor.glow(e.x, e.y - y0, 5, .white, 0.7 * open)
            }
        }
        for i in 0..<9 {
            let n = CGFloat(i), k = part(t * 0.035 + n / 9)
            inDoor.glow(330 + k * 110, (skeleton ? 492 : 470) + sin(n * 3) * (skeleton ? 10 : 26) - y0, skeleton ? 36 : 48, i % 2 == 1 ? Self.haze : Self.moon, (skeleton ? 0.16 : 0.28) * sin(k * .pi))
        }
        inDoor.end()
    }

    /// Moonlight, mist and fireflies that come in through the door.
    private func drawNight(_ t: CGFloat) {
        let y0 = pic.top, power = pic.ray * (0.85 + 0.15 * sin(t * 0.8)), skeleton = !pic.eyes.isEmpty
        ray?.alpha = power
        back.glow(400, (skeleton ? 520 : 400) - y0, skeleton ? 120 : 190, Self.moon, power * (skeleton ? 0.45 : 0.7))
        for i in 0..<8 {
            let n = CGFloat(i), k = part(t * 0.05 + n / 8)
            back.glow(385 + k * 130 + sin(n * 5) * 24, 512 + k * 46 + sin(t * 0.5 + n) * 5 - y0, 34 + k * 40, Self.moon, pic.mist * sin(k * .pi))
        }
        for i in 0..<14 {
            let n = CGFloat(i), k = part(t * (0.03 + hash(n, 3) * 0.03) + hash(n, 1))
            let x = 375 + k * (120 + hash(n, 2) * 260) + sin(t * 0.9 + n) * 12, y = 470 - k * 170 * hash(n, 4) + sin(t * 0.7 + n * 2) * 16 - y0
            let a = sin(k * .pi) * (0.4 + 0.6 * max(0, sin(t * 2.4 + n)))
            back.glow(x, y, 8, Self.fly, a)
            back.put(x, y, 1.6, 1.6, .white, a, soft: false)
        }
    }

    private func drawFire(_ t: CGFloat, _ flicker: CGFloat) {
        let x0 = pic.fire.x, f = pic.fire.y - pic.top
        for i in 0..<26 {
            let n = CGFloat(i), k = part(t * (0.9 + hash(n, 1) * 0.7) + hash(n, 2))
            let x = x0 + (hash(n, 3) - 0.5) * 46 * pic.fireWide * (1 - k * 0.55) + sin(t * 6 + n) * 3 * k
            back.glow(x, f + 4 - k * (26 + 18 * hash(n, 4)), 9 * (1 - k) + 3, k < 0.35 ? Self.flame : Self.flameEnd, 0.42 * (1 - k) * flicker)
        }
        for i in 0..<16 {
            let n = CGFloat(i), k = part(t * (0.22 + hash(n, 5) * 0.25) + hash(n, 6))
            let x = x0 + (hash(n, 7) - 0.5) * 80 * pic.fireWide + sin(t * 2 + n * 2) * 7 * k
            back.put(x, f - 2 - k * 105, 1.8, 1.8, Self.ember, sin(k * .pi) * (0.5 + 0.5 * sin(t * 12 + n)), soft: false)
        }
        back.glow(x0, f - 15, 100, Self.hearth, 0.4 * flicker)
        back.glow(x0, f + 30, 260, Self.hearth, 0.2 * flicker)
        back.put(x0, f + 85, 520, 146, Self.hearth, 0.26 * flicker, soft: true)
        for i in 0..<6 {
            let n = CGFloat(i), k = part(t * 0.13 + n / 6)
            back.glow(pic.steam.x + sin(k * 5 + n) * 7, pic.steam.y - k * 42 - pic.top, 9 + k * 12, Self.steam, 0.16 * sin(k * .pi))
        }
    }

    private func drawLights(_ t: CGFloat) {
        let y0 = pic.top
        for (i, c) in pic.candles.enumerated() {
            let a = lamp(t, CGFloat(i + 20))
            back.glow(c.x, c.y - y0, 13, Self.wick, 0.55 * a)
            back.glow(c.x, c.y + 4 - y0, 62, Self.amber, 0.28 * a)
        }
        if let l = pic.lantern {
            let a = lamp(t, 50)
            back.glow(l.x, l.y - y0, 40, Self.lampCore, 0.5 * a)
            back.glow(l.x, l.y - y0, 150, Self.amber, 0.3 * a)
        }
        for (i, l) in pic.lamps.enumerated() {
            let a = lamp(t, CGFloat(i)) * pic.lampLight
            back.glow(l.x, l.y - y0, 34 * l.s, Self.lampCore, 0.4 * a)
            back.glow(l.x, l.y - y0, 130 * l.s, Self.amber, 0.24 * a)
        }
    }

    /// Two smiling cuts in turn, with the upper body sinking a little for each breath.
    private func drawGuests(_ t: CGFloat) {
        for (i, g) in dotGuests.enumerated() where !g.cuts.isEmpty {
            g.node.texture = g.cuts[Int(t / 0.22 + CGFloat(i) * 1.3) % g.cuts.count]      // the battle idle loop, a little slower
        }
        for g in guests {
            let shown = part(t * 0.34 + g.base * 0.37) < 0.42 ? 1 : 0, sink = 1.1 + 1.1 * sin(t * 1.9 + g.base * 1.7)
            for (n, c) in g.cuts.enumerated() {
                c.low.isHidden = n != shown
                c.high.isHidden = n != shown
                c.high.size.height = c.chest - sink + 0.6
            }
        }
        guard let p = pic.notes else { return }
        for (i, l) in notes.enumerated() {
            let n = CGFloat(i), k = part(t * 0.16 + n / 5), x = p.x + k * 90 + sin(t * 2 + n * 2) * 9, y = TitlePicture.height - (p.y - k * 95)
            l.gold.position = CGPoint(x: x, y: y)
            l.ink.position = CGPoint(x: x + 2, y: y - 2)
            l.gold.alpha = sin(k * .pi) * 0.95
            l.ink.alpha = l.gold.alpha
        }
    }

    private func drawFront(_ t: CGFloat) {
        front.begin()
        if let g = pic.cast.first(where: { $0.id == "innkeeper" }) { front.glow(g.x - 60, g.y - 48, 46, Self.ember, 0.5 * lamp(t, 42)) }
        for i in 0..<34 {
            let n = CGFloat(i), k = part(t * (0.016 + hash(n, 11) * 0.025) + hash(n, 12)), s: CGFloat = hash(n, 15) > 0.7 ? 2.4 : 1.5
            front.put(hash(n, 13) * TitlePicture.width + sin(t * 0.35 + n) * 26, TitlePicture.height * (1 - k), s, s, Self.dust, sin(k * .pi) * (0.15 + 0.35 * hash(n, 14)), soft: false)
        }
        front.end()
    }
}

/// The picture behind the title buttons. Stands still with Reduce Motion.
struct TitleStage: View {
    let picture: TitlePicture
    let still: Bool
    @State private var scene: TitleScene?

    var body: some View {
        ZStack {
            if let art = PixelArt.cgImage(picture.still) {
                Color.black.overlay { Image(decorative: art, scale: 1).interpolation(.high).resizable().scaledToFill() }.clipped()
            }
            if !still, let scene { SpriteView(scene: scene, preferredFramesPerSecond: 30) }
        }
        .allowsHitTesting(false)
        .onAppear { if !still, scene == nil { scene = TitleScene(picture) } }
    }
}

/// Title buttons: gold for the way into the night, brown wood for the rest.
/// Side menu of the title: a kit icon (assets/ui/kit) and the word. The icon is 27 dots, shown at 2/3 so it sits inside the 35 pt sign.
struct TitleMenuLabel: View {
    let title: String, icon: String
    var body: some View {
        HStack(spacing: 4) { PixelImage(name: icon, unit: 2.0 / 3).accessibilityHidden(true); Text(title) }
    }
}

struct TitleButtonStyle: ButtonStyle {
    var gold = false
    var size: CGFloat = 14
    /// UI 시트 1 wooden sign (ui_skin_wood / ui_skin_gold, 2 pt a dot); it sinks while pressed.
    func makeBody(configuration: Configuration) -> some View {
        let down = configuration.isPressed
        return configuration.label
            .font(InnFont.ui(size, bold: true)).lineLimit(1).fixedSize()
            .foregroundColor(Color(hex: 0x2E1608))
            .shadow(color: Color(hex: 0xFFE2A0).opacity(0.6), radius: 0, y: 1)
            .offset(y: down ? 1 : -1)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(Skin("ui_skin_" + (gold ? "gold" : "wood") + (down ? "_down" : ""), inset: 14, mode: .stretch))
            .contentShape(Rectangle().inset(by: -4))
            .onChange(of: down) { if $0 { InnSound.play("tap", volume: 0.6) } }
    }
}
