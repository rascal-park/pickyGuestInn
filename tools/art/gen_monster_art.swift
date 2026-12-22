// 사용(저장소 루트에서): swift tools/art/gen_monster_art.swift
// assets/monsters/<폴더>/frames.json + idle_0.png 의 보이는 높이로 ios/PickyGuestsInn/MonsterArt.swift 와
// ios/native-assets.txt 의 몬스터 줄(b_<id>_<모션>_<n>.png)을 만든다. 안드로이드 포팅 때도 같은 표를 쓴다.
import Foundation
import CoreGraphics
import ImageIO

// 게임 id → 에셋 폴더. 폴더 이름이 다른 둘(우두머리 늑대, 박쥐)만 다르다.
let folders: [String: String] = ["wolf_alpha": "alpha_wolf", "bat": "cave_bat"]
let bosses: Set<String> = ["skeleton_captain", "ant_queen", "wolf_alpha", "mushroom_lord", "orc_chief", "nol_captain",
                           "clock_keeper", "dragon_king", "abyss_being", "dawn_guardian"]
let keepOld: Set<String> = ["slime", "slime_warrior", "slime_mage", "slime_king"]   // 이미 연결됨
// 컷 안에 작게 그려진 그림: 화면 키(pt)를 직접 정한다. 일반 오크(95)와 비슷하거나 조금 크게.
let tall: [String: Double] = ["orc_warrior": 100, "orc_shaman": 96]
let fm = FileManager.default
let dirs = (try! fm.contentsOfDirectory(atPath: "assets/monsters")).filter { fm.fileExists(atPath: "assets/monsters/\($0)/frames.json") }
var ids: [String: String] = [:]   // id → folder
for d in dirs where !keepOld.contains(d) { ids[folders.first { $0.value == d }?.key ?? d] = d }

func visibleHeight(_ path: String) -> Int {
    guard let s = CGImageSourceCreateWithURL(URL(fileURLWithPath: path) as CFURL, nil), let im = CGImageSourceCreateImageAtIndex(s, 0, nil) else { return 0 }
    let w = im.width, h = im.height
    var d = [UInt8](repeating: 0, count: w * h * 4)
    let c = CGContext(data: &d, width: w, height: h, bitsPerComponent: 8, bytesPerRow: w * 4, space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
    c.draw(im, in: CGRect(x: 0, y: 0, width: w, height: h))
    var y0 = h, y1 = 0
    for y in 0..<h { for x in 0..<w where d[(y * w + x) * 4 + 3] > 20 { y0 = min(y0, y); y1 = max(y1, y); break } }
    return y1 - y0 + 1
}

var swift = "// 자동 생성: swift tools/art/gen_monster_art.swift (손으로 고치지 않는다)\nimport CoreGraphics\n\n"
swift += "/// 몬스터·보스 시트 연결표. frame = 512 정사각 컷의 화면 높이(pt), feet = 발 위치(위에서 비율), body = 화면에서 보이는 키(pt), counts = 모션별 컷 수.\n"
swift += "enum MonsterArt {\n    struct Entry { let feet: CGFloat, frame: CGFloat, body: CGFloat, counts: [String: Int] }\n    static let table: [String: Entry] = [\n"
var lines: [String] = []
for id in ids.keys.sorted() {
    let folder = ids[id]!
    let json = try! JSONSerialization.jsonObject(with: Data(contentsOf: URL(fileURLWithPath: "assets/monsters/\(folder)/frames.json"))) as! [String: Any]
    let motions = json["motions"] as! [String: [String: Any]]
    let feet = (json["anchor"] as! [String: Any])["yFromTop"] as! Double
    var counts: [String: Int] = [:]
    for (m, v) in motions {
        let n = v["count"] as! Int; counts[m] = n
        // 3x 기기 기준 화면 크기(frame pt × 3)를 넘지 않게 앱용 복사본 크기를 정한다(512 상한, 원본은 그대로).
        for i in 0..<n { lines.append("b_\(id)_\(m)_\(i).png assets/monsters/\(folder)/cuts/\(m)_\(i).png ##SIZE##") }
    }
    let h = Double(visibleHeight("assets/monsters/\(folder)/cuts/idle_0.png"))
    let k = tall[id].map { $0 / h } ?? (bosses.contains(id) ? min(170, max(110, h * 0.4)) / h : min(100, max(60, h * 0.24)) / h)
    let body = (h * k * 10).rounded() / 10, frame = (512 * k * 10).rounded() / 10
    let px = min(512, Int((frame * 3 / 32).rounded(.up)) * 32)
    for j in lines.indices where lines[j].hasSuffix("##SIZE##") { lines[j] = lines[j].replacingOccurrences(of: "##SIZE##", with: "\(px)") }
    let cs = counts.keys.sorted().map { "\"\($0)\": \(counts[$0]!)" }.joined(separator: ", ")
    swift += "        \"\(id)\": Entry(feet: \(feet), frame: \(frame), body: \(body), counts: [\(cs)]),\n"
}
swift += "    ]\n}\n"
try! swift.write(toFile: "ios/PickyGuestsInn/MonsterArt.swift", atomically: true, encoding: .utf8)
var native = try! String(contentsOfFile: "ios/native-assets.txt", encoding: .utf8).split(separator: "\n").map(String.init)
let mine = Set(lines.map { String($0.split(separator: " ")[0]) })
native.removeAll { mine.contains(String($0.split(separator: " ").first ?? "")) }
native += lines
try! (native.joined(separator: "\n") + "\n").write(toFile: "ios/native-assets.txt", atomically: true, encoding: .utf8)
print("monsters:", ids.count, "lines:", lines.count)
