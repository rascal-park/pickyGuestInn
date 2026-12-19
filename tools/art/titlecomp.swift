// Pixel conversion tool (macOS, no external deps). Swift port of pix.cs core operations.
import Foundation
import CoreGraphics
import ImageIO
import UniformTypeIdentifiers

struct Img { var w: Int; var h: Int; var px: [UInt32] } // ARGB

func load(_ path: String) -> Img {
    guard let src = CGImageSourceCreateWithURL(URL(fileURLWithPath: path) as CFURL, nil),
          let im = CGImageSourceCreateImageAtIndex(src, 0, nil) else { fatalError("cannot load \(path)") }
    let w = im.width, h = im.height
    var raw = [UInt8](repeating: 0, count: w * h * 4)
    let ctx = CGContext(data: &raw, width: w, height: h, bitsPerComponent: 8, bytesPerRow: w * 4,
        space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
    ctx.draw(im, in: CGRect(x: 0, y: 0, width: w, height: h))
    var px = [UInt32](repeating: 0, count: w * h)
    for i in 0..<(w * h) {
        let a = Int(raw[i*4+3]); if a == 0 { continue }
        let r = min(255, Int(raw[i*4]) * 255 / a), g = min(255, Int(raw[i*4+1]) * 255 / a), b = min(255, Int(raw[i*4+2]) * 255 / a)
        px[i] = UInt32(a) << 24 | UInt32(r) << 16 | UInt32(g) << 8 | UInt32(b)
    }
    return Img(w: w, h: h, px: px)
}

func save(_ img: Img, _ path: String) {
    var raw = [UInt8](repeating: 0, count: img.w * img.h * 4)
    for (i, c) in img.px.enumerated() {
        let a = Int(c >> 24 & 255)
        raw[i*4] = UInt8(Int(c >> 16 & 255) * a / 255); raw[i*4+1] = UInt8(Int(c >> 8 & 255) * a / 255)
        raw[i*4+2] = UInt8(Int(c & 255) * a / 255); raw[i*4+3] = UInt8(a)
    }
    let ctx = CGContext(data: &raw, width: img.w, height: img.h, bitsPerComponent: 8, bytesPerRow: img.w * 4,
        space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
    let out = CGImageDestinationCreateWithURL(URL(fileURLWithPath: path) as CFURL, UTType.png.identifier as CFString, 1, nil)!
    CGImageDestinationAddImage(out, ctx.makeImage()!, nil)
    CGImageDestinationFinalize(out)
}

@inline(__always) func ch(_ c: UInt32) -> (Int, Int, Int, Int) { (Int(c >> 24 & 255), Int(c >> 16 & 255), Int(c >> 8 & 255), Int(c & 255)) }

/// Box-average f x f blocks; alpha becomes 0 or 255 (same rule as pix.cs).
func down(_ s: Img, _ f: Int) -> Img {
    let ow = s.w / f, oh = s.h / f
    var o = Img(w: ow, h: oh, px: [UInt32](repeating: 0, count: ow * oh))
    for y in 0..<oh { for x in 0..<ow {
        var sa = 0, sr = 0, sg = 0, sb = 0
        for j in 0..<f { for i in 0..<f {
            let (a, r, g, b) = ch(s.px[(y*f+j) * s.w + x*f+i]); sa += a; sr += r*a; sg += g*a; sb += b*a
        } }
        if sa * 2 < 255 * f * f { continue }
        o.px[y * ow + x] = 0xFF000000 | UInt32(sr/sa) << 16 | UInt32(sg/sa) << 8 | UInt32(sb/sa)
    } }
    return o
}

func dist(_ a: (Int, Int, Int), _ r: Int, _ g: Int, _ b: Int) -> Double {
    let dr = Double(a.0 - r), dg = Double(a.1 - g), db = Double(a.2 - b)
    return dr*dr*0.3 + dg*dg*0.59 + db*db*0.11
}

func snap(_ img: inout Img, _ pal: [(Int, Int, Int)]) {
    var cache = [UInt32: UInt32]()
    for i in 0..<img.px.count {
        let c = img.px[i]; if c >> 24 != 255 { img.px[i] = 0; continue }
        if let v = cache[c & 0xFFFFFF] { img.px[i] = v; continue }
        let (_, r, g, b) = ch(c)
        var best = 0, bd = Double.greatestFiniteMagnitude
        for (k, p) in pal.enumerated() { let d = dist(p, r, g, b); if d < bd { bd = d; best = k } }
        let q = pal[best]; let v = 0xFF000000 | UInt32(q.0) << 16 | UInt32(q.1) << 8 | UInt32(q.2)
        cache[c & 0xFFFFFF] = v; img.px[i] = v
    }
}

/// Median cut + k-means, for the free (non-fixed) palette mode.
func medianCut(_ img: Img, _ n: Int) -> [(Int, Int, Int)] {
    var pts = [[Int]]()
    for c in img.px where c >> 24 == 255 { let (_, r, g, b) = ch(c); pts.append([r, g, b]) }
    if pts.isEmpty { return [] }
    var boxes = [pts]
    while boxes.count < n {
        var bi = -1, best = -1, bc = 0
        for (k, bx) in boxes.enumerated() where bx.count >= 2 { for c in 0..<3 {
            let v = bx.map { $0[c] }; let rg = v.max()! - v.min()!; if rg > best { best = rg; bi = k; bc = c } } }
        if bi < 0 || best <= 0 { break }
        let sorted = boxes[bi].sorted { $0[bc] < $1[bc] }; let mid = sorted.count / 2
        boxes[bi] = Array(sorted[..<mid]); boxes.append(Array(sorted[mid...]))
    }
    var pal = boxes.filter { !$0.isEmpty }.map { b in (0..<3).map { c in Double(b.reduce(0) { $0 + $1[c] }) / Double(b.count) } }
    for _ in 0..<4 {
        var sum = [[Double]](repeating: [0,0,0], count: pal.count), cnt = [Int](repeating: 0, count: pal.count)
        for p in pts {
            var best = 0, bd = Double.greatestFiniteMagnitude
            for (k, q) in pal.enumerated() { let d = dist((Int(q[0]), Int(q[1]), Int(q[2])), p[0], p[1], p[2]); if d < bd { bd = d; best = k } }
            for c in 0..<3 { sum[best][c] += Double(p[c]) }; cnt[best] += 1
        }
        for k in 0..<pal.count where cnt[k] > 0 { pal[k] = sum[k].map { $0 / Double(cnt[k]) } }
    }
    return pal.map { (Int($0[0].rounded()), Int($0[1].rounded()), Int($0[2].rounded())) }
}

func readPalette(_ path: String) -> [(Int, Int, Int)] {
    let t = try! String(contentsOfFile: path, encoding: .utf8)
    return t.split(separator: "\n").map { $0.trimmingCharacters(in: .whitespaces) }
        .filter { $0.count == 6 && !$0.hasPrefix("#") }
        .map { let v = Int($0, radix: 16)!; return (v >> 16 & 255, v >> 8 & 255, v & 255) }
}

func bounds(_ s: Img) -> (Int, Int, Int, Int)? {
    var x0 = s.w, y0 = s.h, x1 = -1, y1 = -1
    for y in 0..<s.h { for x in 0..<s.w where s.px[y*s.w+x] >> 24 != 0 { x0 = min(x0,x); x1 = max(x1,x); y0 = min(y0,y); y1 = max(y1,y) } }
    return x1 < 0 ? nil : (x0, y0, x1, y1)
}

func crop(_ s: Img, _ x0: Int, _ y0: Int, _ w: Int, _ h: Int) -> Img {
    var o = Img(w: w, h: h, px: [UInt32](repeating: 0, count: w * h))
    for y in 0..<h { for x in 0..<w { o.px[y*w+x] = s.px[(y0+y)*s.w + x0+x] } }
    return o
}


// ---- titlecomp: compose title screen layers (672x378) ----
// Usage: titlecomp <titleV3Dir> <nativeDir> <palette.hex> <outDir>
func resize(_ s: Img, _ ow: Int, _ oh: Int) -> Img {
    var o = Img(w: ow, h: oh, px: [UInt32](repeating: 0, count: ow * oh))
    let fx = Double(s.w) / Double(ow), fy = Double(s.h) / Double(oh)
    for y in 0..<oh { for x in 0..<ow {
        let x0 = Int(Double(x) * fx), x1 = max(x0 + 1, Int(Double(x + 1) * fx)), y0 = Int(Double(y) * fy), y1 = max(y0 + 1, Int(Double(y + 1) * fy))
        var sa = 0.0, sr = 0.0, sg = 0.0, sb = 0.0, n = 0.0
        for j in y0..<min(y1, s.h) { for i in x0..<min(x1, s.w) {
            let (a, r, g, b) = ch(s.px[j * s.w + i]); let af = Double(a); sa += af; sr += Double(r) * af; sg += Double(g) * af; sb += Double(b) * af; n += 1 } }
        if sa <= 0 { continue }
        o.px[y * ow + x] = UInt32(min(255, sa / n)) << 24 | UInt32(sr / sa) << 16 | UInt32(sg / sa) << 8 | UInt32(sb / sa)
    } }
    return o
}
func over(_ d: inout Img, _ s: Img, _ ox: Int, _ oy: Int) {
    for y in 0..<s.h { for x in 0..<s.w {
        let dx = x + ox, dy = y + oy; if dx < 0 || dy < 0 || dx >= d.w || dy >= d.h { continue }
        let (sa, sr, sg, sb) = ch(s.px[y * s.w + x]); if sa == 0 { continue }
        let (_, dr, dg, db) = ch(d.px[dy * d.w + dx]); let t = Double(sa) / 255
        d.px[dy * d.w + dx] = 0xFF000000 | UInt32(Double(sr) * t + Double(dr) * (1 - t)) << 16 | UInt32(Double(sg) * t + Double(dg) * (1 - t)) << 8 | UInt32(Double(sb) * t + Double(db) * (1 - t))
    } }
}
func hardAlpha(_ s: inout Img, _ th: Int) { for i in 0..<s.px.count { s.px[i] = (Int(s.px[i] >> 24) >= th) ? (s.px[i] | 0xFF000000) : 0 } }
func quantFree(_ s: inout Img, _ n: Int) { snap(&s, medianCut(s, n)) }

let A = CommandLine.arguments
let v3 = A[1], nat = A[2], pal = readPalette(A[3]), out = A[4]
let bg = load(nat + "/title_bg.png")
// scene: scaled bg centered on inn door (340,182); sky/ground extended
var scene = Img(w: 672, h: 378, px: [UInt32](repeating: 0xFF000000, count: 672 * 378))
let sb = resize(bg, 380, 214), ox = 63, oy = 77
var skyTop = [UInt32](), grTop = [UInt32]()
for x in 0..<sb.w { skyTop.append(sb.px[x]); grTop.append(sb.px[(sb.h - 1) * sb.w + x]) }
func avg(_ r: [UInt32]) -> UInt32 { var a = (0,0,0); for c in r { let (_, x, y, z) = ch(c); a.0 += x; a.1 += y; a.2 += z }; return 0xFF000000 | UInt32(a.0/r.count) << 16 | UInt32(a.1/r.count) << 8 | UInt32(a.2/r.count) }
let skyC = avg(skyTop), grC = avg(grTop)
for y in 0..<378 { for x in 0..<672 {
    let sx = x - ox, sy = y - oy
    if sx >= 0 && sx < sb.w && sy >= 0 && sy < sb.h { scene.px[y*672+x] = sb.px[sy*sb.w+sx] }
    else if y < oy { let t = Double(y) / Double(oy); // darker at very top
        let (_, r, g, b) = ch(skyC); let k = 0.75 + 0.25 * t
        scene.px[y*672+x] = 0xFF000000 | UInt32(Double(r)*k) << 16 | UInt32(Double(g)*k) << 8 | UInt32(Double(b)*k)
    } else { let d = max(0, y - (oy + sb.h)); let my = (y < oy + sb.h) ? min(max(sy, 0), sb.h - 1) : sb.h - 1 - (d % 70); let mx = min(max(sx, 0), sb.w - 1); let (_, r, g, b) = ch(sb.px[my*sb.w+mx]); let k = 1 - 0.3 * min(1, Double(d) / 90)
        scene.px[y*672+x] = 0xFF000000 | UInt32(Double(r)*k) << 16 | UInt32(Double(g)*k) << 8 | UInt32(Double(b)*k) }
} }
// moon restored at (293,71) from original, plus a few stars from original
let moon = crop(bg, 226, 46, 30, 32)
var moonA = moon; for i in 0..<moonA.px.count { let (_, r, g, b) = ch(moon.px[i]); if r + g + b < 330 { moonA.px[i] = 0 } }
over(&scene, moonA, 293, 71)
// stars (deterministic)
var seed: UInt64 = 7
func rnd() -> Int { seed = seed &* 6364136223846793005 &+ 1442695040888963407; return Int(seed >> 33) }
for _ in 0..<26 { let x = 250 + rnd() % 175, y = 8 + rnd() % 62; scene.px[y*672+x] = rnd() % 3 == 0 ? 0xFFFFF6AE : 0xFFB9C4F2 }
// watching eyes in bush (264,151)
for (ex, ey) in [(264,151),(268,151)] { scene.px[ey*672+ex] = 0xFFA83240; scene.px[ey*672+ex+1] = 0xFFE75243 }
// new stone path (path.png) blended in from y=210..225, full below
var pathImg = resize(load(v3 + "/path.png"), 228, 152)
for y in 0..<pathImg.h { for x in 0..<pathImg.w {
    let dx = 221 + x, dy = 210 + y; if dx >= 672 || dy >= 378 { continue }
    let t = min(1.0, Double(y) / 15.0); let (_, r, g, b) = ch(pathImg.px[y * pathImg.w + x]); let (_, br, bg2, bb) = ch(scene.px[dy * 672 + dx])
    scene.px[dy * 672 + dx] = 0xFF000000 | UInt32(Double(r) * t + Double(br) * (1 - t)) << 16 | UInt32(Double(g) * t + Double(bg2) * (1 - t)) << 8 | UInt32(Double(b) * t + Double(bb) * (1 - t))
} }
save(scene, out + "/scene_672x378.png")

var door = resize(load(v3 + "/door.png"), 672, 378); hardAlpha(&door, 128); quantFree(&door, 64)
save(door, out + "/door_672x378.png")
var keeper = resize(load(v3 + "/keeper.png"), 246, 328); hardAlpha(&keeper, 140); snap(&keeper, pal)
// iris fix (REVIEW.md round 6): fixed rows, pupil + highlight kept
func iris(_ k: inout Img, _ rows: [(Int, Int, Int)], _ px: (Int, Int), _ hl: (Int, Int)) {
    for (i, r) in rows.enumerated() { for x in r.1...r.2 { k.px[r.0 * k.w + x] = i < 2 ? 0xFF16483C : 0xFF58C68A } }
    k.px[px.1 * k.w + px.0] = 0xFF251825; k.px[hl.1 * k.w + hl.0] = 0xFFFFFDED
}
iris(&keeper, [(62,111,114),(63,110,115),(64,110,115),(65,111,114)], (112,64), (111,63))
iris(&keeper, [(54,133,136),(55,132,137),(56,132,137),(57,133,136)], (134,56), (133,55))
save(keeper, out + "/keeper_246x328.png")
var wm = load(v3 + "/wordmark.png"); if let b = bounds(wm) { wm = crop(wm, b.0, b.1, b.2 - b.0 + 1, b.3 - b.1 + 1) }
var wms = resize(wm, 187, 187 * wm.h / wm.w); hardAlpha(&wms, 110); quantFree(&wms, 24)
save(wms, out + "/wordmark_187.png")
var comp = scene; over(&comp, door, 0, 0); over(&comp, keeper, 416, 53); over(&comp, wms, 31, 43)
save(comp, out + "/title_preview_672x378.png")
print("ok")
