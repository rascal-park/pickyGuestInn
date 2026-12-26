import SpriteKit
import SwiftUI

/// Title picture: the painted inn with a living fire, candles and guests. 1344 x 618 dots, always filling the screen.
/// Two pictures exist: `inn` is the title of the game, `six` is the alternative that the test menu can switch on.
struct TitlePicture {
    static let width: CGFloat = 1344, height: CGFloat = 618
    static let testKey = "inn.title.concert"

    let name: String                     // assets/title/stage/title_<name>, _still
    let song: String                     // assets/audio/<song>.m4a
    let top: CGFloat                     // first row of the 1344 x 756 painting that is shown; every number below is counted in the painting
    let candles: [CGPoint], lamps: [(x: CGFloat, y: CGFloat, s: CGFloat)]
    let fire: CGPoint, fireBox: CGRect, fireWide: CGFloat, steam: CGPoint
    let lampLight: CGFloat, ray: CGFloat, mist: CGFloat
    let door: [CGPoint]
    var lantern: CGPoint? = nil          // painted lantern of Lumière
    var eyes: [CGPoint] = []             // painted skeleton behind the door
    var breathing: [[CGFloat]] = []      // painted guests: left, right, top, chest, then feet and amount (six) or speed and phase (inn)
    /// Where the camera dives in, as a part of the shown picture.
    var hole: CGPoint { CGPoint(x: 385 / Self.width, y: (345 - top) / Self.height) }
    var still: String { "title_\(name)_still" }

    /// Points of the screen per dot: the picture covers the whole screen.
    static func unit(_ screen: CGSize) -> CGFloat { max(screen.width / width, screen.height / height) }
    /// 2026-12-26 대표 지시: the title is the peaceful inn with seven guests (`inn`). The test menu switch brings back 6번 네 사람의 밤.
    static var current: TitlePicture { TestMode.available && UserDefaults.standard.bool(forKey: testKey) ? six : inn }

    private static func points(_ list: [[CGFloat]]) -> [CGPoint] { list.map { CGPoint(x: $0[0], y: $0[1]) } }

    static let six = TitlePicture(
        name: "six", song: "bgm_title_night", top: 98,
        candles: points([[894, 232], [913, 232], [934, 240], [1057, 216], [118, 524], [1207, 558]]),
        lamps: [(224, 152, 1), (602, 187, 1), (161, 287, 0.8), (519, 290, 0.8), (1211, 103, 0.9), (1311, 296, 0.8)],
        fire: CGPoint(x: 1034, y: 498), fireBox: CGRect(x: 1006, y: 444, width: 62, height: 46), fireWide: 0.62, steam: CGPoint(x: 1030, y: 402),
        lampLight: 0.25, ray: 0.5, mist: 0.28,
        door: points([[300, 208], [325, 204], [350, 205], [372, 216], [396, 234], [411, 260], [419, 285], [420, 475], [419, 507], [349, 501], [349, 300], [344, 267], [335, 245], [325, 229]]),
        lantern: CGPoint(x: 510, y: 471), eyes: points([[382.5, 325.5], [391, 326.5]]),
        breathing: [[545, 700, 360, 470, 606, 1.8], [690, 806, 360, 460, 590, 1.2], [806, 922, 355, 460, 598, 1.1], [925, 1006, 380, 480, 606, 1.2]])

