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
    @State private var choosing = false         // the window for how hard the new journey is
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
                    if TestMode.available, TestMode.shot == nil, !wardrobe, !choosing {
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
        case "night": choosing = true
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
            let picture = concert && TestMode.available ? TitlePicture.six : TitlePicture.inn
            let meta = MetaProgress.load()
            ZStack {
                TitleStage(picture: picture, still: reduceMotion || systemReduceMotion).id(picture.name).accessibilityHidden(true)
                TitleShade().allowsHitTesting(false)
                if let logo = PixelArt.cgImage("title_logo") {
                    // Signboard logo (assets/title/stage/title_logo_inn.png, 1376 x 765): 34% of the screen height, kept to its own ratio.
                    let logoH = min(fullH * 0.34, 140)
                    Image(decorative: logo, scale: 1).interpolation(.high).resizable()
                        .frame(width: logoH * CGFloat(logo.width) / CGFloat(logo.height), height: logoH)
                        .padding(.top, 5).frame(maxHeight: .infinity, alignment: .top)
                        .accessibilityLabel("Inn the Night").accessibilityAddTraits(.isHeader)
                }
                VStack(alignment: .leading, spacing: 3) {
                    if meta.showsLanterns {
                        HStack(spacing: 4) { KitGlyph(name: "kit_icon_lantern"); Text("\(meta.lanterns)").font(InnFont.ui(13, bold: true)) }
                            .accessibilityElement(children: .ignore).accessibilityLabel("등불 \(meta.lanterns)")
                    }
                    if JourneyState.clearCount > 0 { Text("새벽 맞이 \(JourneyState.clearCount)번" + (meta.bestCleared > 0 ? " · 난이도 \(meta.bestCleared) 완주" : "")).font(InnFont.ui(11)).opacity(0.85) }
                    if let h = meta.honour { Text(h).font(InnFont.ui(12, bold: true)) }
                }
                .foregroundColor(Color(hex: 0xFFE2AC)).shadow(color: Color(hex: 0x1B0E1C), radius: 1).shadow(color: Color(hex: 0x1B0E1C), radius: 1)
                .padding(.leading, ins.leading > 0 ? 64 : 18).padding(.top, 12)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading).allowsHitTesting(false)
                // The menu sits in the corner; the way into the night is centred, or as far right as the menu lets it.
                let saved = JourneyState.hasSave, narrow = fullW < 700
                let menuEdge: CGFloat = ins.trailing > 0 ? 18 : 10, menuW = TitleMenuButton.size.width * 4 + TitleMenuButton.gap * 3
                let wide: CGFloat = saved ? (narrow ? 140 : 156) : (narrow ? 210 : 230), second: CGFloat = narrow ? 114 : 156, space: CGFloat = narrow ? 8 : 12
                let row = saved ? wide + space + second : wide
                HStack(spacing: space) {
                    if saved {
                        Button("이어하기") { resuming = true; diving = true }.buttonStyle(TitleButtonStyle(gold: true)).frame(width: wide)
                            .accessibilityIdentifier("title.resume")
                    }
                    Button(saved ? "새 여정" : "여정 시작") { if meta.journeys > 0 { choosing = true } else { newJourney() } }
                        .buttonStyle(TitleButtonStyle(gold: !saved, size: saved && narrow ? 17 : 20)).frame(width: saved ? second : wide)
                        .accessibilityIdentifier("title.start")
                }
                .frame(height: 50).padding(.bottom, 14).frame(maxHeight: .infinity, alignment: .bottom)
                .offset(x: min(0, fullW / 2 - menuEdge - menuW - 10 - row / 2))
                HStack(spacing: TitleMenuButton.gap) {
                    TitleMenuButton(art: "guestbook", name: "방명록") { page = .guestbook }.accessibilityIdentifier("title.guestbook")
                    TitleMenuButton(art: "bestiary", name: "관찰 일지") { page = .bestiary }.accessibilityIdentifier("title.bestiary")
                    TitleMenuButton(art: "wardrobe", name: "옷장") { wardrobe = true }.accessibilityIdentifier("title.wardrobe")
                    TitleMenuButton(art: "settings", name: "설정") { page = .settings }.accessibilityIdentifier("title.settings")
                }
                .padding(.trailing, menuEdge).padding(.bottom, 10)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottomTrailing)
                if wardrobe {
                    InnModal(title: "옷장", width: 400, close: { wardrobe = false }) {
                        Text("손님들의 새 옷을 준비하고 있어요.").font(InnFont.ui(14)).frame(maxWidth: .infinity, alignment: .leading)
                    }
                }
                if choosing { NightChoice(close: { choosing = false }) { choosing = false; newJourney() } }
            }
            .frame(width: fullW, height: fullH)
            .background(Color.black)
            .ignoresSafeArea()
        }
    }

    private func newJourney() { JourneyState.clearSave(); resuming = false; diving = true }

    private var settings: some View {
        ZStack {
            InnBackdrop(kind: .room)
            InnModal(title: "설정", note: "Inn the Night  v\(Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "0.1")", width: 460, close: { page = .title }) {
                InnSettingsRows(motion: true)
            }
        }
    }
}

/// How hard the new journey is (docs/game/04 §1): one stage at a time between two arrows. 등불 open the next one here.
private struct NightChoice: View {
    let close: () -> Void
    let start: () -> Void
    @State private var meta: MetaProgress
    @State private var shown: Int
    @State private var asking = false

