import SwiftUI

/// 열쇠구멍 전환: 화면이 눌린 문의 열쇠구멍으로 조여들고(0.4초), 화면이 바뀐 뒤 다시 열린다(0.4초).
/// 동작 줄이기: 0.2초 페이드만. 전환 중 추가 입력은 막는다. (SwiftUI만 사용, Android 포팅 시 같은 수치로 재현)
struct KeyholeShape: Shape {
    var center: CGPoint
    var scale: CGFloat                       // 1 = 열쇠구멍 크기, 클수록 화면이 보인다
    static let base: CGFloat = 36            // 열쇠구멍 높이(pt)
    var animatableData: CGFloat { get { scale } set { scale = newValue } }

    func path(in rect: CGRect) -> Path {
        var p = Path()
        p.addRect(rect.insetBy(dx: -4, dy: -4))
        let h = Self.base * scale, r = h * 0.28
        let top = CGPoint(x: center.x, y: center.y - h * 0.15)
        p.addEllipse(in: CGRect(x: top.x - r, y: top.y - r, width: r * 2, height: r * 2))
        var t = Path()
        t.move(to: CGPoint(x: center.x - r * 0.45, y: top.y))
        t.addLine(to: CGPoint(x: center.x + r * 0.45, y: top.y))
        t.addLine(to: CGPoint(x: center.x + r * 0.9, y: center.y + h * 0.5))
        t.addLine(to: CGPoint(x: center.x - r * 0.9, y: center.y + h * 0.5))
        t.closeSubpath()
        p.addPath(t)
        return p
    }
}

struct KeyholeOverlay: View {
    let center: CGPoint
    let closed: Bool                         // true = 열쇠구멍만 보이는 상태
    let reduceMotion: Bool

    var body: some View {
        GeometryReader { geo in
            let full = max(geo.size.width, geo.size.height) / KeyholeShape.base * 2.2
            if reduceMotion {
                Color.black.opacity(closed ? 1 : 0)
            } else {
                KeyholeShape(center: center, scale: closed ? 1 : full)
                    .fill(Color.black, style: FillStyle(eoFill: true))
            }
        }
        .ignoresSafeArea()
        .allowsHitTesting(closed || false)
    }
}

/// 전환 진행기. `run(from:action:)`: 조이기 → action(화면 전환) → 열기.
final class KeyholeDriver: ObservableObject {
    @Published var active = false
    @Published var closed = false
    @Published var center = CGPoint(x: 333, y: 187)
    var duration: Double { UIAccessibility.isReduceMotionEnabled ? 0.2 : 0.4 }

    func run(from point: CGPoint, action: @escaping () -> Void) {
        guard !active else { return }               // 연타: 첫 탭만
        center = point; active = true; closed = false
        let d = duration
        withAnimation(.easeIn(duration: d)) { closed = true }
        DispatchQueue.main.asyncAfter(deadline: .now() + d) {
            action()
            withAnimation(.easeOut(duration: d)) { self.closed = false }
            DispatchQueue.main.asyncAfter(deadline: .now() + d) { self.active = false }
        }
    }
}
