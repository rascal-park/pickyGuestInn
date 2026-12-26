import SwiftUI

/// The inn's own look for cards, windows, buttons and bars. 2026-12-26: UI 시트 1~4 (tools/art/apply_ui_kit.sh, one dot = 2 pt);
/// the top and bottom bars and 품절 are still tools/art/gen_ui.js (one dot = 1 pt).
/// Nine-slice: corners keep their size, the edges between them stretch (card rims: 18 pt corners).
struct Skin: View {
    let name: String
    var inset: CGFloat = 18
    var mode: Image.ResizingMode = .stretch
    init(_ name: String, inset: CGFloat = 18, mode: Image.ResizingMode = .stretch) { self.name = name; self.inset = inset; self.mode = mode }
    var body: some View {
        if let cg = PixelArt.cgImage(name) {
            Image(uiImage: UIImage(cgImage: cg, scale: 1, orientation: .up)).interpolation(.none)
                .resizable(capInsets: EdgeInsets(top: inset, leading: inset, bottom: inset, trailing: inset), resizingMode: mode)
                .allowsHitTesting(false).accessibilityHidden(true)
        } else { Rectangle().fill(innWood) }
    }
}

/// UI 시트 1 gauge: kit_track behind, kit_full shown up to `ratio` (the whole bar glows gold once it is full). One dot = 1 pt.
struct KitGauge: View {
    let ratio: Double
    var body: some View {
        let k = CGFloat(min(1, max(0, ratio)))
        GeometryReader { g in
            ZStack(alignment: .leading) {
                Skin("kit_track", inset: 5)
                Skin("kit_full", inset: 5).mask(alignment: .leading) { Rectangle().frame(width: g.size.width * k) }.opacity(k > 0 ? 1 : 0)
            }
        }
        .frame(height: 13).accessibilityHidden(true)
    }
}

/// Small framed box of UI 시트 3 (kit_tile), one dot = 1 pt: chips, info boxes, lines over the fight. At least 22 pt high.
/// `rim` lays a colour over the wood, `fill` over the dark inside.
struct KitBox: View {
    var rim: Color? = nil, fill: Color? = nil
    var body: some View {
        Skin("kit_tile", inset: 7)
            .overlay { if let rim { Skin("kit_tile", inset: 7).colorMultiply(rim).blendMode(.plusLighter).opacity(0.45) } }
            .overlay { if let fill { Rectangle().fill(fill).padding(4) } }
            .allowsHitTesting(false).accessibilityHidden(true)
    }
}

/// A kit_icon_* without its wooden rim (4 dots), for places that already have a frame. The art itself is not changed.
struct KitGlyph: View {
    let name: String
    var unit: CGFloat = 2.0 / 3
    var body: some View { PixelImage(name: name, unit: unit).padding(-4 * unit).clipped().accessibilityHidden(true) }
}

