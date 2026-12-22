import Combine
import SpriteKit
import SwiftUI

@main
struct InnApp: App {
    var body: some Scene {
        WindowGroup {
            InnRoot()
                .font(InnFont.ui(14))       // text without a font of its own
                .preferredColorScheme(.dark)
                .persistentSystemOverlays(.hidden)
        }
    }
}

struct InnRoot: View {
    private enum Page { case title, battle, guestbook, bestiary, settings, testMenu, testStage }

    @State private var page = ProcessInfo.processInfo.arguments.contains("-battle") ? Page.battle : Page.title
    @State private var diving = false
    @State private var resuming = false
    @State private var testStage = TestStage.firstGuests
    @AppStorage("inn.reduceMotion") private var reduceMotion = false
    @AppStorage(InnSound.musicKey) private var musicOn = true
    @AppStorage(InnSound.effectsKey) private var effectsOn = true
    @AppStorage(InnHaptic.key) private var hapticOn = true
    @AppStorage(InnSound.sfxVolumeKey) private var sfxVol = 0.55
    @Environment(\.accessibilityReduceMotion) private var systemReduceMotion
    @Environment(\.scenePhase) private var scenePhase

    var body: some View {
        ZStack {
            innNight.ignoresSafeArea()
            switch page {
            case .title:
                title.overlay(alignment: .topTrailing) {
                    if TestMode.available, TestMode.shot == nil {
                        Button("테스트") { page = .testMenu }.buttonStyle(WoodButtonStyle()).frame(width: 84)
                            .padding(.top, 12).padding(.trailing, 12)
                            .accessibilityIdentifier("title.test")
                    }
                }
            case .battle: BattleScreen(back: { page = .title }, resume: resuming)
            case .guestbook: GuestbookScreen(back: { page = .title })
            case .bestiary: BestiaryScreen(back: { page = .title })
            case .settings: settings
            case .testMenu:
                TestMenuScreen(back: { page = .title }, open: { testStage = $0; TestMode.on = true; page = .testStage })
            case .testStage:
                BattleScreen(back: closeTest, test: testStage)
                if TestMode.shot == nil { TestExitTab(action: closeTest) }
            }
        }
        .overlay {
            if diving { KeyholeTransition { page = .battle; diving = false }.transition(.identity) }
        }
        .statusBarHidden()
        .onAppear { InnSound.music(.title); openShot() }
        .onChange(of: page) { next in
            if next != .battle && next != .testStage { InnSound.music(.title) }
        }
        .onChange(of: musicOn) { _ in InnSound.refreshMusic() }
        .onChange(of: scenePhase) { phase in
            if phase == .active { InnSound.resumeMusic() }
        }
    }

    /// Screen captures (tools/capture/capture.sh).
    private func openShot() {
        guard let shot = TestMode.shot else { return }
        switch shot {
        case "guestbook": page = .guestbook
        case "bestiary": page = .bestiary
        case "settings": page = .settings
        default: if let stage = TestStage.stage(shot: shot) { testStage = stage; TestMode.on = true; page = .testStage }
        }
    }

    private func closeTest() { page = .testMenu; TestMode.on = false }

    private var title: some View {
        GeometryReader { proxy in
            let ins = proxy.safeAreaInsets
            let fullW = proxy.size.width + ins.leading + ins.trailing
            let fullH = proxy.size.height + ins.top + ins.bottom
            // The key art is shown whole (never cropped): the largest size that fits, centred, dark bars if the screen is another shape.
            let unit = min(fullW / TitleKeyhole.gridW, fullH / TitleKeyhole.gridH)
            let x0 = (fullW - TitleKeyhole.gridW * unit) / 2
            let y0 = (fullH - TitleKeyhole.gridH * unit) / 2
            ZStack(alignment: .topLeading) {
                TitleKeyhole(still: reduceMotion || systemReduceMotion, unit: unit, x0: x0, y0: y0)
                    .accessibilityHidden(true)
                VStack(spacing: 8) {
                    Text(JourneyState.clearCount > 0 ? "아침을 \(JourneyState.clearCount)번 맞은 여관" + (MetaProgress.load().maxLevel > 0 ? " · 최고 \(MetaProgress.load().maxLevel)단계" : "") : "이 여관에는 아직 아침이 오지 않았다")
                        .font(InnFont.ui(max(9, 5 * unit), bold: true)).foregroundStyle(Color(red: 1, green: 0.88, blue: 0.6).opacity(0.85))
                        .shadow(color: .black, radius: 2)
                    if JourneyState.hasSave {
                        Button("이어하기") { resuming = true; diving = true }
                            .buttonStyle(WoodButtonStyle(large: true))
                            .accessibilityIdentifier("title.resume")
                    }
                    Button(JourneyState.hasSave ? "새 여정" : "여정 시작") { JourneyState.clearSave(); resuming = false; diving = true }
                        .buttonStyle(WoodButtonStyle(large: true))
                        .accessibilityIdentifier("title.start")
                    HStack(spacing: 8) {
                        Button("방명록") { page = .guestbook }.accessibilityIdentifier("title.guestbook")
                        Button("관찰 일지") { page = .bestiary }.accessibilityIdentifier("title.bestiary")
                    }
                    .buttonStyle(WoodButtonStyle())
                    Button("설정") { page = .settings }
                        .buttonStyle(WoodButtonStyle())
                        .frame(width: 150 * unit * 0.5)
                }
                .frame(width: 150 * unit)
                .offset(x: max(x0 + 26 * unit, ins.leading + 16), y: max(y0 + 74 * unit, ins.top + 8))
                if MetaProgress.load().showsReputation {
                    Text("등불 \(MetaProgress.load().lanterns)  ·  평판 \(MetaProgress.load().reputation)")
                        .font(InnFont.ui(13, bold: true)).foregroundStyle(Color(red: 1, green: 0.82, blue: 0.45)).shadow(color: .black, radius: 2)
                        .padding(.trailing, ins.trailing + 16).padding(.bottom, ins.bottom + 12)
                        .frame(width: fullW, height: fullH, alignment: .bottomTrailing).allowsHitTesting(false)
                }
                Color.clear.accessibilityLabel("Inn the Night").accessibilityAddTraits(.isHeader).frame(width: 1, height: 1)
            }
            .frame(width: fullW, height: fullH, alignment: .topLeading)
            .background(Color.black)
            .ignoresSafeArea()
        }
    }

