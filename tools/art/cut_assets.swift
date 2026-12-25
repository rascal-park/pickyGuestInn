// Cuts designer deliveries (assets/incoming/) into app art. macOS only, no external deps.
//   swiftc -O tools/art/cut_assets.swift -o /tmp/cut_assets
//   cut_assets key    <in> <out.png> <x0> <y0> <x1> <y1>   crop the rect, #FF00FF background -> transparent, trim
//   cut_assets up     <in> <out.png> <k>                  nearest-neighbour ×k (app UI: 1 dot = k pt)
//   cut_assets tint   <in> <out.png> <rrggbb> [wood]      recolour the coloured metal/wood to the hue, keeping light and shade
//   cut_assets warm   <in> <out.png> [drop]               magenta glow left in a lit icon: pink dots turn gold (or are dropped)
//   cut_assets contact <out.png> <k> <in>...              look-over sheet: every piece ×k on dark ground
//   cut_assets mask   <in> <out.png> <cx> <cy> <r>         read the star watermark alpha from a flat #FF00FF area (alpha = G/255)
//   cut_assets unmark <in> <mask.png> <out.png> <cx> <cy> <scale> [search]
//                     reverse-blend the white star (out = (in - a*255)/(1-a)); with "search", try nearby centre/scale
//                     and keep the one that leaves the smoothest result, printing it
//   cut_assets dot    <in> <out.png> <x0> <y0> <x1> <y1> [pitch]
//                     key the rect like "key", then find the generator's dot grid (pitch and phase from the colour edges,
//                     or the given pitch) and write one pixel per dot: median colour of the dot's middle, alpha 0/255
import Foundation
import CoreGraphics
import ImageIO
import UniformTypeIdentifiers

struct Img { var w: Int; var h: Int; var px: [UInt8] } // straight RGBA

