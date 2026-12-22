// 사용(저장소 루트에서): swift tools/art/gen_body_width.swift
// idle_0.png 에서 몸의 앞쪽 폭(컷 가운데 → 바라보는 쪽 끝, 컷 폭 대비 비율)을 재서 ios/PickyGuestsInn/BodyWidth.swift 를 만든다.
// 전투에서 근접 공격이 멈추는 거리와 자리 겹침 계산에 쓴다. 안드로이드 포팅 때도 같은 표를 쓴다.
import Foundation
import CoreGraphics
import ImageIO

let renamed = ["alpha_wolf": "wolf_alpha", "cave_bat": "bat"]      // 폴더 → 게임 id (pack_monsters.js 와 같다)
let fm = FileManager.default
var rows: [String: Double] = [:]
for root in ["assets/characters", "assets/monsters"] {
    for d in try! fm.contentsOfDirectory(atPath: root) {
        let path = "\(root)/\(d)/\(root.hasSuffix("monsters") ? "pixel" : "cuts")/idle_0.png"
        guard let s = CGImageSourceCreateWithURL(URL(fileURLWithPath: path) as CFURL, nil), let im = CGImageSourceCreateImageAtIndex(s, 0, nil) else { continue }
        let w = im.width, h = im.height
        var px = [UInt8](repeating: 0, count: w * h * 4)
        let c = CGContext(data: &px, width: w, height: h, bitsPerComponent: 8, bytesPerRow: w * 4, space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
        c.draw(im, in: CGRect(x: 0, y: 0, width: w, height: h))
        var front = 0
        for x in 0..<w where (0..<h).filter({ px[($0 * w + x) * 4 + 3] > 100 }).count > max(4, h / 40) { front = x }   // thin tips do not count
        rows[renamed[d] ?? d] = Double(front) / Double(w) - 0.5
    }
}
var out = "// 자동 생성: swift tools/art/gen_body_width.swift (손으로 고치지 않는다)\nimport CoreGraphics\n\n"
out += "/// Front half of the body as a fraction of the cut width: decides where a melee attacker stops.\nenum BodyWidth {\n    static let front: [String: CGFloat] = [\n"
for k in rows.keys.sorted() { out += "        \"\(k)\": \(String(format: "%.3f", rows[k]!)),\n" }
out += "    ]\n}\n"
try! out.write(toFile: "ios/PickyGuestsInn/BodyWidth.swift", atomically: true, encoding: .utf8)
print("bodies:", rows.count)
