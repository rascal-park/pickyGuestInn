import CoreText
import SpriteKit
import SwiftUI
import UIKit

// MARK: - Palette

let innCream = Color(red: 0.98, green: 0.92, blue: 0.78)
let innPaper = Color(red: 0.95, green: 0.87, blue: 0.70)
let innInk = Color(red: 0.30, green: 0.18, blue: 0.11)
let innRedInk = Color(red: 0.62, green: 0.16, blue: 0.13)
let innNight = Color(red: 0.06, green: 0.06, blue: 0.13)
let innWood = Color(red: 0.16, green: 0.09, blue: 0.06)

// MARK: - Font

/// Uses a pixel font dropped into the Art folder (any .ttf/.otf), otherwise the rounded system font.
enum InnFont {
    private static let names: (regular: String?, bold: String?) = {
        guard let folder = Bundle.main.resourceURL?.appendingPathComponent("Art"),
              let files = try? FileManager.default.contentsOfDirectory(at: folder, includingPropertiesForKeys: nil) else {
            return (nil, nil)
        }
        var regular: String?
        var bold: String?
        for url in files where ["ttf", "otf"].contains(url.pathExtension.lowercased()) {
            CTFontManagerRegisterFontsForURL(url as CFURL, .process, nil)
            guard let descriptors = CTFontManagerCreateFontDescriptorsFromURL(url as CFURL) as? [CTFontDescriptor] else { continue }
            for descriptor in descriptors {
                guard let name = CTFontDescriptorCopyAttribute(descriptor, kCTFontNameAttribute) as? String else { continue }
                if name.lowercased().contains("bold") {
                    bold = bold ?? name
                } else {
                    regular = regular ?? name
                }
            }
        }
        return (regular, bold)
    }()

    static func font(_ size: CGFloat, bold: Bool = false) -> Font {
        if let name = bold ? (names.bold ?? names.regular) : names.regular {
            return .custom(name, fixedSize: size)
        }
        return .system(size: size, weight: bold ? .bold : .medium, design: .rounded)
    }

    /// Font name for SpriteKit labels.
    static func spriteName(bold: Bool) -> String {
        (bold ? (names.bold ?? names.regular) : names.regular) ?? (bold ? "AvenirNext-Heavy" : "AvenirNext-DemiBold")
    }
}

// MARK: - Pixel art views

enum PixelArt {
    /// Points per art pixel for UI pieces.
    static let unit: CGFloat = 1.5

    static func cgImage(_ name: String) -> CGImage? { InnArt.image(name)?.cgImage }
}

/// One art file drawn with hard pixel edges, `unit` points per pixel.
struct PixelImage: View {
    let name: String
    var unit: CGFloat = PixelArt.unit

    var body: some View {
        if let image = PixelArt.cgImage(name) {
            Image(decorative: image, scale: 1)
                .interpolation(.none)
                .resizable()
                .frame(width: CGFloat(image.width) * unit, height: CGFloat(image.height) * unit)
        }
    }
}

/// A stretchable frame: the outer `inset` art pixels keep their size, the middle stretches.
struct NineSlice: View {
    let name: String
    var inset: CGFloat = 8
    var unit: CGFloat = PixelArt.unit

    var body: some View {
        if let cg = PixelArt.cgImage(name) {
            let edge = inset * unit
            Image(uiImage: UIImage(cgImage: cg, scale: 1 / unit, orientation: .up))
                .interpolation(.none)
                .resizable(capInsets: EdgeInsets(top: edge, leading: edge, bottom: edge, trailing: edge), resizingMode: .stretch)
        } else {
            Rectangle().fill(innWood)
        }
    }
}

/// Wooden sign button from the UI sheet (normal, pressed and disabled art).
struct WoodButtonStyle: ButtonStyle {
    var large = false

    func makeBody(configuration: Configuration) -> some View {
        WoodButton(configuration: configuration, large: large)
    }
}

private struct WoodButton: View {
    let configuration: ButtonStyleConfiguration
    let large: Bool
    @Environment(\.isEnabled) private var enabled

    var body: some View {
        let base = large ? "ui_btn_large" : "ui_btn_small"
        let art = !enabled ? base + "_off" : configuration.isPressed ? base + "_down" : base
        configuration.label
            .font(InnFont.font(large ? 17 : 13, bold: true))
            .foregroundStyle(enabled ? innCream : innCream.opacity(0.5))
            .shadow(color: .black.opacity(0.75), radius: 0, x: 1, y: 1)
            .lineLimit(1)
            .minimumScaleFactor(0.7)
            .padding(.horizontal, large ? 18 : 10)
            .frame(maxWidth: .infinity, minHeight: large ? 50 : 38)
            .offset(y: configuration.isPressed ? 2 : 0)
            .background(NineSlice(name: art, inset: large ? 8 : 7))
            .contentShape(Rectangle())
    }
}

/// Paper with a hand-drawn ink border and a hard shadow.
struct PaperPanel: ViewModifier {
    var padding: CGFloat = 12

    func body(content: Content) -> some View {
        content
            .padding(padding)
            .background(innPaper)
            .overlay(Rectangle().strokeBorder(innInk.opacity(0.9), lineWidth: 3))
            .overlay(Rectangle().inset(by: 6).strokeBorder(innInk.opacity(0.22), lineWidth: 1))
            .compositingGroup()
            .shadow(color: .black.opacity(0.55), radius: 0, x: 4, y: 5)
    }
}

extension View {
    func paper(padding: CGFloat = 12) -> some View { modifier(PaperPanel(padding: padding)) }

