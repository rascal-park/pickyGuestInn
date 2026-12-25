// 확정된 손님 18컷 전투 시트(assets/incoming/pixel-motion-test/<id>_motion18_test.*)를 앱용 컷으로 자른다.
// 사용(저장소 루트에서): swiftc -O tools/art/pack_guests.swift -o /tmp/pack_guests && /tmp/pack_guests <id> <키높이px> [미리보기.png]
// 시트 규격: 2560×1440, 1~3행 4컷(대기·걷기·공격), 4행 6컷(피격 2 + 쓰러짐 4), 배경 #FF00FF 또는 #00FF00.
// 하는 일: 배경 빼기 → 배경색 덩어리(생성기 별 표시) 지우기 → 칸 가운데·발끝 기준 정렬 → 키높이(px)에 맞춰 면적 평균 축소, 알파는 0/255.
// 결과: assets/characters/<id>/cuts/<동작>_<n>.png, 표준출력 첫 줄에 GuestArt 줄에 넣을 값(JSON).
import Foundation
import CoreGraphics
import ImageIO
import UniformTypeIdentifiers

let args = CommandLine.arguments
guard args.count >= 3, let target = Double(args[2]) else { print("usage: pack_guests <id> <idleHeightPx> [preview.png]"); exit(1) }
let id = args[1]
let dir = "assets/incoming/pixel-motion-test"
let fm = FileManager.default
guard let file = ["png", "jpg"].map({ "\(dir)/\(id)_motion18_test.\($0)" }).first(where: { fm.fileExists(atPath: $0) }) else { print("no sheet for \(id)"); exit(1) }

guard let src = CGImageSourceCreateWithURL(URL(fileURLWithPath: file) as CFURL, nil),
      let im = CGImageSourceCreateImageAtIndex(src, 0, nil) else { print("cannot load"); exit(1) }
let W = im.width, H = im.height
var raw = [UInt8](repeating: 0, count: W * H * 4)
CGContext(data: &raw, width: W, height: H, bitsPerComponent: 8, bytesPerRow: W * 4, space: CGColorSpaceCreateDeviceRGB(),
          bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue)!.draw(im, in: CGRect(x: 0, y: 0, width: W, height: H))
@inline(__always) func rgb(_ i: Int) -> (Int, Int, Int) { (Int(raw[i * 4]), Int(raw[i * 4 + 1]), Int(raw[i * 4 + 2])) }

// 1. 배경 키: 왼쪽 위 구석 색으로 마젠타/초록 판단
let c0 = rgb(4 * W + 4)
let green = c0.1 > c0.0 && c0.1 > c0.2
func isKey(_ r: Int, _ g: Int, _ b: Int) -> Bool {
    green ? (g - max(r, b) > 60 && g > 150) : (min(r, b) - g > 60 && min(r, b) > 150)
}
var fg = [Bool](repeating: false, count: W * H)
for i in 0..<(W * H) { let (r, g, b) = rgb(i); fg[i] = !isKey(r, g, b) }
// 가장자리 3점 안에서 배경색이 번진 점(JPEG·생성기 번짐)도 배경으로 본다. 안쪽의 보라 망토 등은 건드리지 않는다.
func isFringe(_ r: Int, _ g: Int, _ b: Int) -> Bool {
    green ? (g - max(r, b) > 25 && g > 110) : (min(r, b) - g > 25 && min(r, b) > 110)
}
for _ in 0..<3 {
    var next = fg
    for y in 1..<(H - 1) { for x in 1..<(W - 1) {
        let p = y * W + x
        guard fg[p], !fg[p - 1] || !fg[p + 1] || !fg[p - W] || !fg[p + W] else { continue }
        let (r, g, b) = rgb(p); if isFringe(r, g, b) { next[p] = false }
    } }
    fg = next
}