    init(close: @escaping () -> Void, start: @escaping () -> Void) {
        self.close = close; self.start = start
        let m = MetaProgress.load()
        _meta = State(initialValue: m); _shown = State(initialValue: TestMode.shot == nil ? min(m.level, m.maxLevel) : UserDefaults.standard.integer(forKey: "inn.testLevel"))
    }

    private var open: Bool { shown <= meta.maxLevel }
    private var next: Bool { shown == meta.maxLevel + 1 }
    private var price: Int { MetaProgress.levelPrice(shown) ?? 0 }
    private var info: NightLevel { NightLevel.of(shown) }
    private var name: String { NightLevel.title(shown) }

    private func arrow(_ text: String, _ step: Int, _ label: String) -> some View {
        let on = (0...MetaProgress.levelCap).contains(shown + step)
        return InnButton(title: text, enabled: on) { shown += step }.accessibilityLabel(label).accessibilityIdentifier(step < 0 ? "night.prev" : "night.next")
    }

    var body: some View {
        ZStack {
            InnModal(title: "어떤 밤을 보낼까요?", note: "가진 등불 \(meta.lanterns)개", width: 680, close: close) {
                VStack(spacing: 10) {
                    HStack(spacing: 12) {
                        arrow("◀", -1, "더 쉬운 밤")
                        card
                        arrow("▶", 1, "더 어려운 밤")
                    }
                    HStack(spacing: 6) {
                        ForEach(0...MetaProgress.levelCap, id: \.self) { i in
                            Rectangle().fill(i == shown ? InnInk.picked : InnInk.cream.opacity(i <= meta.maxLevel ? 0.6 : 0.2)).frame(width: 8, height: 8).rotationEffect(.degrees(45))
                        }
                    }
                    .frame(maxWidth: .infinity).accessibilityHidden(true)
                    main.frame(maxWidth: .infinity)
                }
            }
            if asking {
                InnAsk(title: "난이도 \(shown)을 해금할까요?", text: "등불 \(price)개를 씁니다. 지금 \(meta.lanterns)개를 가지고 있어요.\n한 번 열면 계속 남습니다.", yes: "해금하기", cancel: { asking = false }) {
                    asking = false
                    var m = meta
                    if m.openLevel() { m.level = m.maxLevel; m.save(); meta = m; InnSound.play("lantern", volume: 0.7) }
                }
            }
        }
    }

    /// What is new on this level: enemies on red, what the player gets on green.
    private func column(_ title: String, _ lines: [String], _ ink: Color, _ back: Color) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            HStack(spacing: 6) {
                Text(title).font(InnFont.ui(12, bold: true)).foregroundColor(ink)
                if shown > 1 { Text("이전 단계 효과 포함").font(InnFont.ui(11)).opacity(0.75).lineLimit(1).minimumScaleFactor(0.8) }
            }
            ForEach(lines, id: \.self) { Text(glued($0)).font(InnFont.ui(12)).fixedSize(horizontal: false, vertical: true) }
        }
        .padding(.horizontal, 10).padding(.vertical, 8).frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading).background(KitBox(fill: back))
    }

    private var card: some View {
        VStack(spacing: 5) {
            HStack(spacing: 6) {
                if !open { PixelIcon(name: "hud_seal", size: 20) }
                Text(name).font(InnFont.ui(19, bold: true)).foregroundColor(open ? InnInk.picked : InnInk.cream.opacity(0.75))
            }
            Text(info.say).font(InnFont.ui(12)).opacity(0.85)
            HStack(spacing: 8) {
                column("적 강화", info.foe.isEmpty ? ["없음"] : info.foe, Color(hex: 0xFF9C86), Color(hex: 0x4A1A1E).opacity(0.75))
                column("추가 보상", info.gain + ["등불 ×" + String(format: "%g", info.lanterns)], Color(hex: 0xA8E0A0), Color(hex: 0x1E3A26).opacity(0.8))
            }
            if !open {
                if next {
                    HStack(spacing: 8) {
                        PixelImage(name: "kit_icon_lantern", unit: 0.5)
                        KitGauge(ratio: Double(meta.lanterns) / Double(max(1, price))).frame(width: 160)
                        Text("등불 \(min(meta.lanterns, price)) / \(price)").font(InnFont.ui(12, bold: true)).foregroundColor(Color(hex: 0xFFE2AC))
                    }
                } else { Text("앞 단계를 먼저 열어 주세요 · 등불 \(price)").font(InnFont.ui(12)).foregroundColor(InnInk.cream.opacity(0.7)) }
            }
        }
        .foregroundColor(InnInk.cream)
        .padding(14).frame(maxWidth: .infinity, minHeight: 196, maxHeight: 196).background(Skin("ui_card_wood"))
        .accessibilityElement(children: .combine)
    }

    @ViewBuilder private var main: some View {
        if open {
            InnButton(title: "이 밤으로 출발", kind: .primary) {
                var m = meta; m.level = shown; m.save(); start()
            }.accessibilityIdentifier("night.start")
        } else {
            InnButton(title: "해금하기", kind: .primary, enabled: next && meta.lanterns >= price) { asking = true }.accessibilityIdentifier("night.open")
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
