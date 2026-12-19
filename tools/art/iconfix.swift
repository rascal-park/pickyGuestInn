// usage: swiftc -O iconfix.swift -o /tmp/iconfix && /tmp/iconfix assets/production/icon3
// Fixes leftover brown iris pixels, rebuilds 1024 master (8x nearest, opaque RGB) and 60px check.
import Foundation
import CoreGraphics
import ImageIO
import UniformTypeIdentifiers
let dir = CommandLine.arguments[1]
func loadRaw(_ p: String) -> (Int, Int, [UInt8]) {
    let s = CGImageSourceCreateWithURL(URL(fileURLWithPath: p) as CFURL, nil)!
    let im = CGImageSourceCreateImageAtIndex(s, 0, nil)!
    var raw = [UInt8](repeating: 0, count: im.width * im.height * 4)
    let c = CGContext(data: &raw, width: im.width, height: im.height, bitsPerComponent: 8, bytesPerRow: im.width * 4, space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
    c.draw(im, in: CGRect(x: 0, y: 0, width: im.width, height: im.height)); return (im.width, im.height, raw)
}
func write(_ raw: inout [UInt8], _ w: Int, _ h: Int, _ p: String, opaque: Bool) {
    let c = CGContext(data: &raw, width: w, height: h, bitsPerComponent: 8, bytesPerRow: w * 4, space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: (opaque ? CGImageAlphaInfo.noneSkipLast : CGImageAlphaInfo.premultipliedLast).rawValue)!
    let o = CGImageDestinationCreateWithURL(URL(fileURLWithPath: p) as CFURL, UTType.png.identifier as CFString, 1, nil)!
    CGImageDestinationAddImage(o, c.makeImage()!, nil); CGImageDestinationFinalize(o)
}
var (w, h, raw) = loadRaw(dir + "/icon_native_128.png")
for (x, y) in [(74, 83), (77, 83)] { let i = (y * w + x) * 4; print("before", raw[i], raw[i+1], raw[i+2]); raw[i] = 0x16; raw[i+1] = 0x48; raw[i+2] = 0x3C; raw[i+3] = 255 }
write(&raw, w, h, dir + "/icon_native_128.png", opaque: false)
for i in 0..<(w * h) where raw[i*4+3] != 255 { print("non-opaque pixel", i); raw[i*4] = 0; raw[i*4+1] = 0; raw[i*4+2] = 0; raw[i*4+3] = 255 }
func up(_ f: Int) -> [UInt8] {
    var o = [UInt8](repeating: 255, count: w * f * h * f * 4)
    for y in 0..<(h * f) { for x in 0..<(w * f) { let s = ((y / f) * w + x / f) * 4, d = (y * w * f + x) * 4; o[d] = raw[s]; o[d+1] = raw[s+1]; o[d+2] = raw[s+2] } }
    return o
}
var m = up(8); write(&m, w * 8, h * 8, dir + "/icon_master_1024.png", opaque: true)
// 60px preview: area average of the 1024 master
var small = [UInt8](repeating: 255, count: 60 * 60 * 4)
let s = CGContext(data: &small, width: 60, height: 60, bitsPerComponent: 8, bytesPerRow: 240, space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue)!
s.interpolationQuality = .high
let big = CGContext(data: &m, width: 1024, height: 1024, bitsPerComponent: 8, bytesPerRow: 4096, space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue)!.makeImage()!
s.draw(big, in: CGRect(x: 0, y: 0, width: 60, height: 60))
write(&small, 60, 60, dir + "/check60.png", opaque: true)
