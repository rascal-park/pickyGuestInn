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
        if let loose = guest.looseArt {
            guard (0..<4).contains(index),
                  let source = image("\(guest.rawValue)_\(loose.action)_0\(index + 1)")?.cgImage,
                  let cel = render(source, height: guest.logicalHeight, visible: loose.visible,
                                   foot: CGPoint(x: loose.footX, y: loose.footY)) else { return nil }
            guests[key] = cel
            return cel
        }
        guard let sequence = frames[guest.rawValue], sequence.indices.contains(index),
              let source = image(guest.rawValue)?.cgImage else { return nil }
        let frame = sequence[index], c = frame.crop
        guard c.count == 4, let original = source.cropping(to: CGRect(x: c[0], y: c[1], width: c[2], height: c[3])) else { return nil }
        let scale = guest.logicalHeight / Double(sequence[0].crop[3])
        guard let texture = sample(original, scale: scale) else { return nil }
        let width = Int(texture.size().width), height = Int(texture.size().height)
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

    /// Guest illustration: the original six use "<id>-portrait", newer guests "<id>_portrait_01".
    static func portrait(_ guest: Guest) -> UIImage? {
        image(guest.rawValue + "-portrait") ?? image(guest.rawValue + "_portrait_01")
    }

    /// One monster frame (e.g. "slime_idle_01") scaled like the guests, feet at the bottom.
    static func foe(_ kind: EnemyKind, _ name: String) -> Cel? {
        if let cel = guests[name] { return cel }
        let art = kind.art
        guard let source = image(name)?.cgImage,
              let cel = render(source, height: art.height, visible: art.visible, foot: CGPoint(x: 256, y: 465)) else { return nil }
        guests[name] = cel
        return cel
    }

    /// Small battle effect or icon at half size (128px art becomes 64 points).
    static func icon(_ name: String) -> SKTexture? { texture(name) }

    /// Crops a frame down to the feet, scales it so `visible` source pixels become `height` logical pixels.
    private static func render(_ source: CGImage, height logical: Double, visible: Double, foot: CGPoint) -> Cel? {
        let footY = min(source.height, Int(foot.y))
        guard footY > 0, let original = source.cropping(to: CGRect(x: 0, y: 0, width: source.width, height: footY)) else { return nil }
        let scale = logical / visible
        guard let texture = sample(original, scale: scale) else { return nil }
        let anchor = CGFloat((Double(foot.x) * scale).rounded() * 2)
        return Cel(texture: texture, size: texture.size(), anchor: anchor, effect: nil)
    }

    /// Two samples per logical pixel retain the eyes and face at the agreed sprite size.
    private static func sample(_ original: CGImage, scale: Double) -> SKTexture? {
        let width = max(1, Int((Double(original.width) * scale).rounded())) * 2
        let height = max(1, Int((Double(original.height) * scale).rounded())) * 2
        guard let context = CGContext(data: nil, width: width, height: height, bitsPerComponent: 8,
                                      bytesPerRow: 0, space: CGColorSpaceCreateDeviceRGB(),
                                      bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else { return nil }
        context.interpolationQuality = .high
        context.draw(original, in: CGRect(x: 0, y: 0, width: width, height: height))
        guard let bitmap = context.makeImage() else { return nil }
        let texture = SKTexture(cgImage: bitmap)
        texture.filteringMode = .nearest
        return texture
    }
}

extension Guest {
    /// Newer guests ship one PNG per pose (idle, ready, action, recover) instead of a sheet.
    /// Values from assets/_archive/guests/guest-art.json (foot point and idle visible height in source pixels).
    var looseArt: (action: String, footX: Double, footY: Double, visible: Double)? {
        switch self {
        case .hunt, .guide, .giant, .bard, .dragon, .rabbit: return nil
        case .swordsman: return ("thrust", 360, 589, 519)
        case .witch: return ("cast", 313, 616, 586)
        case .tailor: return ("measure", 315, 612, 560)
        case .ferryman: return ("row", 353, 589, 521)
        case .courier: return ("deliver", 328, 588, 553)
        case .potter: return ("inspect", 315, 613, 563)
        case .librarian: return ("read", 328, 589, 546)
        case .bathkeeper: return ("pour", 328, 589, 543)
        case .cook: return ("stir", 328, 589, 531)
        case .clockmaker: return ("wind", 328, 589, 539)
        }
    }
}

enum FoeAction { case idle, attack, hit, down }

extension EnemyKind {
    /// From assets/production/battle/battle-art.json: logical height, idle visible height (px), hover (logical).
    var art: (height: Double, visible: Double, hover: Double) {
        switch self {
        case .slime: return (28, 272, 0)
        case .imp: return (34, 320, 0)
        case .moth: return (32, 224, 20)
        }
    }

    func frames(_ action: FoeAction) -> [String] {
        let names: [String]
        switch (self, action) {
        case (.moth, .idle): names = ["fly_01", "fly_02", "fly_03", "fly_04"]
        case (_, .idle): names = ["idle_01", "idle_02"]
        case (_, .attack): names = ["attack_01", "attack_02", "attack_03"]
        case (_, .hit): names = ["hit_01"]
        case (_, .down): names = ["down_01", "down_02"]
        }
        return names.map { rawValue + "_" + $0 }
    }
}
