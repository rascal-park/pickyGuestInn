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

    /// Keyhole centre in each door picture (fraction of width, height), measured from the art.
    private static let holes: [String: CGPoint] = [
        "door_abyss": CGPoint(x: 0.498, y: 0.539), "door_antNest": CGPoint(x: 0.500, y: 0.558),
        "door_clocktower": CGPoint(x: 0.505, y: 0.501), "door_dawn": CGPoint(x: 0.500, y: 0.537),
        "door_dock": CGPoint(x: 0.505, y: 0.509), "door_graveyard": CGPoint(x: 0.495, y: 0.543),
        "door_mountain": CGPoint(x: 0.501, y: 0.530), "door_mushroom": CGPoint(x: 0.500, y: 0.512),
        "door_mystery": CGPoint(x: 0.501, y: 0.514), "door_plains": CGPoint(x: 0.496, y: 0.506),
        "door_slime": CGPoint(x: 0.500, y: 0.504), "door_wolfDen": CGPoint(x: 0.493, y: 0.527),
    ]

    private var hole: CGPoint { Self.holes[request.asset] ?? CGPoint(x: 0.5, y: 0.52) }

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
            let art = UIImage(named: request.asset)?.cgImage
            let actAt = Self.zoomTime + Self.pixelTime + Self.blackTime
            let endAt = actAt + Self.revealTime
            TimelineView(.animation) { timeline in
                let t = timeline.date.timeIntervalSince(start)
                ZStack {
                    if t < Self.zoomTime {
                        let p = t / Self.zoomTime, e = p * p * p              // slow start, fast dive
                        Color.black.opacity(min(1, t / 0.25))
                        if let art {
                            Image(decorative: art, scale: 1).interpolation(.high).resizable()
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