    /// 평화로운 여관 7인 (2026-12-26 대표 확정). Made by assets/incoming/title-fix/compose.py; TitleInnScene moves it.
    static let inn = TitlePicture(
        name: "inn", song: "bgm_title", top: 84,
        candles: points([[710, 268], [728, 270], [744, 277], [853, 262], [932, 414], [118, 527], [1207, 558]]),
        lamps: [(224, 152, 1), (601, 187, 1), (161, 287, 0.8), (520, 290, 0.8), (1211, 102, 0.9), (1095, 137, 0.5), (1311, 296, 0.8), (960, 442, 0.8)],
        fire: CGPoint(x: 811, y: 480), fireBox: CGRect(x: 772, y: 436, width: 80, height: 48), fireWide: 1, steam: CGPoint(x: 874, y: 503),
        lampLight: 1, ray: 0, mist: 0,
        door: points([[349, 204], [374, 216], [395, 233], [411, 259], [418, 287], [419, 330], [349, 330]]),
        breathing: [[469, 604, 400, 512, 2.6, 0], [646, 754, 394, 494, 1.7, 1.6], [850, 926, 418, 508, 1.8, 3.1], [947, 1041, 316, 402, 1.6, 4.4],
                    [996, 1086, 415, 507, 1.7, 0.8], [980, 1046, 108, 162, 1.4, 2.2], [172, 281, 504, 602, 1.65, 5.2]])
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

private func rnd(_ a: CGFloat, _ b: CGFloat = 0) -> CGFloat { let s = sin(a * 127.1 + b * 311.7) * 43758.5453; return s - s.rounded(.down) }
private func noise(_ x: CGFloat, _ s: CGFloat) -> CGFloat {
    let i = x.rounded(.down), f = x - i, u = f * f * (3 - 2 * f)
    return rnd(i, s) * (1 - u) + rnd(i + 1, s) * u
}

/// The title of the game. The painting moves in whole dots (flames, candle tips, painted stars, guests breathing one dot in front of a wall
/// that stays still), and square 2-dot sparks, notes, steam and moon dust are drawn over it. Preview: 디자인 허브, 타이틀 탭 (assets/incoming/title-fix/motion.js).
final class TitleInnScene: SKScene {
    private let pic = TitlePicture.inn
    private let time = SKUniform(name: "u_t", float: 0), flick = SKUniform(name: "u_f", float: 0)
    private let dots = TitleBrush(), sky = TitleBrush()
    private var notes: [SKSpriteNode] = []
    private var start: TimeInterval?

    private static func ink(_ hex: UInt32) -> UIColor { UIColor(Color(hex: hex)) }
    private static let sparks = [ink(0xFFE08A), ink(0xFF9A38), ink(0xD8541C)], steam = ink(0xF0E2CC), moon = ink(0xA8C8FF), comet = ink(0xEAF4FF)
    /// Music notes, 2 painting dots a square: dark ink one square down and right, gold on top.
    private static let noteArt: [SKTexture] = [["..##.", "..#.#", "..#..", "..#..", "###..", "###.."], [".####", ".#..#", ".#..#", ".#..#", "##.##", "##.##"]].map { rows in
        let format = UIGraphicsImageRendererFormat(); format.scale = 1
        let t = SKTexture(image: UIGraphicsImageRenderer(size: CGSize(width: 6, height: 7), format: format).image { c in
            for (shift, color) in [(1, ink(0x2A120E)), (0, ink(0xFFE08A))] {
                color.setFill()
                for (y, row) in rows.enumerated() { for (x, ch) in row.enumerated() where ch == "#" { c.fill(CGRect(x: x + shift, y: y + shift, width: 1, height: 1)) } }
            }
        })
        t.filteringMode = .nearest
        return t
    }

    override init() {
        super.init(size: CGSize(width: TitlePicture.width, height: TitlePicture.height))
        scaleMode = .aspectFill
        backgroundColor = .black
        guard let room = Self.texture("title_inn"), let folk = Self.texture("title_inn_cast") else { return }
        let node = SKSpriteNode(texture: room, size: size)
        node.anchorPoint = .zero
        node.shader = SKShader(source: Self.shader(pic), uniforms: [time, flick, SKUniform(name: "u_folk", texture: folk)])
        addChild(node)
        let path = CGMutablePath()
        path.addLines(between: pic.door.map { CGPoint(x: $0.x, y: TitlePicture.height - ($0.y - pic.top)) })
        path.closeSubpath()
        let mask = SKShapeNode(path: path), crop = SKCropNode()
        mask.fillColor = .white; mask.strokeColor = .clear
        crop.maskNode = mask; crop.zPosition = 1
        crop.addChild(sky.node)
        addChild(crop)
        dots.node.zPosition = 2
        addChild(dots.node)
        for _ in 0..<4 {
            let n = SKSpriteNode(texture: Self.noteArt[0], size: CGSize(width: 12, height: 14))
            n.anchorPoint = CGPoint(x: 0, y: 1); n.zPosition = 3
            addChild(n); notes.append(n)
        }
    }
    required init?(coder: NSCoder) { fatalError("not used") }

