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

    /// Height of the keyhole in each door picture, in dots of 240. All of them are in the middle.
    private static let holes: [String: CGFloat] = [
        "door_slime": 124, "door_mushroom": 160, "door_graveyard": 130, "door_antNest": 150,
        "door_wolfDen": 178, "door_plains": 140, "door_dock": 134, "door_clocktower": 156,
        "door_mountain": 146, "door_abyss": 122, "door_dawn": 136, "door_mystery": 136,
    ]

    private var hole: CGPoint { CGPoint(x: 0.5, y: (Self.holes[request.asset] ?? 130) / 240) }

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

/// Door pictures (assets/doors, drawn by tools/art/pack_monsters.js): 240 x 240 dots, 48 cuts for 6 seconds in 8 columns.
/// The first cut is whole; the others hold only the dots that differ from it and are drawn over it.
enum InnDoor {
    private static let side = 240, columns = 8, count = 48
    private static var cuts: [String: [CGImage]] = [:]
    static func frames(_ name: String) -> [CGImage] {
        if let c = cuts[name] { return c }
        guard let sheet = InnArt.image(name)?.cgImage else { return [] }
        let c = (0..<count).compactMap { sheet.cropping(to: CGRect(x: $0 % columns * side, y: $0 / columns * side, width: side, height: side)) }
        cuts[name] = c
        return c
    }
    static func still(_ name: String) -> CGImage? { frames(name).first }
}

/// A door that lives: lanterns, drips, gears. Stands still with Reduce Motion.
struct DoorPicture: View {
    let name: String
    @Environment(\.displayScale) private var scale
    @AppStorage("inn.reduceMotion") private var calm = false
    @Environment(\.accessibilityReduceMotion) private var systemCalm
    var body: some View {
        let list = InnDoor.frames(name)
        TimelineView(.animation(minimumInterval: 1.0 / 8, paused: calm || systemCalm)) { clock in
            let i = calm || systemCalm ? 0 : Int(clock.date.timeIntervalSinceReferenceDate * 8) % max(1, list.count)
            ZStack {
                if let base = list.first { picture(base) }
                if i > 0, list.indices.contains(i) { picture(list[i]) }
            }
        }
        .aspectRatio(1, contentMode: .fit)
        .accessibilityHidden(true)
    }
    private func picture(_ c: CGImage) -> some View { Image(decorative: c, scale: 1).interpolation(scale < 3 ? .medium : .none).resizable() }
}
