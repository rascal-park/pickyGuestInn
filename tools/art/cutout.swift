// 원화에서 인물만 오려 낸다 (macOS Vision). 쓰는 법: swiftc -O tools/art/cutout.swift -o /tmp/cutout && /tmp/cutout 입력.png 출력.png [입력 출력 ...]
import AppKit
import CoreImage
import Vision
let a = Array(CommandLine.arguments.dropFirst()), ctx = CIContext()
for i in stride(from: 0, to: a.count - 1, by: 2) {
    let url = URL(fileURLWithPath: a[i]), h = VNImageRequestHandler(url: url), r = VNGenerateForegroundInstanceMaskRequest()
    do {
        try h.perform([r])
        guard let o = r.results?.first else { print("no subject", a[i]); continue }
        // the figure is the instance that covers the middle of the picture
        let buf = try o.generateMaskedImage(ofInstances: o.allInstances, from: h, croppedToInstancesExtent: false)
        try ctx.writePNGRepresentation(of: CIImage(cvPixelBuffer: buf), to: URL(fileURLWithPath: a[i + 1]), format: .RGBA8, colorSpace: CGColorSpace(name: CGColorSpace.sRGB)!)
        print(a[i], o.allInstances.count)
    } catch { print("fail", a[i], error.localizedDescription) }
}
