// 사용: swift tools/art/slice_sheets.swift
// 모션 시트(가로 일렬)를 컷별 PNG로 자르고 Frames.json + 검수 리포트를 만든다.
import Foundation
import CoreGraphics
import ImageIO
import UniformTypeIdentifiers

let root = FileManager.default.currentDirectoryPath
let out = "\(root)/assets"
let motions = ["idle","walk","attack","hit","down","win"]

struct Char { let id: String; let dir: String; let prefix: String; let cellW: Int? }  // cellW nil = 시트 높이(정사각 칸)
let chars: [Char] = [
  Char(id:"innkeeper",     dir:"assets/characters/innkeeper/sheets", prefix:"", cellW:nil),
  Char(id:"hunter",        dir:"assets/characters/hunter/sheets",    prefix:"", cellW:nil),
  Char(id:"tailor",        dir:"assets/characters/tailor/sheets",    prefix:"", cellW:nil),
  Char(id:"witch",         dir:"assets/characters/witch/sheets",     prefix:"", cellW:nil),
  Char(id:"rabbit", dir:"assets/characters/rabbit/sheets", prefix:"", cellW:512),
  Char(id:"dragon", dir:"assets/characters/dragon/sheets", prefix:"", cellW:512),
  Char(id:"bathkeeper", dir:"assets/characters/bathkeeper/sheets", prefix:"", cellW:512),
  Char(id:"giant", dir:"assets/characters/giant/sheets", prefix:"", cellW:512),
  Char(id:"guide", dir:"assets/characters/guide/sheets", prefix:"", cellW:512),
  Char(id:"cook", dir:"assets/characters/cook/sheets", prefix:"", cellW:512),
  Char(id:"bard", dir:"assets/characters/bard/sheets", prefix:"", cellW:512),
  Char(id:"clockmaker", dir:"assets/characters/clockmaker/sheets", prefix:"", cellW:512),
  Char(id:"librarian", dir:"assets/characters/librarian/sheets", prefix:"", cellW:512),
  Char(id:"swordsman", dir:"assets/characters/swordsman/sheets", prefix:"", cellW:512),
  Char(id:"potter", dir:"assets/characters/potter/sheets", prefix:"", cellW:512),
  Char(id:"courier", dir:"assets/characters/courier/sheets", prefix:"", cellW:512),
  Char(id:"ferryman", dir:"assets/characters/ferryman/sheets", prefix:"", cellW:512),
  Char(id:"slime",         dir:"assets/monsters/slime/sheets",         prefix:"", cellW:512),
  Char(id:"slime_warrior", dir:"assets/monsters/slime_warrior/sheets", prefix:"", cellW:512),
  Char(id:"slime_mage",    dir:"assets/monsters/slime_mage/sheets",    prefix:"", cellW:512),
  Char(id:"slime_king",    dir:"assets/monsters/slime_king/sheets",    prefix:"", cellW:512),
]
let newGuests = ["rabbit", "dragon", "bathkeeper", "giant", "guide", "cook", "bard", "clockmaker", "librarian", "swordsman", "potter", "courier", "ferryman"]
func unitDir(_ id: String) -> String { (["innkeeper","hunter","tailor","witch"]+newGuests).contains(id) ? "characters/\(id)" : "monsters/\(id)" }

func load(_ p: String) -> CGImage? {
  guard let s = CGImageSourceCreateWithURL(URL(fileURLWithPath:p) as CFURL, nil) else { return nil }
  return CGImageSourceCreateImageAtIndex(s, 0, nil)
}
func rgba(_ img: CGImage) -> [UInt8] {
  let w = img.width, h = img.height
  var d = [UInt8](repeating:0, count:w*h*4)
  let ctx = CGContext(data:&d, width:w, height:h, bitsPerComponent:8, bytesPerRow:w*4,
    space:CGColorSpaceCreateDeviceRGB(), bitmapInfo:CGImageAlphaInfo.premultipliedLast.rawValue)!
  ctx.draw(img, in:CGRect(x:0,y:0,width:w,height:h)); return d
}
func save(_ img: CGImage, _ path: String) {
  let d = CGImageDestinationCreateWithURL(URL(fileURLWithPath:path) as CFURL, UTType.png.identifier as CFString, 1, nil)!
  CGImageDestinationAddImage(d, img, nil); CGImageDestinationFinalize(d)
}

var report: [String] = []
var manifest: [String: Any] = [:]
let A: UInt8 = 12  // 이 값 이하 알파는 배경 잔여물로 본다

