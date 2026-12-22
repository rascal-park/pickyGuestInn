import Foundation
import UIKit
import SpriteKit

enum InnArt {
    private static var images: [String: UIImage] = [:]
    private static var textures: [String: SKTexture] = [:]

    static func image(_ name: String) -> UIImage? {
        if let image = images[name] { return image }
        guard let url = Bundle.main.url(forResource: name, withExtension: "png", subdirectory: "Art") ?? Bundle.main.url(forResource: name, withExtension: "jpg", subdirectory: "Art"),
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

    /// Standing guest cut to the body: the cuts have room around them for the attacks.
    static func guest(_ id: String, _ n: Int = 0) -> UIImage? {
        let name = "b_\(id)_idle_\(n)", key = name + "_body"
        if let image = images[key] { return image }
        guard let whole = image(name) else { return nil }
        guard let box = GuestArt.table[id]?.box, let cut = whole.cgImage?.cropping(to: box) else { return whole }
        images[key] = UIImage(cgImage: cut)
        return images[key]
    }

    /// Guest illustration by battle id ("hunter", "innkeeper", ...).
    static func portrait(_ id: String) -> UIImage? { image("p_" + id) }
}
