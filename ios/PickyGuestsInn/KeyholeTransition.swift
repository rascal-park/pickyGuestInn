import SwiftUI
import UIKit

/// A tap on a room card: which door art, where it sits on screen, and what to do once the screen is black.
struct DoorDiveRequest: Identifiable {
    let id = UUID()
    let asset: String
    /// The door picture's frame in screen (global) points.
    let rect: CGRect
    let action: () -> Void
}

/// Door -> room, the same move as title -> game: the camera dives into the tapped door's keyhole, the view breaks into
/// pixels and goes black, the room is switched in, then the black lifts. About 1.5 s; input is blocked throughout.
/// Reduce Motion: a 0.2 s fade to black and back.
struct DoorDive: View {
    let request: DoorDiveRequest
    let finished: () -> Void

    @State private var start = Date()
    @State private var frames: [CGImage] = []
    @State private var acted = false
    @State private var over = false

    private static let reduce = UIAccessibility.isReduceMotionEnabled
    private static let zoomTime = reduce ? 0.0 : 0.7
    private static let pixelTime = reduce ? 0.0 : 0.4
    private static let blackTime = reduce ? 0.2 : 0.12
    private static let revealTime = reduce ? 0.2 : 0.35
    private static let zoom: CGFloat = 18
    private static let pixelWidths = [96, 60, 36, 22]

    /// The keyhole or handle of each door picture, in its own dots from the top left.
    private static let holes: [String: CGPoint] = [
        "door_slime": CGPoint(x: 133, y: 132), "door_graveyard": CGPoint(x: 138, y: 127), "door_antNest": CGPoint(x: 158, y: 123), "door_wolfDen": CGPoint(x: 141, y: 127),
        "door_mushroom": CGPoint(x: 131, y: 146), "door_plains": CGPoint(x: 138, y: 127), "door_mountain": CGPoint(x: 135, y: 146), "door_dock": CGPoint(x: 135, y: 127),
        "door_clocktower": CGPoint(x: 131, y: 138), "door_abyss": CGPoint(x: 94, y: 112), "door_frost": CGPoint(x: 131, y: 146), "door_theater": CGPoint(x: 92, y: 148),
        "door_library": CGPoint(x: 112, y: 127), "door_rooms": CGPoint(x: 109, y: 114), "door_dawn": CGPoint(x: 98, y: 141), "door_rest": CGPoint(x: 145, y: 123), "door_mystery": CGPoint(x: 114, y: 108),
    ]

    private var hole: CGPoint {
        guard let art = InnDoor.still(request.asset), let p = Self.holes[request.asset] else { return CGPoint(x: 0.5, y: 0.5) }
        return CGPoint(x: p.x / CGFloat(art.width), y: p.y / CGFloat(art.height))
    }

