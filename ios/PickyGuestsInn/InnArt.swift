import Foundation
import UIKit
import SpriteKit

enum InnArt {
    private static var images: [String: UIImage] = [:]
    private static var textures: [String: SKTexture] = [:]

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

    /// Guest illustration by battle id ("hunter", "innkeeper", ...).
    static func portrait(_ id: String) -> UIImage? { image("p_" + id) }
}
