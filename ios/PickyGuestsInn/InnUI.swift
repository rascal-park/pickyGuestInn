import CoreText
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

    /// Every screen's text. The font's dots land on whole pixels at 12, 16, 20 and 24 pt, so a size up to 1 pt above a step takes the step.
    static func ui(_ size: CGFloat, bold: Bool = false) -> Font { font(step(size), bold: bold) }
    static func step(_ size: CGFloat) -> CGFloat {
        let down = (size / 4).rounded(.down) * 4
        return size >= 12 && size - down <= 1 ? down : size
    }

    /// For labels drawn inside the battle scene.
    static var labelName: String { names.bold ?? names.regular ?? "AvenirNext-Heavy" }

}

// MARK: - Pixel art views

enum PixelArt {
    /// Points per art pixel for UI pieces.
    static let unit: CGFloat = 1.5

    /// "ui_card_pink@hunter" = that picture with its metal in the colour of 사냥꾼.
    static func cgImage(_ name: String) -> CGImage? {
        guard let at = name.firstIndex(of: "@") else { return InnArt.image(name)?.cgImage }
        return GuestTone.painted(String(name[..<at]), String(name[name.index(after: at)...]))
    }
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
            .onChange(of: configuration.isPressed) { down in if down { InnSound.play("tap", volume: 0.6) } }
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