    /// The part of the door that fills the screen at the end of the dive, with fewer and fewer pixels.
    private func makeFrames(_ art: CGImage, screen: CGSize) -> [CGImage] {
        let pointsPerPixel = request.rect.width * Self.zoom / CGFloat(art.width)
        let cw = screen.width / pointsPerPixel, ch = screen.height / pointsPerPixel
        let rect = CGRect(x: hole.x * CGFloat(art.width) - cw / 2, y: hole.y * CGFloat(art.height) - ch / 2, width: cw, height: ch).integral
        guard let crop = art.cropping(to: rect) else { return [] }
        let aspect = screen.width / max(1, screen.height)
        return Self.pixelWidths.compactMap { w in
            let h = max(1, Int(CGFloat(w) / aspect))
            guard let ctx = CGContext(data: nil, width: w, height: h, bitsPerComponent: 8, bytesPerRow: 0,
                                      space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else { return nil }
            ctx.interpolationQuality = .medium
            ctx.draw(crop, in: CGRect(x: 0, y: 0, width: w, height: h))
            return ctx.makeImage()
        }
    }

    var body: some View {
        GeometryReader { proxy in
            let size = proxy.size
            let r = request.rect
            let kh = CGPoint(x: r.minX + hole.x * r.width, y: r.minY + hole.y * r.height)
            let art = InnDoor.still(request.asset)
            let actAt = Self.zoomTime + Self.pixelTime + Self.blackTime
            let endAt = actAt + Self.revealTime
            TimelineView(.animation) { timeline in
                let t = timeline.date.timeIntervalSince(start)
                ZStack {
                    if t < Self.zoomTime {
                        let p = t / Self.zoomTime, e = p * p * p              // slow start, fast dive
                        Color.black.opacity(min(1, t / 0.25))
                        if let art {
                            Image(decorative: art, scale: 1).interpolation(.none).resizable()
                                .frame(width: r.width, height: r.height)
                                .position(x: r.midX, y: r.midY)
                                .scaleEffect(pow(Self.zoom, e), anchor: UnitPoint(x: kh.x / max(1, size.width), y: kh.y / max(1, size.height)))
                                .offset(x: (size.width / 2 - kh.x) * e, y: (size.height / 2 - kh.y) * e)
                        }
                    } else if t < Self.zoomTime + Self.pixelTime, !frames.isEmpty {
                        let step = min(frames.count - 1, Int((t - Self.zoomTime) / (Self.pixelTime / Double(frames.count))))
                        Image(decorative: frames[max(0, step)], scale: 1).interpolation(.none).resizable()
                            .frame(width: size.width, height: size.height)
                            .overlay(Color.black.opacity(Double(step) / Double(frames.count)))
                    } else if t < actAt {
                        Color.black.opacity(Self.reduce ? min(1, t / Self.blackTime) : 1)
                    } else {
                        Color.black.opacity(max(0, 1 - (t - actAt) / Self.revealTime))
                    }
                }
                .frame(width: size.width, height: size.height)
                .onChange(of: t >= actAt) { now in
                    if now && !acted { acted = true; request.action() }
                }
                .onChange(of: t >= endAt) { now in
                    if now && !over { over = true; finished() }
                }
            }
            .onAppear {
                start = Date()
                if let art, !Self.reduce { frames = makeFrames(art, screen: size) }
            }
        }
        .ignoresSafeArea()
        .contentShape(Rectangle())
        .onTapGesture {}
        .onAppear { InnSound.play("welcome", volume: 0.6) }
        .accessibilityHidden(true)
    }
}

/// Door pictures (assets/doors, cut from the sheet by art-src/door-corridor/make/cut.py), about 200 x 215 dots.
enum InnDoor {
    static func still(_ name: String) -> CGImage? { InnArt.image(name)?.cgImage }
}

/// The corridor with the doors on its wall (art-src/door-corridor): what is behind each door is written on the plaster above it.
/// All places are dots of the picture, 1344 x 696.
struct DoorHall: View {
    struct Sign: Identifiable {
        let id: String, asset: String, name: String, hint: String, reward: String
        var extra: String? = nil, red = false, label = ""
        let open: (CGRect) -> Void
    }
    let signs: [Sign]
    private static let sheet = CGSize(width: 1344, height: 696), floorLine: CGFloat = 570, wall: CGFloat = 175, middle: CGFloat = 328
    @Environment(\.displayScale) private var scale

    var body: some View {
        GeometryReader { g in
            let four = signs.count > 3
            let fit = max(g.size.width / Self.sheet.width, g.size.height / Self.sheet.height), whole = ceil(fit * scale) / scale
            let dot = whole / fit < 1.08 ? whole : fit                  // a dot is a whole number of screen pixels where that cuts off little
            let w = Self.sheet.width * dot, h = Self.sheet.height * dot
            let left = (g.size.width - w) / 2, top = min(0, max(g.size.height - h, g.size.height / 2 - Self.middle * dot))
            let xs: [CGFloat] = signs.count == 1 ? [672] : signs.count == 2 ? [294, 1050] : four ? [205, 515, 829, 1139] : [294, 672, 1050]
            ZStack(alignment: .topLeading) {
                Color(hex: 0x120A12)
                if let hall = PixelArt.cgImage(four ? "bg_hall4" : "bg_hall3") {
                    Image(decorative: hall, scale: 1).interpolation(.none).resizable().frame(width: w, height: h).offset(x: left, y: top)
                }
                ForEach(Array(zip(signs, xs)), id: \.0.id) { s, x in
                    door(s, dot).position(x: left + x * dot, y: top + (Self.floorLine - 110) * dot)
                    words(s).frame(width: (four ? 246 : 306) * dot, height: 156 * dot).position(x: left + x * dot, y: top + Self.wall * dot).allowsHitTesting(false).accessibilityHidden(true)
                }
            }
            .frame(width: g.size.width, height: g.size.height).clipped()
        }
        .ignoresSafeArea()
    }