func load(_ path: String) -> Img {
    guard let src = CGImageSourceCreateWithURL(URL(fileURLWithPath: path) as CFURL, nil),
          let im = CGImageSourceCreateImageAtIndex(src, 0, nil) else { fatalError("cannot load \(path)") }
    let w = im.width, h = im.height
    var raw = [UInt8](repeating: 0, count: w * h * 4)
    let ctx = CGContext(data: &raw, width: w, height: h, bitsPerComponent: 8, bytesPerRow: w * 4,
        space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
    ctx.draw(im, in: CGRect(x: 0, y: 0, width: w, height: h))
    for i in stride(from: 0, to: raw.count, by: 4) {
        let a = Int(raw[i+3]); if a == 0 || a == 255 { continue }
        for c in 0..<3 { raw[i+c] = UInt8(min(255, Int(raw[i+c]) * 255 / a)) }
    }
    return Img(w: w, h: h, px: raw)
}

func save(_ img: Img, _ path: String, opaque: Bool = false) {
    var raw = img.px
    for i in stride(from: 0, to: raw.count, by: 4) {
        let a = Int(raw[i+3]); for c in 0..<3 { raw[i+c] = UInt8(Int(raw[i+c]) * a / 255) }
    }
    let info = opaque ? CGImageAlphaInfo.noneSkipLast.rawValue : CGImageAlphaInfo.premultipliedLast.rawValue
    let ctx = CGContext(data: &raw, width: img.w, height: img.h, bitsPerComponent: 8, bytesPerRow: img.w * 4,
        space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: info)!
    let out = CGImageDestinationCreateWithURL(URL(fileURLWithPath: path) as CFURL, UTType.png.identifier as CFString, 1, nil)!
    CGImageDestinationAddImage(out, ctx.makeImage()!, nil)
    guard CGImageDestinationFinalize(out) else { fatalError("cannot write \(path)") }
}

@inline(__always) func rgb(_ s: Img, _ x: Int, _ y: Int) -> (Int, Int, Int) {
    let i = (y * s.w + x) * 4; return (Int(s.px[i]), Int(s.px[i+1]), Int(s.px[i+2]))
}

/// Background: magenta and the light-pink star sitting on it.
@inline(__always) func isKey(_ r: Int, _ g: Int, _ b: Int) -> Bool { r > 170 && b > 170 && g < 175 && r - g > 70 && b - g > 70 }
/// Anti-aliased edge mixed with magenta (keeps purple flowers: they are blue-heavy, not red+blue).
@inline(__always) func isFringe(_ r: Int, _ g: Int, _ b: Int) -> Bool { r - g > 60 && b - g > 60 && abs(r - b) < 80 }

func key(_ s: Img, _ x0: Int, _ y0: Int, _ x1: Int, _ y1: Int) -> Img {
    let w = x1 - x0, h = y1 - y0
    var o = Img(w: w, h: h, px: [UInt8](repeating: 0, count: w * h * 4))
    for y in 0..<h { for x in 0..<w {
        let (r, g, b) = rgb(s, x0 + x, y0 + y); let i = (y * w + x) * 4
        if isKey(r, g, b) { continue }
        o.px[i] = UInt8(r); o.px[i+1] = UInt8(g); o.px[i+2] = UInt8(b); o.px[i+3] = 255
    } }
    // Two passes of fringe removal next to transparent pixels.
    for _ in 0..<2 {
        var clear = [Int]()
        for y in 0..<h { for x in 0..<w {
            let i = (y * w + x) * 4; guard o.px[i+3] != 0 else { continue }
            var edge = false
            for (dx, dy) in [(1,0),(-1,0),(0,1),(0,-1)] {
                let nx = x + dx, ny = y + dy
                if nx < 0 || ny < 0 || nx >= w || ny >= h || o.px[(ny * w + nx) * 4 + 3] == 0 { edge = true }
            }
            if edge && isFringe(Int(o.px[i]), Int(o.px[i+1]), Int(o.px[i+2])) { clear.append(i) }
        } }
        for i in clear { o.px[i+3] = 0 }
    }
    // Drop specks: components smaller than 0.2% of the opaque area (stray stars, noise).
    var label = [Int32](repeating: -1, count: w * h), sizes = [Int](), total = 0
    for p in 0..<(w * h) where o.px[p * 4 + 3] != 0 && label[p] < 0 {
        let id = Int32(sizes.count); var stack = [p]; label[p] = id; var n = 0
        while let q = stack.popLast() {
            n += 1; let qx = q % w, qy = q / w
            for (dx, dy) in [(1,0),(-1,0),(0,1),(0,-1)] {
                let nx = qx + dx, ny = qy + dy
                guard nx >= 0, ny >= 0, nx < w, ny < h else { continue }
                let r = ny * w + nx
                if label[r] < 0 && o.px[r * 4 + 3] != 0 { label[r] = id; stack.append(r) }
            }
        }
        sizes.append(n); total += n
    }
    for p in 0..<(w * h) where label[p] >= 0 && sizes[Int(label[p])] * 500 < total { o.px[p * 4 + 3] = 0 }
    // Trim.
    var bx0 = w, by0 = h, bx1 = -1, by1 = -1
    for y in 0..<h { for x in 0..<w where o.px[(y * w + x) * 4 + 3] != 0 { bx0 = min(bx0, x); bx1 = max(bx1, x); by0 = min(by0, y); by1 = max(by1, y) } }
    guard bx1 >= 0 else { fatalError("nothing left after keying") }
    let tw = bx1 - bx0 + 1, th = by1 - by0 + 1
    var t = Img(w: tw, h: th, px: [UInt8](repeating: 0, count: tw * th * 4))
    for y in 0..<th { for x in 0..<tw { for c in 0..<4 { t.px[(y * tw + x) * 4 + c] = o.px[((by0 + y) * w + bx0 + x) * 4 + c] } } }
    print("trimmed \(tw)x\(th) at \(x0 + bx0),\(y0 + by0)")
    return t
}

/// Bilinear sample of the mask (alpha 0...1) at mask coordinates.
func sample(_ m: Img, _ x: Double, _ y: Double) -> Double {
    let x0 = Int(floor(x)), y0 = Int(floor(y)); let fx = x - Double(x0), fy = y - Double(y0)
    func at(_ xx: Int, _ yy: Int) -> Double { xx < 0 || yy < 0 || xx >= m.w || yy >= m.h ? 0 : Double(m.px[(yy * m.w + xx) * 4]) / 255 }
    return at(x0, y0) * (1 - fx) * (1 - fy) + at(x0 + 1, y0) * fx * (1 - fy) + at(x0, y0 + 1) * (1 - fx) * fy + at(x0 + 1, y0 + 1) * fx * fy
}

/// Reverse-blend; returns the result and a roughness score (lower = star gone more cleanly).
func unmark(_ s: Img, _ m: Img, _ cx: Double, _ cy: Double, _ scale: Double) -> (Img, Double) {
    var o = s
    let half = Double(m.w) / 2 * scale
    let xs = max(1, Int(cx - half) - 2), xe = min(s.w - 2, Int(cx + half) + 2)
    let ys = max(1, Int(cy - half) - 2), ye = min(s.h - 2, Int(cy + half) + 2)
    for y in ys...ye { for x in xs...xe {
        let a = sample(m, (Double(x) - cx) / scale + Double(m.w) / 2, (Double(y) - cy) / scale + Double(m.h) / 2)
        guard a > 0.004 else { continue }
        let i = (y * s.w + x) * 4
        for c in 0..<3 { o.px[i+c] = UInt8(max(0, min(255, ((Double(s.px[i+c]) - a * 255) / (1 - min(a, 0.95))).rounded()))) }
    } }
    // The star's anti-aliased rim never inverts exactly (JPEG, sub-pixel offset): refill the rim band
    // from nearby pixels that are outside the band.
    func alphaAt(_ x: Int, _ y: Int) -> Double { sample(m, (Double(x) - cx) / scale + Double(m.w) / 2, (Double(y) - cy) / scale + Double(m.h) / 2) }
    var peak = 0.0; for p in stride(from: 0, to: m.px.count, by: 4) { peak = max(peak, Double(m.px[p]) / 255) }
    var band = Set<Int>()
    for y in ys...ye { for x in xs...xe {
        let v = alphaAt(x, y); var lo = v, hi = v
        for (dx, dy) in [(1,0),(-1,0),(0,1),(0,-1)] { let n = alphaAt(x + dx, y + dy); lo = min(lo, n); hi = max(hi, n) }
        if hi - lo > peak * 0.10 { band.insert(y * s.w + x) }
    } }
    let before = o
    for p in band {
        let x = p % s.w, y = p / s.w; var sum = [0.0, 0.0, 0.0], n = 0.0
        for dy in -4...4 { for dx in -4...4 {
            let q = (y + dy) * s.w + x + dx
            guard x + dx >= 0, x + dx < s.w, y + dy >= 0, y + dy < s.h, !band.contains(q) else { continue }
            let wgt = 1 / Double(1 + dx * dx + dy * dy)
            for c in 0..<3 { sum[c] += Double(before.px[q * 4 + c]) * wgt }; n += wgt
        } }
        if n > 0 { for c in 0..<3 { o.px[p * 4 + c] = UInt8((sum[c] / n).rounded()) } }
    }
    var rough = 0.0
    for y in ys...ye { for x in xs...xe {
        let i = (y * s.w + x) * 4
        for c in 0..<3 {
            let v = Double(o.px[i+c])
            rough += abs(4 * v - Double(o.px[i+c+4]) - Double(o.px[i+c-4]) - Double(o.px[i+c+s.w*4]) - Double(o.px[i+c-s.w*4]))
        }
    } }
    return (o, rough)
}

/// Edge strength between neighbouring columns (vertical = false) or rows.
func edges(_ t: Img, vertical: Bool) -> [Double] {
    let n = vertical ? t.h : t.w, m = vertical ? t.w : t.h
    var e = [Double](repeating: 0, count: n)
    for i in 1..<n { var sum = 0.0; for j in 0..<m {
        let (x0, y0, x1, y1) = vertical ? (j, i - 1, j, i) : (i - 1, j, i, j)
        let p = (y0 * t.w + x0) * 4, q = (y1 * t.w + x1) * 4
        if t.px[p+3] != t.px[q+3] { sum += 255; continue }
        for c in 0..<3 { sum += abs(Double(t.px[p+c]) - Double(t.px[q+c])) }
    }; e[i] = sum }
    return e
}

/// Best (pitch, phase): grid lines that sit on the most colour change, per line.
func grid(_ e: [Double], fixed: Double?) -> (Double, Double) {
    var best = (-1.0, 6.0, 0.0)
    let total = e.reduce(0, +) / Double(e.count)
    for p in stride(from: fixed ?? 4.0, through: fixed ?? 16.0, by: 0.02) {
        for ph in stride(from: 0.0, to: p, by: 0.25) {
            var s = 0.0, k = 0.0, x = ph
            while x < Double(e.count) { let i = Int(x.rounded()); if i > 0 && i < e.count { s += max(e[i], i + 1 < e.count ? e[i+1] * 0.5 : 0) }; k += 1; x += p }
            let score = s / max(1, k) - total
            if score > best.0 { best = (score, p, ph) }
        }
    }
    return (best.1, best.2)
}

func dot(_ t: Img, pitch fixed: Double?) -> Img {
    let (px, fx) = grid(edges(t, vertical: false), fixed: fixed)
    let (py0, fy0) = grid(edges(t, vertical: true), fixed: fixed ?? px)
    let py = abs(py0 - px) / px < 0.06 ? py0 : px
    let fy = abs(py0 - px) / px < 0.06 ? fy0 : grid(edges(t, vertical: true), fixed: px).1
    let ox = fx - px * (fx / px).rounded(.down), oy = fy - py * (fy / py).rounded(.down)
    let w = Int(((Double(t.w) - ox) / px).rounded(.up)) + (ox > 0.5 ? 1 : 0)
    let h = Int(((Double(t.h) - oy) / py).rounded(.up)) + (oy > 0.5 ? 1 : 0)
    let sx = ox > 0.5 ? ox - px : ox, sy = oy > 0.5 ? oy - py : oy
    var o = Img(w: w, h: h, px: [UInt8](repeating: 0, count: w * h * 4))
    for gy in 0..<h { for gx in 0..<w {
        let x0 = sx + Double(gx) * px, y0 = sy + Double(gy) * py
        var rs = [Int](), gs = [Int](), bs = [Int](), on = 0, all = 0
        for y in Int((y0 + py * 0.25).rounded())...Int((y0 + py * 0.75).rounded()) { for x in Int((x0 + px * 0.25).rounded())...Int((x0 + px * 0.75).rounded()) {
            guard x >= 0, y >= 0, x < t.w, y < t.h else { continue }
            all += 1; let i = (y * t.w + x) * 4; guard t.px[i+3] != 0 else { continue }
            on += 1; rs.append(Int(t.px[i])); gs.append(Int(t.px[i+1])); bs.append(Int(t.px[i+2]))
        } }
        guard all > 0, on * 2 > all else { continue }
        rs.sort(); gs.sort(); bs.sort()
        let i = (gy * w + gx) * 4
        o.px[i] = UInt8(rs[rs.count / 2]); o.px[i+1] = UInt8(gs[gs.count / 2]); o.px[i+2] = UInt8(bs[bs.count / 2]); o.px[i+3] = 255
    } }
    // Outline dots that still carry the magenta (pink-purple, not the dark-brown ink or the night-blue fill): drop them.
    for _ in 0..<2 {
        var clear = [Int]()
        for y in 0..<h { for x in 0..<w {
            let i = (y * w + x) * 4; guard o.px[i+3] != 0 else { continue }
            let r = Int(o.px[i]), g = Int(o.px[i+1]), b = Int(o.px[i+2])
            guard b - g > 15 && r - g > 30 && r > 70 else { continue }
            var edge = false
            for (dx, dy) in [(1,0),(-1,0),(0,1),(0,-1)] {
                let nx = x + dx, ny = y + dy
                if nx < 0 || ny < 0 || nx >= w || ny >= h || o.px[(ny * w + nx) * 4 + 3] == 0 { edge = true }
            }
            if edge { clear.append(i) }
        } }
        for i in clear { o.px[i+3] = 0 }
    }
    print(String(format: "dots %dx%d pitch %.2f x %.2f", w, h, px, py))
    return trimmed(o)
}

func trimmed(_ o: Img) -> Img {
    var bx0 = o.w, by0 = o.h, bx1 = -1, by1 = -1
    for y in 0..<o.h { for x in 0..<o.w where o.px[(y * o.w + x) * 4 + 3] != 0 { bx0 = min(bx0, x); bx1 = max(bx1, x); by0 = min(by0, y); by1 = max(by1, y) } }
    guard bx1 >= 0 else { return o }
    let tw = bx1 - bx0 + 1, th = by1 - by0 + 1
    var t = Img(w: tw, h: th, px: [UInt8](repeating: 0, count: tw * th * 4))
    for y in 0..<th { for x in 0..<tw { for c in 0..<4 { t.px[(y * tw + x) * 4 + c] = o.px[((by0 + y) * o.w + bx0 + x) * 4 + c] } } }
    return t
}

func up(_ s: Img, _ k: Int) -> Img {
    var o = Img(w: s.w * k, h: s.h * k, px: [UInt8](repeating: 0, count: s.w * k * s.h * k * 4))
    for y in 0..<o.h { for x in 0..<o.w { let i = ((y / k) * s.w + x / k) * 4, j = (y * o.w + x) * 4; for c in 0..<4 { o.px[j+c] = s.px[i+c] } } }
    return o
}

/// Hue swap of the saturated pixels (brass, painted wood); dark ink and the night-blue insides stay.
func tint(_ s: Img, _ hex: String, wood: Bool) -> Img {
    let v = Int(hex, radix: 16)!; let to = [Double(v >> 16 & 255), Double(v >> 8 & 255), Double(v & 255)]
    var o = s
    for p in 0..<(s.w * s.h) where s.px[p*4+3] != 0 {
        let q = (0..<3).map { Double(s.px[p*4+$0]) }
        let light = (0.3 * q[0] + 0.59 * q[1] + 0.11 * q[2]) / 255
        let warm = q[0] > q[2] + 18 && q.max()! > 70        // brass, wood, gold: not the dark-blue fill
        guard warm else { continue }
        for c in 0..<3 {
            let out = light < 0.5 ? to[c] * light / 0.5 * 0.92 : to[c] + (255 - to[c]) * (light - 0.5) * 1.6
            o.px[p*4+c] = UInt8(max(0, min(255, wood ? q[c] * 0.35 + out * 0.65 : out)))
        }
    }
    return o
}

let a = CommandLine.arguments
guard a.count >= 3 else { print("usage: see header"); exit(1) }
switch a[1] {
case "key":
    let s = load(a[2]); save(key(s, Int(a[4])!, Int(a[5])!, Int(a[6])!, Int(a[7])!), a[3])
case "dot":
    let s = load(a[2]); let t = key(s, Int(a[4])!, Int(a[5])!, Int(a[6])!, Int(a[7])!)
    save(dot(t, pitch: a.count > 8 ? Double(a[8]) : nil), a[3])
case "up":
    save(up(load(a[2]), Int(a[4])!), a[3])
case "tint":
    save(tint(load(a[2]), a[4], wood: a.count > 5), a[3])
case "warm":
    var o = load(a[2]); let drop = a.count > 4
    for p in 0..<(o.w * o.h) where o.px[p*4+3] != 0 {
        let r = Double(o.px[p*4]), g = Double(o.px[p*4+1]), b = Double(o.px[p*4+2])
        guard b - g > 6 && r - g > 30 else { continue }
        if drop { o.px[p*4+3] = 0; continue }
        o.px[p*4+1] = UInt8(min(255, max(g, r * 0.78))); o.px[p*4+2] = UInt8(min(b, g * 0.55))
    }
    save(trimmed(o), a[3])
case "contact":
    let k = Int(a[3])!; let ims = a[4...].map { up(load($0), k) }
    let W = 1600; var x = 8, y = 8, rowH = 0; var spots = [(Int, Int)]()
    for im in ims { if x + im.w > W - 8 { x = 8; y += rowH + 8; rowH = 0 }; spots.append((x, y)); x += im.w + 8; rowH = max(rowH, im.h) }
    let H = y + rowH + 8
    var o = Img(w: W, h: H, px: [UInt8](repeating: 0, count: W * H * 4))
    for p in 0..<(W * H) { o.px[p*4] = 40; o.px[p*4+1] = 70; o.px[p*4+2] = 60; o.px[p*4+3] = 255 }
    for (im, (ox, oy)) in zip(ims, spots) { for yy in 0..<im.h { for xx in 0..<im.w {
        let i = (yy * im.w + xx) * 4; guard im.px[i+3] != 0 else { continue }
        let j = ((oy + yy) * W + ox + xx) * 4; for c in 0..<4 { o.px[j+c] = im.px[i+c] }
    } } }
    save(o, a[2])
case "mask":
    let s = load(a[2]); let cx = Int(a[4])!, cy = Int(a[5])!, r = Int(a[6])!
    let n = 2 * r + 1
    var m = Img(w: n, h: n, px: [UInt8](repeating: 255, count: n * n * 4)); var peak = 0
    for y in 0..<n { for x in 0..<n {
        let (_, g, _) = rgb(s, cx - r + x, cy - r + y); let v = g < 6 ? 0 : g   // JPEG-free PNG: tiny G is noise
        let i = (y * n + x) * 4; m.px[i] = UInt8(v); m.px[i+1] = UInt8(v); m.px[i+2] = UInt8(v); peak = max(peak, v)
    } }
    print("mask \(n)x\(n), peak alpha \(Double(peak) / 255)")
    save(m, a[3])
case "unmark":
    let s = load(a[2]), m = load(a[3])
    var cx = Double(a[5])!, cy = Double(a[6])!, sc = Double(a[7])!
    if a.count > 8 && a[8] == "search" {
        var best = Double.greatestFiniteMagnitude, bc = (cx, cy, sc)
        for ds in stride(from: -0.12, through: 0.12, by: 0.02) { for dx in stride(from: -12.0, through: 12.0, by: 1.0) { for dy in stride(from: -12.0, through: 12.0, by: 1.0) {
            let r = unmark(s, m, cx + dx, cy + dy, sc + ds).1
            if r < best { best = r; bc = (cx + dx, cy + dy, sc + ds) }
        } } }
        (cx, cy, sc) = bc
        print("best centre \(cx),\(cy) scale \(sc)")
    }
    save(unmark(s, m, cx, cy, sc).0, a[4], opaque: true)
default:
    print("unknown command"); exit(1)
}
