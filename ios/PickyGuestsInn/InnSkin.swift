import SwiftUI

/// The inn's own look for cards, windows, buttons and bars (art: tools/art/gen_ui.js, one dot = 1 pt).
/// Nine-slice: corners keep their size, the wood between them repeats.
struct Skin: View {
    let name: String
    var inset: CGFloat = 14
    var mode: Image.ResizingMode = .tile
    init(_ name: String, inset: CGFloat = 14, mode: Image.ResizingMode = .tile) { self.name = name; self.inset = inset; self.mode = mode }
    var body: some View {
        if let cg = PixelArt.cgImage(name) {
            Image(uiImage: UIImage(cgImage: cg, scale: 1, orientation: .up)).interpolation(.none)
                .resizable(capInsets: EdgeInsets(top: inset, leading: inset, bottom: inset, trailing: inset), resizingMode: mode)
                .allowsHitTesting(false).accessibilityHidden(true)
        } else { Rectangle().fill(innWood) }
    }
}

/// Rectangle with one-dot steps cut out of the corners: small boxes, bars and tags.
struct NotchRect: InsettableShape {
    var notch: CGFloat = 2
    var inset: CGFloat = 0
    func inset(by amount: CGFloat) -> NotchRect { NotchRect(notch: notch, inset: inset + amount) }
    func path(in rect: CGRect) -> Path {
        let r = rect.insetBy(dx: inset, dy: inset), n = max(0, min(notch, r.width / 2, r.height / 2))
        var p = Path()
        p.addLines([CGPoint(x: r.minX + n, y: r.minY), CGPoint(x: r.maxX - n, y: r.minY), CGPoint(x: r.maxX - n, y: r.minY + n), CGPoint(x: r.maxX, y: r.minY + n),
                    CGPoint(x: r.maxX, y: r.maxY - n), CGPoint(x: r.maxX - n, y: r.maxY - n), CGPoint(x: r.maxX - n, y: r.maxY), CGPoint(x: r.minX + n, y: r.maxY),
                    CGPoint(x: r.minX + n, y: r.maxY - n), CGPoint(x: r.minX, y: r.maxY - n), CGPoint(x: r.minX, y: r.minY + n), CGPoint(x: r.minX + n, y: r.minY + n)])
        p.closeSubpath()
        return p
    }
}

/// Wooden sign button. Gold confirms, red cannot be undone, dark is locked. The plank sinks while it is pressed.
struct SkinButtonStyle: ButtonStyle {
    enum Kind { case normal, primary, danger }
    var kind: Kind = .normal
    func makeBody(configuration: Configuration) -> some View { Plank(configuration: configuration, kind: kind) }
    private struct Plank: View {
        let configuration: ButtonStyleConfiguration
        let kind: Kind
        @Environment(\.isEnabled) private var enabled
        var body: some View {
            let base = !enabled ? "off" : kind == .primary ? "gold" : kind == .danger ? "red" : "wood", down = configuration.isPressed && enabled
            configuration.label
                .foregroundColor(!enabled ? Color(hex: 0xA8968E) : kind == .primary ? Color(hex: 0x2E1608) : InnInk.cream)
                .offset(y: down ? 1 : -1)
                .background(Skin("ui_skin_" + base + (down ? "_down" : ""), inset: 12, mode: .stretch))
                .contentShape(Rectangle())
        }
    }
}

/// One card, relic or good as dot art. 66, 44 and 22 pt keep every dot a whole number of screen pixels.
struct ItemIcon: View {
    let id: String
    var size: CGFloat = 66
    var body: some View {
        if let art = PixelArt.cgImage("card_" + id) ?? PixelArt.cgImage("relic_" + id) ?? PixelArt.cgImage("card_heal") {
            Image(decorative: art, scale: 1).interpolation(.none).resizable().scaledToFit().frame(width: size, height: size)
        }
    }
}

/// Every window of the game: dimmed room behind, wooden frame with brass corners, title and 닫기 on top.
/// With `close` a tap outside closes it as well.
struct InnModal<Lines: View>: View {
    var title: String? = nil
    var note: String? = nil
    var width: CGFloat = 440
    var fills = false                   // big tables take the whole height
    var close: (() -> Void)? = nil
    @ViewBuilder var lines: () -> Lines
    @State private var up = false
    var body: some View {
        ZStack {
            Color(hex: 0x0B0610).opacity(0.72).ignoresSafeArea().contentShape(Rectangle()).onTapGesture { close?() }
            VStack(alignment: .leading, spacing: 8) {
                if title != nil || close != nil {
                    HStack(spacing: 10) {
                        if let title { Text(title).font(InnFont.ui(20, bold: true)).foregroundColor(InnInk.picked).lineLimit(1).fixedSize().accessibilityAddTraits(.isHeader) }
                        if let note { Text(note).font(InnFont.ui(12)).foregroundColor(InfoInk.soft).lineLimit(1).minimumScaleFactor(0.7) }
                        Spacer(minLength: 0)
                        if let close { InnButton(title: "닫기", action: close) }
                    }
                }
                if fills { lines() } else {
                    ViewThatFits(in: .vertical) { lines(); ScrollView { lines() } }
                }
            }
            .foregroundColor(InnInk.cream)
            .padding(.horizontal, 26).padding(.vertical, 24)
            .frame(maxWidth: width).frame(maxHeight: fills ? .infinity : nil)
            .background(Skin("ui_panel", inset: 24))
            .padding(6)
            .scaleEffect(up ? 1 : 0.94).opacity(up ? 1 : 0)
        }
        .onAppear { withAnimation(.easeOut(duration: 0.14)) { up = true } }
    }
}