    private static func texture(_ name: String) -> SKTexture? {
        guard let art = PixelArt.cgImage(name) else { return nil }
        let t = SKTexture(cgImage: art)
        t.filteringMode = .nearest
        return t
    }

    private static func shader(_ p: TitlePicture) -> String {
        func f(_ v: CGFloat) -> String { String(format: "%.3f", Double(v)) }
        let top = f(p.top), b = p.fireBox
        func at(_ q: String) -> String { "vec2((floor(\(q).x) + 0.5) / 1344.0, 1.0 - (floor(\(q).y) + 0.5 - \(top)) / 618.0)" }
        var s = """
        float h1(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
        float n1(float x, float s) { float i = floor(x); float k = fract(x); k = k * k * (3.0 - 2.0 * k); return mix(h1(vec2(i, s)), h1(vec2(i + 1.0, s)), k); }
        void main() {
         vec2 p = floor(vec2(v_tex_coord.x * 1344.0, (1.0 - v_tex_coord.y) * 618.0 + \(top))) + 0.5;
         vec2 q = p; float t = u_t; float tk = floor(t * 12.0) / 12.0;
         if (p.x > \(f(b.minX)) && p.x < \(f(b.maxX)) && p.y > \(f(b.minY)) && p.y < \(f(b.maxY))) {
          float y = p.y - \(f(b.minY));
          float h = clamp(y / 6.0, 0.0, 1.0) * clamp((\(f(b.height)) - y) / 14.0, 0.0, 1.0) * clamp((p.x - \(f(b.minX))) / 6.0, 0.0, 1.0) * clamp((\(f(b.maxX)) - p.x) / 6.0, 0.0, 1.0);
          q = vec2(p.x - (sin(y * 0.32 + tk * 9.0) * 2.8 + sin(y * 0.17 + tk * 5.3) * 2.2) * h, p.y + (sin(p.x * 0.21 + tk * 8.0) * 2.4 + sin(y * 0.25 + tk * 11.0) * 1.6) * h);
         }

        """
        for (i, c) in p.candles.enumerated() {
            s += " if (abs(p.x - \(f(c.x))) < 8.0 && p.y > \(f(c.y - 14)) && p.y < \(f(c.y + 4))) { float r = p.y - \(f(c.y - 14)); q.x = p.x - (sin(tk * 5.0 + \(f(CGFloat(i) * 3))) + 0.6 * sin(tk * 8.3 + \(f(CGFloat(i))))) * 1.5 * clamp((16.0 - r) / 12.0, 0.0, 1.0); }\n"
        }
        s += """
         vec3 c = texture2D(u_texture, \(at("q"))).rgb;
         if (p.x > 343.0 && p.x < 419.0 && p.y > 204.0 && p.y < 350.0) {
          float l = dot(c, vec3(0.3, 0.5, 0.2));
          if (l > 0.52 && c.b > c.r * 0.95) { float id = h1(floor(p / 9.0)); float k = 0.5 + 0.5 * sin(t * (1.1 + id * 2.2) + id * 40.0); c = mix(c * 0.42, min(c * 1.25, vec3(1.0)), k); }
          else if (c.b > c.r) { c *= 1.0 + 0.10 * sin(t * 0.55 + p.x * 0.05 + p.y * 0.035); }
         }
         vec2 g = p;

        """
        for b in p.breathing {
            s += " if (p.x > \(f(b[0])) && p.x < \(f(b[1])) && p.y > \(f(b[2] - 2)) && p.y < \(f(b[3])) && sin(t * \(f(b[4])) + \(f(b[5]))) > 0.15) { g.y = p.y + 1.0; }\n"
        }
        s += " vec4 m = texture2D(u_folk, \(at("g"))); if (m.a > 0.5) { c = m.rgb; }\n float a = 0.0; vec2 d;\n"
        for (i, l) in p.lamps.enumerated() {
            s += " d = (p - vec2(\(f(l.x)), \(f(l.y)))) / \(f(90 * l.s)); a += (n1(t * 2.3 + \(f(CGFloat(i) * 9)), \(f(CGFloat(i)))) - 0.35) * 0.34 * max(0.0, 1.0 - dot(d, d));\n"
        }
        for (i, l) in p.candles.enumerated() {
            s += " d = (p - vec2(\(f(l.x)), \(f(l.y)))) / 46.0; a += (n1(t * 5.0 + \(f(CGFloat(i) * 7)), \(f(CGFloat(i + 20)))) - 0.4) * 0.4 * max(0.0, 1.0 - dot(d, d));\n"
        }
        s += """
         d = (p - vec2(\(f(p.fire.x)), \(f(p.fire.y)))) / vec2(300.0, 170.0); float w = max(0.0, 1.0 - dot(d, d)); a += (u_f - 0.5) * 0.42 * w * w;
         a = floor(a * 48.0 + 0.5) / 48.0;
         gl_FragColor = vec4(c * vec3(1.0 + a * 1.05, 1.0 + a * 0.85, 1.0 + a * 0.5), 1.0);
        }
        """
        return s
    }

