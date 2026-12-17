import Foundation
import UIKit
import SpriteKit

enum InnArt {
    private struct Frame: Decodable {
        let crop: [Int]
        let anchor: Int
        let point: [Int]?
    }

    struct Cel {
        let texture: SKTexture
        let size: CGSize
        let anchor: CGFloat
        let effect: CGPoint?
    }

    private static var images: [String: UIImage] = [:]
    private static var textures: [String: SKTexture] = [:]
    private static var guests: [String: Cel] = [:]
    private static let frames: [String: [Frame]] = {
        guard let url = Bundle.main.url(forResource: "Frames", withExtension: "json"),
              let data = try? Data(contentsOf: url),
              let decoded = try? JSONDecoder().decode([String: [Frame]].self, from: data) else { return [:] }
        return decoded
    }()

    static func image(_ name: String) -> UIImage? {
        if let image = images[name] { return image }
        guard let url = Bundle.main.url(forResource: name, withExtension: "png", subdirectory: "Art"),
              let image = UIImage(contentsOfFile: url.path) else { return nil }
        images[name] = image
        return image
    }

    static func texture(_ name: String, crop: CGRect? = nil) -> SKTexture? {
        let key = name + (crop.map { "\($0)" } ?? "")
        if let texture = textures[key] { return texture }
        guard let original = image(name)?.cgImage else { return nil }
        guard let bitmap = crop.map({ original.cropping(to: $0) }) ?? original else { return nil }
        let texture = SKTexture(cgImage: bitmap)
        texture.filteringMode = .nearest
        textures[key] = texture
        return texture
    }

    static func cel(_ guest: Guest, _ index: Int) -> Cel? {
        let key = guest.rawValue + "-\(index)"
        if let cel = guests[key] { return cel }
        guard let sequence = frames[guest.rawValue], sequence.indices.contains(index),
              let source = image(guest.rawValue)?.cgImage else { return nil }
        let frame = sequence[index], c = frame.crop
        guard c.count == 4, let original = source.cropping(to: CGRect(x: c[0], y: c[1], width: c[2], height: c[3])) else { return nil }
        let scale = guest.logicalHeight / Double(sequence[0].crop[3])
        let logicalWidth = max(1, Int((Double(c[2]) * scale).rounded()))
        let logicalHeight = max(1, Int((Double(c[3]) * scale).rounded()))
        // Two samples per logical pixel retain the eyes and face at the agreed sprite size.
        let width = logicalWidth * 2, height = logicalHeight * 2
        guard let context = CGContext(data: nil, width: width, height: height, bitsPerComponent: 8,
                                      bytesPerRow: 0, space: CGColorSpaceCreateDeviceRGB(),
                                      bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else { return nil }
        context.interpolationQuality = .high
        context.draw(original, in: CGRect(x: 0, y: 0, width: width, height: height))
        guard let bitmap = context.makeImage() else { return nil }
        let texture = SKTexture(cgImage: bitmap)
        texture.filteringMode = .nearest
        let anchor = CGFloat((Double(frame.anchor) * scale).rounded() * 2)
        let effect = frame.point.flatMap { p -> CGPoint? in
            guard p.count == 2 else { return nil }
            return CGPoint(x: CGFloat(p[0]) / CGFloat(c[2]) * CGFloat(width) - anchor,
                           y: CGFloat(height) - CGFloat(p[1]) / CGFloat(c[3]) * CGFloat(height))
        }
        let cel = Cel(texture: texture, size: CGSize(width: width, height: height), anchor: anchor, effect: effect)
        guests[key] = cel
        return cel
    }
}