// 2. 덩어리 나누기 (4방향). 배경색에 가까운 밝은 덩어리(별 표시)와 잡티는 지운다.
var label = [Int32](repeating: -1, count: W * H)
struct Blob { var n = 0, x0 = Int.max, y0 = Int.max, x1 = -1, y1 = -1, sx = 0, sy = 0, r = 0, g = 0, b = 0 }
var blobs: [Blob] = []
var stack: [Int] = []
for start in 0..<(W * H) where fg[start] && label[start] < 0 {
    let k = Int32(blobs.count); var bl = Blob(); label[start] = k; stack.append(start)
    while let p = stack.popLast() {
        let x = p % W, y = p / W, (r, g, b) = rgb(p)
        bl.n += 1; bl.sx += x; bl.sy += y; bl.r += r; bl.g += g; bl.b += b
        bl.x0 = min(bl.x0, x); bl.x1 = max(bl.x1, x); bl.y0 = min(bl.y0, y); bl.y1 = max(bl.y1, y)
        for q in [x > 0 ? p - 1 : -1, x < W - 1 ? p + 1 : -1, y > 0 ? p - W : -1, y < H - 1 ? p + W : -1] where q >= 0 && fg[q] && label[q] < 0 {
            label[q] = k; stack.append(q)
        }
    }
    blobs.append(bl)
}
var keep = [Bool](repeating: false, count: blobs.count)
var dropped: [String] = []
for (k, b) in blobs.enumerated() {
    let r = b.r / b.n, g = b.g / b.n, bb = b.b / b.n
    let keyish = green ? (g - max(r, bb) > 40 && g > 150) : (min(r, bb) - g > 40 && min(r, bb) > 170)
    if b.n < 40 { continue }
    if keyish { dropped.append("blob \(b.n)px @\(b.sx / b.n),\(b.sy / b.n) rgb(\(r),\(g),\(bb))"); continue }
    keep[k] = true
}

// 3. 칸 배정: 1~3행 4칸, 4행 6칸. 덩어리 무게중심이 들어간 칸.
let rowH = Double(H) / 4
let poses: [(String, Int, Int)] = [("idle", 0, 4), ("walk", 1, 4), ("attack", 2, 4), ("hit", 3, 2), ("down", 3, 4)]
func cell(_ b: Blob) -> (Int, Int) {
    let cx = Double(b.sx) / Double(b.n), cy = Double(b.sy) / Double(b.n)
    let row = min(3, Int(cy / rowH)), cols = row == 3 ? 6 : 4
    return (row, min(cols - 1, Int(cx / (Double(W) / Double(cols)))))
}
struct Frame { var x0 = Int.max, y0 = Int.max, x1 = -1, y1 = -1, ax = 0.0, blobs: Set<Int32> = [] }
var frames = [[Frame]](repeating: [], count: 4)
for row in 0..<4 { frames[row] = (0..<(row == 3 ? 6 : 4)).map { c in Frame(ax: (Double(c) + 0.5) * Double(W) / Double(row == 3 ? 6 : 4)) } }
for (k, b) in blobs.enumerated() where keep[k] {
    let (r, c) = cell(b)
    frames[r][c].blobs.insert(Int32(k))
    frames[r][c].x0 = min(frames[r][c].x0, b.x0); frames[r][c].x1 = max(frames[r][c].x1, b.x1)
    frames[r][c].y0 = min(frames[r][c].y0, b.y0); frames[r][c].y1 = max(frames[r][c].y1, b.y1)
}
for r in 0..<4 { for (c, f) in frames[r].enumerated() where f.x1 < 0 { print("empty cell row \(r + 1) col \(c + 1)"); exit(1) } }

// 4. 배율: 대기 4컷 키의 가운데값을 target(px)에 맞춘다.
let idleH = frames[0].map { Double($0.y1 - $0.y0 + 1) }.sorted()
let scale = target / ((idleH[1] + idleH[2]) / 2)
// 공통 캔버스: 앵커(칸 가운데, 발끝) 기준 좌우 최대 폭, 위 최대 높이. 좌우 대칭(앱은 x 가운데 기준).
var half = 0.0, up = 0.0
for row in frames { for f in row { half = max(half, f.ax - Double(f.x0), Double(f.x1 + 1) - f.ax); up = max(up, Double(f.y1 + 1 - f.y0)) } }
let pad = 2
let cw = Int((half * scale).rounded(.up)) * 2 + pad * 2, ch = Int((up * scale).rounded(.up)) + pad + 1
let footY = ch - 1   // 발끝 줄 바로 아래가 캔버스 맨 아래 1점