/// Scrolling words fade out at the lower edge instead of being cut through the middle of a line.
extension View {
    func fadesBelow(_ h: CGFloat = 14) -> some View {
        mask { VStack(spacing: 0) { Rectangle(); LinearGradient(colors: [.black, .clear], startPoint: .top, endPoint: .bottom).frame(height: h) } }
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
    var small = false                   // signs under 40 pt: rim at one dot = 1 pt, so the word does not run over it
    func makeBody(configuration: Configuration) -> some View { Plank(configuration: configuration, kind: kind, small: small) }
    private struct Plank: View {
        let configuration: ButtonStyleConfiguration
        let kind: Kind, small: Bool
        @Environment(\.isEnabled) private var enabled
        var body: some View {
            let base = !enabled ? "off" : kind == .primary ? "gold" : kind == .danger ? "red" : "wood", down = configuration.isPressed && enabled
            configuration.label
                .foregroundColor(!enabled ? Color(hex: 0xC8BCB4) : kind == .danger ? InnInk.cream : Color(hex: 0x2E1608))      // dark ink on the light UI 시트 1 wood
                .offset(y: down ? 1 : -1)
                .background {
                    if small { Skin("kit_btn" + (base == "wood" ? "" : "_" + base) + (down ? "_down" : ""), inset: 8) }
                    else { Skin("ui_skin_" + base + (down ? "_down" : ""), inset: 14) }
                }
                .contentShape(Rectangle())
        }
    }
}

/// One card, relic or good as dot art. 66, 44 and 22 pt keep every dot a whole number of screen pixels.
struct ItemIcon: View {
    let id: String
    var size: CGFloat = 66
    var body: some View {
        if let pair = ShopData.card(id)?.pair {
            HStack(spacing: 0) { GuestIdleSprite(id: pair[0], height: size * 0.72); GuestIdleSprite(id: pair[1], height: size * 0.72).scaleEffect(x: -1) }.frame(width: size, height: size)
        } else if let art = PixelArt.cgImage("card_" + id) ?? PixelArt.cgImage("relic_" + id) ?? PixelArt.cgImage("card_heal") {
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
    var holes: [CGRect] = []            // tutorial read steps: places left undimmed so the line can point at them; taps are still eaten
    @ViewBuilder var lines: () -> Lines
    @State private var up = false
    var body: some View {
        ZStack {
            if holes.isEmpty {
                Color(hex: 0x0B0610).opacity(0.72).ignoresSafeArea().contentShape(Rectangle()).onTapGesture { close?() }
            } else {
                GeometryReader { g in
                    let screen = Path(CGRect(origin: .zero, size: g.size).insetBy(dx: -400, dy: -400))
                    ZStack {
                        TutorialSpotlight.dim(screen, minus: holes).fill(Color(hex: 0x0B0610).opacity(0.72))
                        ForEach(holes.indices, id: \.self) { i in
                            Skin("kit_focus", inset: 10)
                                .frame(width: holes[i].width + 8, height: holes[i].height + 8)
                                .position(x: holes[i].midX, y: holes[i].midY)
                        }
                    }
                    .contentShape(screen).onTapGesture { close?() }
                }
            }
            VStack(alignment: .leading, spacing: 8) {
                if title != nil || close != nil {
                    HStack(spacing: 10) {
                        if let title { Text(title).font(InnFont.ui(20, bold: true)).foregroundColor(InnInk.picked).lineLimit(1).fixedSize().accessibilityAddTraits(.isHeader) }
                        if let note { Text(note).font(InnFont.ui(12)).foregroundColor(InfoInk.soft).lineLimit(1).minimumScaleFactor(0.7) }
                        Spacer(minLength: 0)
                        if let close {      // kit_close is a whole framed button: it stands alone, never inside another sign
                            Button { InnSound.play("tap", volume: 0.6); close() } label: {
                                PixelImage(name: "kit_close", unit: 4.0 / 3).frame(width: 44, height: 44).contentShape(Rectangle())
                            }.buttonStyle(.plain).accessibilityLabel("닫기")
                        }
                    }
                }
                if fills { lines() } else {
                    ViewThatFits(in: .vertical) { lines(); ScrollView { lines() } }
                }
            }
            .foregroundColor(InnInk.cream)
            .padding(.horizontal, 26).padding(.vertical, 18)
            .frame(maxWidth: width).frame(maxHeight: fills ? .infinity : nil)
            .background(Skin("ui_panel", inset: 26))
            .padding(6)
            .scaleEffect(up ? 1 : 0.94).opacity(up ? 1 : 0)
        }
        .onAppear { withAnimation(.easeOut(duration: 0.14)) { up = true } }
        .tutorialQuiet()      // the tutorial spotlight steps aside while a window is open (TutorialCoach.swift)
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
    /// Sound rows: kit_sound while on, kit_mute while off.
    var sound = false
    var body: some View {
        Button { on.toggle(); InnSound.play("tap", volume: 0.6) } label: {
            HStack {
                if sound { PixelImage(name: on ? "kit_sound" : "kit_mute", unit: 1).accessibilityHidden(true) }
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
            InnSwitch(title: "배경 음악", on: $musicOn, sound: true).onChange(of: musicOn) { _ in InnSound.refreshMusic() }
            InnSwitch(title: "효과음", on: $effectsOn, sound: true)
            InnVolume(title: "효과음 크기", value: $sfxVol).disabled(!effectsOn)
            InnSwitch(title: "진동", on: $hapticOn)
            if motion { InnSwitch(title: "화면 움직임 줄이기", on: $reduceMotion) }
            if motion { InnSwitch(title: "첫 판 안내", on: tutorialOn).accessibilityHint("끄면 안내 없이 시작합니다. 다시 켜면 다음 새 여정부터 처음부터 안내합니다") }
            if motion, PlayLog.on, #available(iOS 16.0, *) {      // TestFlight only (TutorialCoach.swift, PlayLog)
                ShareLink(item: PlayLog.export(), subject: Text("테스트 기록")) {
                    Text("테스트 기록 보내기").font(InnFont.ui(14, bold: true)).foregroundColor(InnInk.cream)
                        .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
                }.accessibilityHint("어디까지 진행했는지 적힌 기록을 개발팀에 보냅니다")
            }
        }
    }
    @State private var tutorial = TutorialFlow(sandbox: TestMode.on)
    @State private var tutorialShown: Bool?
    /// docs/game/23 §4: one switch. Off ends the tutorial, on starts it again from the next new journey.
    private var tutorialOn: Binding<Bool> {
        Binding(get: { tutorialShown ?? tutorial.enabled }, set: { tutorial.enabled = $0; tutorialShown = $0 })
    }
}

/// What makes a card "사냥꾼 전용" at a glance: the guest's own colour on the frame and one line in the guest's voice (docs/game/05 §2).
enum GuestTone {
    private static let table: [String: (rgb: UInt32, line: String)] = [
        "innkeeper": (0xD8573F, "제 여관에서는 제 규칙대로 해요."),
        "hunter": (0x6FAE5C, "세 번째가 제일 아픕니다."),
        "witch": (0xB06AD8, "한 겹으로는 성에 안 차지."),
        "tailor": (0xE58FB0, "두 번 꿰매면 안 터져요."),
        "cook": (0xE8953F, "넉넉히 끓였어요. 드세요."),
        "potter": (0xB98A5E, "구울수록 단단해집니다."),
        "bard": (0x4E9ED8, "한 곡 더 할까요?"),
        "courier": (0xD9B23C, "지름길은 저만 알아요."),
        "rabbit": (0xD9C7B4, "무, 무서워서 빠른 거예요."),
        "giant": (0xC2703A, "살살 걸은 건데요."),
        "dragon": (0xE0483C, "숨부터 고르고."),
        "clockmaker": (0x8AA0B8, "지금이 딱 좋은 시각이군요."),
        "swordsman": (0x5F79D6, "한 번 더 벨 수 있다."),
        "librarian": (0x5FAE9E, "그 책은 펴지 마세요."),
        "ferryman": (0x4AA6B8, "이쪽 물길이 편하지요."),
        "bathkeeper": (0x7FC4D8, "물 식기 전에 들어오세요."),
        "guide": (0xE6C25A, "저만 따라오시면 돼요."),
    ]
    static func line(_ id: String) -> String { table[id]?.line ?? "" }
    static func color(_ id: String) -> Color { Color(hex: table[id]?.rgb ?? 0xF0A8C6) }
    /// The same colour, light enough to read on dark wood.
    static func ink(_ id: String) -> Color {
        let c = parts(id).map { Double($0 + (255 - $0) * 0.38) / 255 }
        return Color(red: c[0], green: c[1], blue: c[2])
    }
    private static func parts(_ id: String) -> [CGFloat] {
        let c = table[id]?.rgb ?? 0xF0A8C6
        return [CGFloat(c >> 16 & 255), CGFloat(c >> 8 & 255), CGFloat(c & 255)]
    }

    private static var done: [String: CGImage] = [:]
    /// Keeps light and shade of the art: coloured metal takes the guest's colour, the wood only a little of it.
    static func painted(_ name: String, _ id: String) -> CGImage? {
        if let hit = done[name + id] { return hit }
        guard let art = InnArt.image(name)?.cgImage else { return nil }
        let w = art.width, h = art.height
        var px = [UInt8](repeating: 0, count: w * h * 4)
        let tone = parts(id)
        let out: CGImage? = px.withUnsafeMutableBytes { raw in
            guard let ctx = CGContext(data: raw.baseAddress, width: w, height: h, bitsPerComponent: 8, bytesPerRow: w * 4, space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else { return nil }
            ctx.draw(art, in: CGRect(x: 0, y: 0, width: w, height: h))
            for i in stride(from: 0, to: raw.count, by: 4) where raw[i + 3] == 255 {
                let q = (0..<3).map { CGFloat(raw[i + $0]) }
                let light = (0.3 * q[0] + 0.59 * q[1] + 0.11 * q[2]) / 255
                let metal = q.max()! - q.min()! > 34 && q[0] > 90
                for k in 0..<3 {
                    let from: CGFloat, to: CGFloat, t: CGFloat
                    if !metal { (from, to, t) = (q[k], tone[k], 0.14) }
                    else if light < 0.5 { (from, to, t) = ([18, 8, 14][k], tone[k], min(1, light / 0.46)) }
                    else { (from, to, t) = (tone[k], [255, 250, 235][k], (light - 0.5) * 2) }
                    raw[i + k] = UInt8(max(0, min(255, from + (to - from) * t)))
                }
            }
            return ctx.makeImage()
        }
        done[name + id] = out
        return out
    }
}

/// The picture of a card made for one guest: guest and thing side by side in a corner of the inn, in the guest's light.
/// 짝 카드: the two stand apart and face each other.
struct PairPane: View {
    let pair: [String]
    var tall = true
    var body: some View {
        HStack(spacing: 0) {
            GuestIdleSprite(id: pair[0], height: tall ? 74 : 46)
            Spacer(minLength: 10)
            GuestIdleSprite(id: pair[1], height: tall ? 74 : 46).scaleEffect(x: -1)
        }
        .padding(.horizontal, 14).frame(maxWidth: .infinity).frame(height: tall ? 84 : 54, alignment: .bottom)
        .background {
            GeometryReader { g in
                if let room = PixelArt.cgImage("bg_room") {
                    Image(decorative: room, scale: 1).interpolation(.none).resizable().scaledToFill().frame(width: g.size.width, height: g.size.height)
                        .overlay(LinearGradient(colors: [GuestTone.color(pair[0]), GuestTone.color(pair[1])], startPoint: .leading, endPoint: .trailing).blendMode(.softLight)).overlay(Color.black.opacity(0.4)).clipped()
                }
            }
        }
        .padding(3).background(Skin("ui_tile", inset: 10, mode: .stretch))
    }
}

struct GuestPane: View {
    let id: String, guest: String
    var tall = true
    var body: some View {
        HStack(spacing: tall ? 14 : 8) {
            GuestIdleSprite(id: guest, height: tall ? 74 : 46)
            ItemIcon(id: id, size: tall ? 66 : 44).shadow(color: .black.opacity(0.6), radius: 0, y: 2)
        }
        .frame(maxWidth: .infinity).frame(height: tall ? 84 : 54, alignment: .bottom)
        .background {
            GeometryReader { g in
                if let room = PixelArt.cgImage("bg_room") {
                    Image(decorative: room, scale: 1).interpolation(.none).resizable().scaledToFill()
                        .frame(width: g.size.width, height: g.size.height)
                        .overlay(GuestTone.color(guest).blendMode(.softLight)).overlay(Color.black.opacity(0.4)).clipped()
                }
            }
        }
        .padding(3).background(Skin("ui_tile", inset: 10, mode: .stretch))
    }
}