    private var settings: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("설정").nightText(20, bold: true)
            Toggle(isOn: $musicOn) { Text("배경 음악").nightText(14) }
                .tint(Color(red: 0.95, green: 0.70, blue: 0.35))
            Toggle(isOn: $effectsOn) { Text("효과음").nightText(14) }
                .tint(Color(red: 0.95, green: 0.70, blue: 0.35))
            HStack { Text("효과음 크기").nightText(13); Slider(value: $sfxVol, in: 0.1...1).tint(Color(red: 0.95, green: 0.70, blue: 0.35)) }
                .disabled(!effectsOn)
            Toggle(isOn: $hapticOn) { Text("진동").nightText(14) }
                .tint(Color(red: 0.95, green: 0.70, blue: 0.35))
            Toggle(isOn: $reduceMotion) { Text("화면 움직임 줄이기").nightText(14) }
                .tint(Color(red: 0.95, green: 0.70, blue: 0.35))
            Button("타이틀로") { page = .title }
                .buttonStyle(WoodButtonStyle())
                .frame(width: 150)
                .padding(.top, 6)
            Text("Inn the Night  v\(Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "0.1")")
                .nightText(10).opacity(0.5)
        }
        .frame(maxWidth: 380)
        .padding(24)
    }
}

/// Title: the final V5 key-art (1848 x 851) drawn whole, with the sign logo over the dark ceiling at the top left.
/// Layout grid: 672 wide, 672 * 851 / 1848 tall.
struct TitleKeyhole: View {
    static let gridW: CGFloat = 672
    static let gridH: CGFloat = 672 * 851 / 1848
    var still: Bool
    let unit: CGFloat, x0: CGFloat, y0: CGFloat

    /// Hand-placed lettering: dark outline (8 offsets), then the gold fill, so it stays crisp on the wood.
    private func letter(_ text: String, size: CGFloat, color: Color) -> some View {
        let font: Font = InnFont.font(size, bold: true)
        let o: CGFloat = max(1, size * 0.07)
        let offsets: [CGSize] = [
            CGSize(width: -o, height: 0), CGSize(width: o, height: 0), CGSize(width: 0, height: -o), CGSize(width: 0, height: o),
            CGSize(width: -o, height: -o), CGSize(width: o, height: -o), CGSize(width: -o, height: o), CGSize(width: o, height: o)
        ]
        let outline = Color(red: 0.2, green: 0.08, blue: 0.05)
        return ZStack {
            ForEach(0..<offsets.count, id: \.self) { i in
                Text(text).font(font).foregroundStyle(outline).offset(offsets[i])
            }
            Text(text).font(font).foregroundStyle(color)
        }
        .lineLimit(1).minimumScaleFactor(0.5)
    }

    var body: some View {
        ZStack(alignment: .topLeading) {
            if let img = PixelArt.cgImage("title_v5") {
                Image(decorative: img, scale: 1).interpolation(.high).resizable()
                    .frame(width: Self.gridW * unit, height: Self.gridH * unit)
                    .offset(x: x0, y: y0)
            }
            if let sign = PixelArt.cgImage("title_sign") {
                let w = 128.0, h = w * Double(sign.height) / Double(sign.width)
                ZStack {
                    Image(decorative: sign, scale: 1).interpolation(.none).resizable()
                    // lettering sits on the board part of the sign (board = 12%...92% wide, 36%...92% tall)
                    VStack(spacing: 1.5 * unit) {
                        letter("Inn the Night", size: 13.5 * unit, color: Color(red: 1, green: 0.88, blue: 0.55))
                        letter("인 더 나이트", size: 5.2 * unit, color: Color(red: 1, green: 0.93, blue: 0.75).opacity(0.85))
                    }
                    .offset(x: 3 * unit, y: 9 * unit)
                }
                .frame(width: w * unit, height: h * unit)
                .offset(x: x0 + 14 * unit, y: y0 + 6 * unit)
                .accessibilityHidden(true)
            }
        }
    }
}