    private func dot(_ brush: TitleBrush, _ x: CGFloat, _ y: CGFloat, _ s: CGFloat, _ color: UIColor, _ a: CGFloat) {
        guard a > 0.02 else { return }
        brush.put((x / 2).rounded() * 2 + s / 2, ((y - pic.top) / 2).rounded() * 2 + s / 2, s, s, color, a, soft: false, add: false)
    }
    private func part(_ v: CGFloat) -> CGFloat { v - v.rounded(.down) }

    override func update(_ now: TimeInterval) {
        if start == nil { start = now }
        let t = 20 + CGFloat(now - (start ?? now))
        time.floatValue = Float(t)
        flick.floatValue = Float(noise(t * 6, 1) * 0.7 + noise(t * 2.2, 2) * 0.3)
        dots.begin()
        for i in 0..<14 {                                   // sparks of the hearth
            let n = CGFloat(i), v = t / (2.2 + rnd(n) * 1.6) + rnd(n, 3), k = part(v), turn = v.rounded(.down)
            dot(dots, 790 + rnd(n, turn) * 44 + sin(t * 2 + n) * 5 * k, 474 - k * (46 + rnd(n, turn + 9) * 44), k < 0.5 ? 3 : 2, Self.sparks[k < 0.35 ? 0 : k < 0.7 ? 1 : 2], (1 - k) * 1.1)
        }
        steam(t, 874, 503, 9, 34, 0.5)                      // soup, the hunter's mug, tea
        steam(t, 243, 598, 5, 22, 0.42)
        steam(t, 1020, 503, 5, 20, 0.42)
        for i in 0..<16 {                                   // moon dust in front of the door
            let n = CGFloat(i), k = part(t * (0.02 + rnd(n) * 0.02) + rnd(n, 5))
            dot(dots, 372 + rnd(n, 1) * 150 + k * 40, 520 + rnd(n, 2) * 130 - k * 46, 2, Self.moon, sin(k * .pi) * (0.18 + 0.22 * max(0, sin(t * 1.3 + n))))
        }
        dots.end()
        sky.begin()
        let fall = t.truncatingRemainder(dividingBy: 9) / 0.8
        if fall < 1 {
            for j in 0..<9 { let n = CGFloat(j); dot(sky, 420 - fall * 70 + n * 3, 214 + fall * 56 - n * 2.4, 2, Self.comet, sin(fall * .pi) * (1 - n / 9)) }
        }
        sky.end()
        for (i, node) in notes.enumerated() {
            let n = CGFloat(i), v = t / 4.4 + n / 4, k = part(v)
            node.texture = Self.noteArt[(i + Int(v)) % 2 == 1 ? 0 : 1]
            node.position = CGPoint(x: ((584 + k * 46 + sin(k * 9 + n * 2) * 9) / 2).rounded() * 2, y: TitlePicture.height - ((462 - k * 104 - pic.top) / 2).rounded() * 2)
            node.alpha = min(1, max(0, min(1, k * 7) * (1 - k) * 1.3))
        }
    }

