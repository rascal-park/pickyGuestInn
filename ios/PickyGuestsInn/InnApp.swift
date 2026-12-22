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
    @State private var wardrobe = false
    @AppStorage("inn.reduceMotion") private var reduceMotion = false
    @AppStorage(TitlePicture.testKey) private var concert = false       // test menu only
    @AppStorage(InnSound.musicKey) private var musicOn = true
    @Environment(\.accessibilityReduceMotion) private var systemReduceMotion
    @Environment(\.scenePhase) private var scenePhase

    var body: some View {
        ZStack {
            innNight.ignoresSafeArea()
            switch page {
            case .title:
                title.overlay(alignment: .topTrailing) {
                    if TestMode.available, TestMode.shot == nil, !wardrobe {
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
        switch shot.components(separatedBy: "+")[0] {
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
            let picture = concert && TestMode.available ? TitlePicture.hall : TitlePicture.six
            let meta = MetaProgress.load()
            ZStack {
                TitleStage(picture: picture, still: reduceMotion || systemReduceMotion).id(picture.name).accessibilityHidden(true)
                TitleShade().allowsHitTesting(false)
                if let logo = PixelArt.cgImage("title_logo") {
                    Image(decorative: logo, scale: 1).interpolation(.medium).resizable().frame(width: 291.2, height: 89.6)
                        .padding(.top, 16).frame(maxHeight: .infinity, alignment: .top)
                        .accessibilityLabel("Inn the Night").accessibilityAddTraits(.isHeader)
                }
                VStack(alignment: .leading, spacing: 3) {
                    if meta.showsReputation { Text("등불 \(meta.lanterns) · 평판 \(meta.reputation)").font(InnFont.ui(13)) }
                    if JourneyState.clearCount > 0 { Text("아침 \(JourneyState.clearCount)번" + (meta.maxLevel > 0 ? " · 최고 \(meta.maxLevel)단계" : "")).font(InnFont.ui(11)).opacity(0.85) }
                }
                .foregroundColor(Color(hex: 0xFFE2AC)).shadow(color: Color(hex: 0x1B0E1C), radius: 1).shadow(color: Color(hex: 0x1B0E1C), radius: 1)
                .padding(.leading, 64).padding(.top, 14)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading).allowsHitTesting(false)
                HStack(spacing: 16) {
                    if JourneyState.hasSave {
                        Button("이어하기") { resuming = true; diving = true }.buttonStyle(TitleButtonStyle(gold: true, size: 20)).frame(width: 166)
                            .accessibilityIdentifier("title.resume")
                    }
                    Button(JourneyState.hasSave ? "새 여정" : "여정 시작") { JourneyState.clearSave(); resuming = false; diving = true }
                        .buttonStyle(TitleButtonStyle(gold: !JourneyState.hasSave, size: 20)).frame(width: JourneyState.hasSave ? 166 : 230)
                        .accessibilityIdentifier("title.start")
                }
                .frame(height: 46).padding(.bottom, 16).frame(maxHeight: .infinity, alignment: .bottom)
                VStack(spacing: 9) {
                    Button("방명록") { page = .guestbook }.accessibilityIdentifier("title.guestbook")
                    Button("관찰 일지") { page = .bestiary }.accessibilityIdentifier("title.bestiary")
                    Button("옷장") { wardrobe = true }.accessibilityIdentifier("title.wardrobe")
                    Button("설정") { page = .settings }.accessibilityIdentifier("title.settings")
                }
                .buttonStyle(TitleButtonStyle())
                .frame(width: 112, height: 35 * 4 + 9 * 3)
                // 56 keeps clear of the camera hole when the phone is turned the other way
                .padding(.trailing, ins.trailing > 0 ? 56 : 16).padding(.bottom, 16)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottomTrailing)
                if wardrobe {
                    InnModal(title: "옷장", width: 400, close: { wardrobe = false }) {
                        Text("손님들의 새 옷을 준비하고 있어요.").font(InnFont.ui(14)).frame(maxWidth: .infinity, alignment: .leading)
                    }
                }
            }
            .frame(width: fullW, height: fullH)
            .background(Color.black)
            .ignoresSafeArea()
        }
    }

    private var settings: some View {
        ZStack {
            InnBackdrop(kind: .room)
            InnModal(title: "설정", note: "Inn the Night  v\(Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "0.1")", width: 460, close: { page = .title }) {
                InnSettingsRows(motion: true)
            }
        }
    }
}

/// Dark corners of the title: behind the logo, the numbers and the buttons.
private struct TitleShade: View {
    private func pool(_ w: CGFloat, _ h: CGFloat, _ dark: Double) -> some View {
        let c = Color(hex: 0x0C0508)
        return EllipticalGradient(stops: [.init(color: c.opacity(dark), location: 0), .init(color: c.opacity(dark * 0.7), location: 0.45), .init(color: c.opacity(0), location: 1)])
            .frame(width: w, height: h)
    }
    var body: some View {
        ZStack {
            pool(500, 192, 0.78).offset(y: -42).frame(maxHeight: .infinity, alignment: .top)
            pool(300, 88, 0.69).offset(x: -30, y: -22).frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            LinearGradient(colors: [Color(hex: 0x0C0508).opacity(0.69), Color(hex: 0x0C0508).opacity(0)], startPoint: .bottom, endPoint: UnitPoint(x: 0.5, y: 0.74))
        }
    }
}