    private func riskIcon(_ s: Sign) -> String {
        if s.red { return "kit_icon_elite" }
        if s.reward.contains("보스") || s.name.contains("왕") || s.name.contains("대장") { return "kit_icon_boss" }
        return "kit_icon_fight"
    }

    private func rewardIcon(_ r: String) -> String {
        if r.contains("골드") || r.contains("G") { return "kit_icon_gold" }
        if r.contains("회복") || r.contains("보온병") || r.contains("온천") { return "kit_icon_potion" }
        if r.contains("소품") || r.contains("상점") { return "kit_icon_bag" }
        if r.contains("카드") || r.contains("보상") { return "kit_icon_scroll" }
        return "kit_icon_mystery"
    }

    private func words(_ s: Sign) -> some View {
        VStack(spacing: 3) {
            HStack(spacing: 4) {
                PixelImage(name: riskIcon(s), unit: 0.45)
                Text(s.name).font(InnFont.ui(14, bold: true)).foregroundColor(Color(hex: s.red ? 0xFFA296 : 0xF5CE90)).lineLimit(1)
            }
            // One sign holds two pieces of two lines. Once the guide knows who is inside, that takes the place of the room's mood (still in the spoken label).
            if let e = s.extra { Text(e).font(InnFont.ui(12)).foregroundColor(Color(hex: 0x9CC4F4)).lineLimit(2) }
            else { Text(s.hint).font(InnFont.ui(12)).foregroundColor(Color(hex: 0xD5C7E0)).lineLimit(2) }
            HStack(spacing: 3) {
                PixelImage(name: rewardIcon(s.reward), unit: 0.42)
                Text(s.reward).font(InnFont.ui(12, bold: true)).foregroundColor(Color(hex: 0xF2CC99)).lineLimit(2)
            }
        }
        .padding(.horizontal, 10).padding(.vertical, 8).frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Skin("kit_panel_sq", inset: 10))
        .multilineTextAlignment(.center).minimumScaleFactor(0.7)
    }

    /// 220 dots high, feet on the floor line.
    @ViewBuilder private func door(_ s: Sign, _ dot: CGFloat) -> some View {
        if let art = InnDoor.still(s.asset) {
            let w = CGFloat(art.width) * dot, h = CGFloat(art.height) * dot
            let picture = Image(decorative: art, scale: 1).interpolation(.none).resizable()
            GeometryReader { g in
                Button { s.open(g.frame(in: .global)) } label: { picture.colorMultiply(s.red ? Color(red: 1, green: 0.62, blue: 0.58) : Color(red: 0.93, green: 0.88, blue: 0.9)) }.buttonStyle(DoorPress())
            }
            .frame(width: w, height: h)
            .background(alignment: .bottom) {       // shadow on the wall and door sill (assets/doors/shadow, 224 x 240: door centred, 4 dots under its feet). Never tinted.
                if let dark = InnDoor.still(s.asset.replacingOccurrences(of: "door_", with: "door_shadow_")) {
                    Image(decorative: dark, scale: 1).interpolation(.none).resizable().frame(width: CGFloat(dark.width) * dot, height: CGFloat(dark.height) * dot).offset(y: 4 * dot).allowsHitTesting(false)
                }
            }
            .frame(height: 220 * dot, alignment: .bottom)
            .accessibilityLabel(s.label)
        }
    }
    private struct DoorPress: ButtonStyle {
        func makeBody(configuration: Configuration) -> some View { configuration.label.brightness(configuration.isPressed ? 0.12 : 0).contentShape(Rectangle()) }
    }
}