    private func steam(_ t: CGFloat, _ x: CGFloat, _ y: CGFloat, _ count: Int, _ height: CGFloat, _ power: CGFloat) {
        for i in 0..<count {
            let n = CGFloat(i), k = part(t / (3 + rnd(n, 7)) + n / CGFloat(count))
            dot(dots, x + sin(k * 6 + n * 1.7 + t * 0.4) * 4 + (rnd(n, 2) - 0.5) * 8, y - k * height, 2, Self.steam, sin(k * .pi) * power)
        }
    }
}

/// 6번 네 사람의 밤 (test menu only).
final class TitleScene: SKScene {
    private let pic: TitlePicture
    private let time = SKUniform(name: "u_t", float: 0), light = SKUniform(name: "u_k", float: 0)
    private let inDoor = TitleBrush(), back = TitleBrush(), front = TitleBrush()
    private var ray: SKSpriteNode?
    private var start: TimeInterval?

    private static let moon = UIColor(Color(hex: 0x4A78E0)), haze = UIColor(Color(hex: 0x7A94C8)), eye = UIColor(Color(hex: 0x8FF0FF))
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

    private func part(_ v: CGFloat) -> CGFloat { v - v.rounded(.down) }
    private func lamp(_ t: CGFloat, _ i: CGFloat) -> CGFloat { 0.82 + 0.18 * noise(t * 4 + i * 9, i) }

    override func update(_ now: TimeInterval) {
        if start == nil { start = now }
        let t = 20 + CGFloat(now - (start ?? now))
        let flicker = 0.8 + 0.2 * noise(t * 7, 1) + 0.12 * sin(t * 13) * noise(t * 3, 2)
        time.floatValue = Float(t)
        light.floatValue = Float(0.55 + 0.35 * flicker)
        drawDoor(t)
        back.begin()
        drawNight(t)
        drawFire(t, flicker)
        drawLights(t)
        back.end()
        drawFront(t)
    }

    private func drawDoor(_ t: CGFloat) {
        let y0 = pic.top
        inDoor.begin()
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
            let n = CGFloat(i), k = part(t * (0.03 + rnd(n, 3) * 0.03) + rnd(n, 1))
            let x = 375 + k * (120 + rnd(n, 2) * 260) + sin(t * 0.9 + n) * 12, y = 470 - k * 170 * rnd(n, 4) + sin(t * 0.7 + n * 2) * 16 - y0
            let a = sin(k * .pi) * (0.4 + 0.6 * max(0, sin(t * 2.4 + n)))
            back.glow(x, y, 8, Self.fly, a)
            back.put(x, y, 1.6, 1.6, .white, a, soft: false)
        }
    }