    /// Light text that stays readable over the night yard.
    func nightText(_ size: CGFloat, bold: Bool = false) -> some View {
        font(InnFont.font(size, bold: bold))
            .foregroundStyle(innCream)
            .shadow(color: .black.opacity(0.85), radius: 0, x: 1, y: 1)
    }

    func inkText(_ size: CGFloat, bold: Bool = false, color: Color = innInk) -> some View {
        font(InnFont.font(size, bold: bold)).foregroundStyle(color)
    }
}

/// A guest's sprite (pose 0 to 3) at a given height in points.
struct GuestSprite: View {
    let guest: Guest
    var pose = 0
    var height: CGFloat
    var silhouette = false

    var body: some View {
        if let cel = InnArt.cel(guest, pose) ?? InnArt.cel(guest, 0), let cg = cel.texture.cgImage() as CGImage? {
            let scale = height / cel.size.height
            let picture = Image(decorative: cg, scale: 1).interpolation(.none).resizable()
            Group {
                if silhouette {
                    picture.renderingMode(.template).foregroundStyle(innInk.opacity(0.32))
                } else {
                    picture
                }
            }
            .frame(width: cel.size.width * scale, height: height)
        }
    }
}

/// A monster frame at a given height in points (the art has room above the monster).
struct FoeSprite: View {
    let kind: EnemyKind
    var art: String?
    var height: CGFloat
    var silhouette = false

    var body: some View {
        if let cel = InnArt.foe(kind, art ?? kind.frames(.idle)[0]), let cg = cel.texture.cgImage() as CGImage? {
            let scale = height / cel.size.height
            let picture = Image(decorative: cg, scale: 1).interpolation(.none).resizable()
            Group {
                if silhouette {
                    picture.renderingMode(.template).foregroundStyle(innInk.opacity(0.32))
                } else {
                    picture
                }
            }
            .frame(width: cel.size.width * scale, height: height)
        }
    }
}

/// The guest illustration as a taped photo.
struct GuestPhoto: View {
    let guest: Guest
    var width: CGFloat
    var height: CGFloat
    var tilt: Double = -2

    var body: some View {
        ZStack(alignment: .top) {
            Group {
                if let picture = InnArt.portrait(guest) {
                    Image(uiImage: picture)
                        .resizable()
                        .interpolation(.high)
                        .scaledToFill()
                } else {
                    innWood
                }
            }
            .frame(width: width, height: height, alignment: .top)
            .clipped()
            .padding(4)
            .background(Color(red: 0.99, green: 0.96, blue: 0.88))
            .shadow(color: .black.opacity(0.3), radius: 0, x: 2, y: 3)
            PixelImage(name: "ui_tape", unit: max(1, width / 60))
                .offset(y: -6)
        }
        .rotationEffect(.degrees(tilt))
    }
}

/// Red ink stamp with a short word.
struct InkStamp: View {
    let text: String
    var unit: CGFloat = 1.2

    var body: some View {
        ZStack {
            PixelImage(name: "ui_stamp", unit: unit)
            Text(text).inkText(11 * unit, bold: true, color: innRedInk)
        }
        .rotationEffect(.degrees(-8))
        .opacity(0.9)
    }
}

/// Pixel health bar: dark case, colour fill.
struct PixelBar: View {
    let fraction: Double
    var color: Color = Color(red: 0.45, green: 0.78, blue: 0.36)
    var width: CGFloat = 60
    var height: CGFloat = 6

    var body: some View {
        ZStack(alignment: .leading) {
            Rectangle().fill(Color.black.opacity(0.65))
            Rectangle().fill(color).frame(width: max(0, (width - 2) * CGFloat(min(1, max(0, fraction)))), height: height - 2)
                .padding(.leading, 1)
        }
        .frame(width: width, height: height)
    }
}

// MARK: - Records kept between runs

/// Who the inn has met and seen off, and which monsters were seen. Kept on the device.
enum InnRecord {
    private static let store = UserDefaults.standard
    private static let metKey = "inn.record.met"
    private static let farewellKey = "inn.record.farewell"
    private static let seenKey = "inn.record.seen"
    /// Test bed: every guest and monster shows as found, and every guest as seen off. Set to false before release.
    static let revealAll = true

    static var met: Set<Guest> {
        if revealAll { return Set(Guest.allCases) }
        return Set((store.stringArray(forKey: metKey) ?? []).compactMap(Guest.init(rawValue:)))
    }

    static var farewelled: Set<Guest> {
        if revealAll { return Set(Guest.allCases) }
        return Set((store.stringArray(forKey: farewellKey) ?? []).compactMap(Guest.init(rawValue:)))
    }

    static var seen: Set<EnemyKind> {
        if revealAll { return Set(EnemyKind.allCases) }
        return Set((store.stringArray(forKey: seenKey) ?? []).compactMap(EnemyKind.init(rawValue:)))
    }

    /// Guests seen off, the most recent first.
    static var recentFarewells: [Guest] {
        if revealAll { return Guest.allCases }
        return (store.stringArray(forKey: farewellKey) ?? []).compactMap(Guest.init(rawValue:)).reversed()
    }

    static func meet(_ guest: Guest) { add(guest.rawValue, to: metKey) }

    static func farewell(_ guest: Guest) {
        add(guest.rawValue, to: metKey)
        var list = (store.stringArray(forKey: farewellKey) ?? []).filter { $0 != guest.rawValue }
        list.append(guest.rawValue)
        store.set(list, forKey: farewellKey)
    }

    static func see(_ kinds: [EnemyKind]) {
        for kind in Set(kinds) { add(kind.rawValue, to: seenKey) }
    }

    private static func add(_ value: String, to key: String) {
        var list = store.stringArray(forKey: key) ?? []
        guard !list.contains(value) else { return }
        list.append(value)
        store.set(list, forKey: key)
    }
}