func render(_ f: Frame) -> [UInt8] {
    var out = [UInt8](repeating: 0, count: cw * ch * 4)
    let inv = 1 / scale
    for oy in 0..<ch { for ox in 0..<cw {
        // 출력 점 → 원본 사각형
        let sx0 = f.ax + (Double(ox) - Double(cw) / 2) * inv, sy0 = Double(f.y1 + 1) - Double(footY - oy) * inv
        let xa = Int(sx0.rounded(.down)), xb = Int((sx0 + inv).rounded(.up)), ya = Int(sy0.rounded(.down)), yb = Int((sy0 + inv).rounded(.up))
        var n = 0, tot = 0, r = 0, g = 0, b = 0
        let ylo = max(0, ya), yhi = min(H, yb), xlo = max(0, xa), xhi = min(W, xb)
        guard ylo < yhi, xlo < xhi else { continue }
        for y in ylo..<yhi { for x in xlo..<xhi {
            let cxp = Double(x) + 0.5, cyp = Double(y) + 0.5
            guard cxp >= sx0, cxp < sx0 + inv, cyp >= sy0, cyp < sy0 + inv else { continue }
            tot += 1
            let p = y * W + x, l = label[p]
            guard l >= 0, f.blobs.contains(l) else { continue }
            let c = rgb(p); n += 1; r += c.0; g += c.1; b += c.2
        } }
        guard tot > 0, n * 2 >= tot else { continue }
        let o = (oy * cw + ox) * 4
        out[o] = UInt8(r / n); out[o + 1] = UInt8(g / n); out[o + 2] = UInt8(b / n); out[o + 3] = 255
    } }
    return out
}
func save(_ px: [UInt8], _ w: Int, _ h: Int, _ path: String) {
    var d = px
    let ctx = CGContext(data: &d, width: w, height: h, bitsPerComponent: 8, bytesPerRow: w * 4, space: CGColorSpaceCreateDeviceRGB(),
                        bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
    let dst = CGImageDestinationCreateWithURL(URL(fileURLWithPath: path) as CFURL, UTType.png.identifier as CFString, 1, nil)!
    CGImageDestinationAddImage(dst, ctx.makeImage()!, nil); CGImageDestinationFinalize(dst)
}

let outDir = "assets/characters/\(id)/cuts"
try? fm.createDirectory(atPath: outDir, withIntermediateDirectories: true)
for name in (try? fm.contentsOfDirectory(atPath: outDir)) ?? [] where name.hasSuffix(".png") { try? fm.removeItem(atPath: "\(outDir)/\(name)") }
var all: [(String, [UInt8])] = []
var boxU = (Int.max, Int.max, -1, -1)
for (pose, row, n) in poses {
    let start = pose == "down" ? 2 : 0
    for i in 0..<n {
        let px = render(frames[row][start + i])
        save(px, cw, ch, "\(outDir)/\(pose)_\(i).png")
        all.append(("\(pose)_\(i)", px))
        if pose == "idle" { for y in 0..<ch { for x in 0..<cw where px[(y * cw + x) * 4 + 3] > 0 {
            boxU = (min(boxU.0, x), min(boxU.1, y), max(boxU.2, x), max(boxU.3, y)) } } }
    }
}
// 미리보기: 18컷을 어두운 남색 바탕에 6×3 으로, 2배 확대
if args.count > 3 {
    let cols = 6, z = 2, pw = cw * cols * z, ph = ch * 3 * z
    var pv = [UInt8](repeating: 0, count: pw * ph * 4)
    for i in 0..<(pw * ph) { pv[i * 4] = 22; pv[i * 4 + 1] = 26; pv[i * 4 + 2] = 48; pv[i * 4 + 3] = 255 }
    for (k, (_, px)) in all.enumerated() {
        let ox = (k % cols) * cw * z, oy = (k / cols) * ch * z
        for y in 0..<(ch * z) { for x in 0..<(cw * z) {
            let s = ((y / z) * cw + x / z) * 4; guard px[s + 3] > 0 else { continue }
            let d = ((oy + y) * pw + ox + x) * 4; pv[d] = px[s]; pv[d + 1] = px[s + 1]; pv[d + 2] = px[s + 2]
        } }
    }
    save(pv, pw, ph, args[3])
}
let feet = Double(footY) / Double(ch)
print("{\"id\":\"\(id)\",\"w\":\(cw),\"h\":\(ch),\"feet\":\(String(format: "%.4f", feet)),\"box\":[\(boxU.0),\(boxU.1),\(boxU.2 - boxU.0 + 1),\(boxU.3 - boxU.1 + 1)],\"scale\":\(String(format: "%.4f", scale)),\"key\":\"\(green ? "green" : "magenta")\"}")
for d in dropped { FileHandle.standardError.write("dropped \(d)\n".data(using: .utf8)!) }