    private func drawFire(_ t: CGFloat, _ flicker: CGFloat) {
        let x0 = pic.fire.x, f = pic.fire.y - pic.top
        for i in 0..<26 {
            let n = CGFloat(i), k = part(t * (0.9 + rnd(n, 1) * 0.7) + rnd(n, 2))
            let x = x0 + (rnd(n, 3) - 0.5) * 46 * pic.fireWide * (1 - k * 0.55) + sin(t * 6 + n) * 3 * k
            back.glow(x, f + 4 - k * (26 + 18 * rnd(n, 4)), 9 * (1 - k) + 3, k < 0.35 ? Self.flame : Self.flameEnd, 0.42 * (1 - k) * flicker)
        }
        for i in 0..<16 {
            let n = CGFloat(i), k = part(t * (0.22 + rnd(n, 5) * 0.25) + rnd(n, 6))
            let x = x0 + (rnd(n, 7) - 0.5) * 80 * pic.fireWide + sin(t * 2 + n * 2) * 7 * k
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

    private func drawFront(_ t: CGFloat) {
        front.begin()
        for i in 0..<34 {
            let n = CGFloat(i), k = part(t * (0.016 + rnd(n, 11) * 0.025) + rnd(n, 12)), s: CGFloat = rnd(n, 15) > 0.7 ? 2.4 : 1.5
            front.put(rnd(n, 13) * TitlePicture.width + sin(t * 0.35 + n) * 26, TitlePicture.height * (1 - k), s, s, Self.dust, sin(k * .pi) * (0.15 + 0.35 * rnd(n, 14)), soft: false)
        }
        front.end()
    }
}

/// The picture behind the title buttons. Stands still with Reduce Motion.
struct TitleStage: View {
    let picture: TitlePicture
    let still: Bool
    @State private var scene: SKScene?

    var body: some View {
        ZStack {
            if let art = PixelArt.cgImage(picture.still) {
                Color.black.overlay { Image(decorative: art, scale: 1).interpolation(picture.name == "inn" ? .none : .high).resizable().scaledToFill() }.clipped()
            }
            if !still, let scene { SpriteView(scene: scene, preferredFramesPerSecond: 30) }
        }
        .allowsHitTesting(false)
        .onAppear { if !still, scene == nil { scene = picture.name == "inn" ? TitleInnScene() : TitleScene(picture) } }
    }
}

/// Title buttons: gold for the way into the night, brown wood beside it. Cream letters with a brown rim, like the logo.
struct TitleButtonStyle: ButtonStyle {
    var gold = false
    var size: CGFloat = 20
    /// UI 시트 1 wooden sign (ui_skin_wood / ui_skin_gold, 2 pt a dot); it sinks while pressed.
    func makeBody(configuration: Configuration) -> some View {
        let down = configuration.isPressed, rim = Color(hex: 0x5A2F12)
        return configuration.label
            .font(InnFont.ui(size, bold: true)).lineLimit(1).fixedSize()
            .foregroundColor(Color(hex: 0xFFF0CF))
            .shadow(color: rim, radius: 0, x: 1).shadow(color: rim, radius: 0, x: -1).shadow(color: rim, radius: 0, y: 1).shadow(color: rim, radius: 0, y: -1)
            .offset(y: down ? 1 : 0)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background { Skin("ui_skin_" + (gold ? "gold" : "wood") + (down ? "_down" : ""), inset: 14) }
            .contentShape(Rectangle().inset(by: -4))
            .onChange(of: down) { if $0 { InnSound.play("tap", volume: 0.6) } }
    }
}

/// Small title menu button: the picture and its name inside one frame, 4/3 pt a dot (title_menu_*.png, UI 시트 1, 2, 4).
struct TitleMenuButton: View {
    static let size = CGSize(width: 58, height: 59), gap: CGFloat = 3
    let art: String, name: String
    let action: () -> Void
    var body: some View { Button(action: action) { EmptyView() }.buttonStyle(Style(art: art, name: name)).accessibilityLabel(name) }

    private struct Style: ButtonStyle {
        let art: String, name: String
        func makeBody(configuration: Configuration) -> some View {
            let down = configuration.isPressed
            ZStack(alignment: .top) {
                if let frame = PixelArt.cgImage("title_menu_frame") {
                    Image(uiImage: UIImage(cgImage: frame, scale: 0.75, orientation: .up)).interpolation(.none)
                        .resizable(capInsets: EdgeInsets(top: 8, leading: 8, bottom: 8, trailing: 8), resizingMode: .stretch)
                }
                if let mark = PixelArt.cgImage("title_menu_" + art) {
                    Image(decorative: mark, scale: 1).interpolation(.none).resizable()
                        .frame(width: CGFloat(mark.width) * 4 / 3, height: CGFloat(mark.height) * 4 / 3)
                        .offset(y: art == "guestbook" || art == "settings" ? 8 : 5)      // these two are flatter: keep all four the same distance from the name
                }
                HStack(spacing: 2) { ForEach(name.components(separatedBy: " "), id: \.self) { Text($0) } }
                    .font(InnFont.ui(11, bold: true)).foregroundColor(Color(hex: 0xFFF3D6)).lineLimit(1).fixedSize()
                    .frame(height: 12).offset(y: 39)
            }
            .frame(width: TitleMenuButton.size.width, height: TitleMenuButton.size.height)
            .brightness(down ? 0.12 : 0).offset(y: down ? 1 : 0)
            .contentShape(Rectangle())
            .onChange(of: down) { if $0 { InnSound.play("tap", volume: 0.6) } }
        }
    }
}