for c in chars {
  struct F { var motion: String; var idx: Int; var img: CGImage; var bb: CGRect }
  var frames: [F] = []
  var counts: [String: Int] = [:]
  for m in motions {
    let p = "\(root)/\(c.dir)/\(c.prefix)\(m).png"
    guard let img = load(p) else { continue }
    let cw = c.cellW ?? img.height
    let n = max(1, Int((Double(img.width)/Double(cw)).rounded()))
    let px = rgba(img), W = img.width
    // 칸 경계가 정확히 나눠지지 않는 시트(예: 2172/3)는 균등 분할
    let cellW = img.width / n
    counts[m] = n
    for i in 0..<n {
      let x0 = i*cellW
      var minX = Int.max, maxX = -1, minY = Int.max, maxY = -1
      var edgeL = false, edgeR = false, faint = 0
      for y in 0..<img.height { for x in x0..<(x0+cellW) {
        let a = px[(y*W+x)*4+3]
        if a > 0 && a <= A { faint += 1 }
        if a > A {
          minX = min(minX,x-x0); maxX = max(maxX,x-x0); minY = min(minY,y); maxY = max(maxY,y)
          if x-x0 == 0 { edgeL = true }; if x-x0 == cellW-1 { edgeR = true }
        } } }
      guard maxX >= 0, let crop = img.cropping(to: CGRect(x:x0,y:0,width:cellW,height:img.height)) else {
        report.append("⚠️ \(c.id) \(m)[\(i)] 빈 칸"); continue }
      if edgeL || edgeR { report.append("⚠️ \(c.id) \(m)[\(i)] 칸 경계에 픽셀 걸림(\(edgeL ? "왼":"")\(edgeR ? "오":""))") }
      if faint > 200 { report.append("ℹ️ \(c.id) \(m)[\(i)] 반투명 잔여 픽셀 \(faint)개") }
      frames.append(F(motion:m, idx:i, img:crop, bb:CGRect(x:minX,y:minY,width:maxX-minX+1,height:maxY-minY+1)))
    }
  }
  guard !frames.isEmpty else { report.append("❌ \(c.id) 시트 없음"); continue }
  // 캐릭터별 공통 크롭 영역(모든 컷 합집합) → 컷 크기 통일, 위치는 원본 유지
  var u = frames[0].bb
  for f in frames { u = u.union(f.bb) }
  let pad: CGFloat = 4
  let cx = max(0, u.minX-pad), cy = max(0, u.minY-pad)
  let cwid = min(CGFloat(frames[0].img.width)-cx, u.width+pad*2), chei = min(CGFloat(frames[0].img.height)-cy, u.height+pad*2)
  let dir = "\(out)/\(unitDir(c.id))/cuts"; try? FileManager.default.createDirectory(atPath:dir, withIntermediateDirectories:true)
  // 바닥선 = idle 첫 컷 발끝
  let idleBottom = frames.first{ $0.motion=="idle" }.map{ $0.bb.maxY } ?? u.maxY
  var motionInfo: [String: Any] = [:]
  var fileList: [String: [String]] = [:]
  for f in frames {
    guard let o = f.img.cropping(to: CGRect(x:cx,y:cy,width:cwid,height:chei)) else { continue }
    let name = "\(f.motion)_\(f.idx).png"
    save(o, "\(dir)/\(name)")
    fileList[f.motion, default: []].append(name)
  }
  for (m,n) in counts { motionInfo[m] = ["frames": fileList[m] ?? [], "count": n] }
  let anchorY = (idleBottom - cy) / chei   // 0=위, 1=아래
  manifest[c.id] = ["frameSize":[Int(cwid), Int(chei)],
    "anchor":["x":0.5, "yFromTop": (anchorY*1000).rounded()/1000],
    "facing":"right", "motions": motionInfo]
  // 바닥선 편차 리포트(idle/walk만)
  for f in frames where f.motion=="idle"||f.motion=="walk" {
    let d = abs(f.bb.maxY-idleBottom)
    if d > 6 { report.append("⚠️ \(c.id) \(f.motion)[\(f.idx)] 바닥선이 idle보다 \(Int(d))px 어긋남") }
  }
  let idleBB = frames.first{ $0.motion=="idle" }?.bb ?? u
  report.append("✅ \(c.id): 컷 \(frames.count)개, 컷 크기 \(Int(cwid))x\(Int(chei)), idle 키 \(Int(idleBB.height))px, 바닥선 Y\(Int(idleBB.maxY)+1)")
}
let data = try! JSONSerialization.data(withJSONObject: manifest, options:[.prettyPrinted,.sortedKeys])
for (id, v) in manifest {
  let d = try! JSONSerialization.data(withJSONObject: v, options:[.prettyPrinted,.sortedKeys])
  try! d.write(to: URL(fileURLWithPath:"\(out)/\(unitDir(id))/frames.json"))
}
let rep = report.joined(separator:"\n")
try! rep.write(toFile:"\(out)/slice_report.txt", atomically:true, encoding:.utf8)
print(rep)
