// Pixel conversion tool (macOS, no external deps). Swift port of pix.cs core operations.
// Usage:
//   swiftc -O tools/art/pixtool.swift -o /tmp/pixtool
//   pixtool native  <in.png> <out.png> <factor> <palette.hex|N>   box-downsample, quantize (fixed palette file or N colors)
//   pixtool sheet   <in.png> <outDir> <cols> <rows> <cellOutW> <cellOutH> <palette.hex>
//                   split a sheet into cols x rows cells, fit each to cellOut (bottom-center foot anchor), snap to palette
//   pixtool up      <in.png> <out.png> <scale>                    nearest-neighbor preview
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

let a = CommandLine.arguments
guard a.count >= 2 else { print("usage: see header"); exit(1) }
switch a[1] {
case "native":
    var img = down(load(a[2]), Int(a[4])!)
    if a[5].hasSuffix(".hex") { snap(&img, readPalette(a[5])) } else { snap(&img, medianCut(img, Int(a[5])!)) }
    save(img, a[3]); print("\(a[3]) \(img.w)x\(img.h)")
case "sheet":
    // Each cell is cropped to its content, scaled by one common factor (largest fit of the tallest cell),
    // then placed with feet on the bottom row and horizontally centered, so foot anchors stay stable.
    let sh = load(a[2]), cols = Int(a[4])!, rows = Int(a[5])!, ow = Int(a[6])!, oh = Int(a[7])!, pal = readPalette(a[8])
    let cw = sh.w / cols, chh = sh.h / rows
    var cells = [Img](), maxH = 1, maxW = 1
    for r in 0..<rows { for c in 0..<cols {
        let cell = crop(sh, c*cw, r*chh, cw, chh); cells.append(cell)
        if let b = bounds(cell) { maxH = max(maxH, b.3 - b.1 + 1); maxW = max(maxW, b.2 - b.0 + 1) }
    } }
    let k = max(1, Int((Double(maxH) / Double(oh - 2)).rounded(.up)))  // 1px margin top/bottom; integer box factor
    try? FileManager.default.createDirectory(atPath: a[3], withIntermediateDirectories: true)
    for (i, cell) in cells.enumerated() {
        guard let b = bounds(cell) else { continue }
        var out = Img(w: ow, h: oh, px: [UInt32](repeating: 0, count: ow * oh))
        // anchor on cell-bottom-of-content: use common maxH box so frames keep relative offsets
        let padW = (maxW + k - 1) / k * k, padH = (maxH + k - 1) / k * k
        var box = Img(w: padW, h: padH, px: [UInt32](repeating: 0, count: padW * padH))
        let cx = (cell.w - (b.2 - b.0 + 1)) // unused spacing guard
        _ = cx
        let bw = b.2 - b.0 + 1, bh = b.3 - b.1 + 1
        for y in 0..<bh { for x in 0..<bw { box.px[(padH - bh + y) * padW + (padW - bw) / 2 + x] = cell.px[(b.1+y)*cell.w + b.0+x] } }
        var d = down(box, k); snap(&d, pal)
        let ox = (ow - d.w) / 2, oy = oh - 1 - d.h
        for y in 0..<d.h { for x in 0..<d.w where ox+x >= 0 && ox+x < ow && oy+y >= 0 { out.px[(oy+y)*ow + ox+x] = d.px[y*d.w+x] } }
        save(out, "\(a[3])/frame_\(String(format: "%02d", i)).png")
    }
    print("frames \(cells.count), factor \(k), out \(ow)x\(oh)")
case "up":
    let s = load(a[2]), f = Int(a[4])!
    var o = Img(w: s.w*f, h: s.h*f, px: [UInt32](repeating: 0, count: s.w*s.h*f*f))
    for y in 0..<o.h { for x in 0..<o.w { o.px[y*o.w+x] = s.px[(y/f)*s.w + x/f] } }
    save(o, a[3])
default: print("unknown command"); exit(1)
}