/// A question with two answers, in place of the system alert.
struct InnAsk: View {
    let title: String
    let text: String
    let yes: String
    var no = "취소"
    var danger = false
    let cancel: () -> Void
    let confirm: () -> Void
    var body: some View {
        InnModal(width: 420) {
            VStack(spacing: 14) {
                Text(title).font(InnFont.ui(20, bold: true)).foregroundColor(InnInk.picked).multilineTextAlignment(.center).accessibilityAddTraits(.isHeader)
                Text(glued(text)).font(InnFont.ui(14)).lineSpacing(3).multilineTextAlignment(.center).fixedSize(horizontal: false, vertical: true)
                HStack(spacing: 12) {
                    InnButton(title: no, wide: true, action: cancel)
                    InnButton(title: yes, kind: danger ? .danger : .primary, wide: true, action: confirm)
                }
            }.frame(maxWidth: .infinity)
        }
    }
}

/// Switch and volume steps of the settings window.
struct InnSwitch: View {
    let title: String
    @Binding var on: Bool
    var body: some View {
        Button { on.toggle(); InnSound.play("tap", volume: 0.6) } label: {
            HStack {
                Text(title).font(InnFont.ui(16))
                Spacer(minLength: 12)
                PixelImage(name: on ? "ui_switch_on" : "ui_switch_off", unit: 1)
            }.frame(minHeight: 40).contentShape(Rectangle())
        }
        .buttonStyle(.plain).foregroundColor(InnInk.cream)
        .accessibilityLabel(title).accessibilityValue(on ? "켜짐" : "꺼짐")
    }
}
struct InnVolume: View {
    let title: String
    @Binding var value: Double
    @Environment(\.isEnabled) private var enabled
    private var step: Int { max(1, min(10, Int((value * 10).rounded()))) }
    var body: some View {
        HStack(spacing: 12) {
            Text(title).font(InnFont.ui(16))
            Spacer(minLength: 0)
            GeometryReader { g in
                HStack(spacing: 3) {
                    ForEach(1...10, id: \.self) { i in
                        Rectangle().fill(i <= step && enabled ? Color(hex: i > 7 ? 0xF9CA62 : 0xDF9E3E) : Color(hex: 0x3A2A2E))
                            .overlay(Rectangle().strokeBorder(Color(hex: 0x1B0E1C), lineWidth: 1)).frame(height: 8 + CGFloat(i))
                    }
                }
                .frame(maxHeight: .infinity).contentShape(Rectangle())
                .gesture(DragGesture(minimumDistance: 0).onChanged { d in
                    let s = max(1, min(10, Int((d.location.x / max(1, g.size.width) * 10).rounded(.up))))
                    if s != step { value = Double(s) / 10 }
                }.onEnded { _ in InnSound.play("tap", volume: 0.6) })
            }.frame(width: 150, height: 40)
        }
        .foregroundColor(enabled ? InnInk.cream : InfoInk.dim)
        .accessibilityElement(children: .ignore).accessibilityLabel(title).accessibilityValue("\(step * 10)%")
        .accessibilityAdjustableAction { d in value = Double(max(1, min(10, step + (d == .increment ? 1 : -1)))) / 10 }
    }
}

/// Sound and vibration, shared by the title settings and the pause window.
struct InnSettingsRows: View {
    var motion = false
    @AppStorage(InnSound.musicKey) private var musicOn = true
    @AppStorage(InnSound.effectsKey) private var effectsOn = true
    @AppStorage(InnHaptic.key) private var hapticOn = true
    @AppStorage(InnSound.sfxVolumeKey) private var sfxVol = 0.55
    @AppStorage("inn.reduceMotion") private var reduceMotion = false
    var body: some View {
        VStack(spacing: 2) {
            InnSwitch(title: "배경 음악", on: $musicOn).onChange(of: musicOn) { _ in InnSound.refreshMusic() }
            InnSwitch(title: "효과음", on: $effectsOn)
            InnVolume(title: "효과음 크기", value: $sfxVol).disabled(!effectsOn)
            InnSwitch(title: "진동", on: $hapticOn)
            if motion { InnSwitch(title: "화면 움직임 줄이기", on: $reduceMotion) }
        }
    }
}
