import SwiftUI

/// The screen side of 첫 판 안내 (docs/game/22 §5, docs/game/24 §3).
/// Every step opens as a window that stops the game: dimmed screen, Lumière's line, 건너뛰기 and 알겠어요.
/// Read-only steps end at 알겠어요; action steps shrink to a one-line hint until the player does the thing.
/// Temporary look: drawn with the parts we already have (InnModal, InnButton, InnAsk). When the UI kit arrives only the drawing changes.
/// Action steps after 알겠어요: TutorialSpotlight dims the screen except the views tagged `.tutorialTarget(step)` and only lets taps through there.
final class TutorialGuide: ObservableObject {
    @Published private(set) var current: TutorialStep? {
        didSet { if let current, current != oldValue { PlayLog.mark("guide.show", current.rawValue) } }
    }
    /// The action step whose window was read; it now shows as a hint line. Not saved: after a restart the window comes once more.
    @Published private(set) var briefed: TutorialStep?
    private let flow: TutorialFlow

    init(sandbox: Bool = TestMode.on) {
        flow = TutorialFlow(sandbox: sandbox)
        if let from = TestMode.guideFrom { for s in TutorialStep.allCases.prefix(while: { $0 != from }) { flow.complete(s) } }
        current = flow.current
        // QA: `-guideHint` opens that action step already read, i.e. as its hint line with the spotlight (Debug only).
        if let from = TestMode.guideFrom, !from.needsAck, ProcessInfo.processInfo.arguments.contains("-guideHint") { briefed = from }
    }

    /// True while the step's window is up, i.e. the game should be stopped.
    func holds(_ step: TutorialStep) -> Bool { current == step && briefed != step }

    /// 알겠어요 on the window.
    func ack(_ step: TutorialStep) {
        guard current == step else { return }
        if step.needsAck { complete(step) } else { briefed = step }
    }

    /// Only the step being taught moves the flow (TutorialFlow.complete), so calling this early or twice is harmless.
    func complete(_ step: TutorialStep) {
        if flow.complete(step) { PlayLog.mark("guide.done", step.rawValue); current = flow.current; briefed = nil }
    }

    func skipAll() {
        if let current { PlayLog.mark("guide.skip", current.rawValue) }
        flow.skipAll(); current = nil; briefed = nil; tip = nil
    }

    // MARK: first tips (docs/game/22 §3)
    /// The tip on the screen now. It does not stop the game and takes no tap but its own.
    @Published private(set) var tip: FirstTip?
    /// Shows the tip if it was never shown; marks it shown at once, so a restart in the middle does not bring it back.
    func offer(_ t: FirstTip) {
        guard !TestMode.noTips, tip == nil, flow.tipShown(t) else { return }
        tip = t
    }
    func closeTip() { tip = nil }
}

// MARK: spotlight (docs/game/23 §3): only the place being taught is lit and can be pressed.
/// Views that the current action step points at. A step can light more than one place (the cards and the confirm button).
struct TutorialTargetsKey: PreferenceKey {
    static var defaultValue: [TutorialStep: [Anchor<CGRect>]] = [:]
    static func reduce(value: inout [TutorialStep: [Anchor<CGRect>]], nextValue: () -> [TutorialStep: [Anchor<CGRect>]]) {
        value.merge(nextValue()) { $0 + $1 }
    }
}
/// True while a window of the screen itself is open (InnModal: details, 가진 것, 손님 정보). The spotlight steps aside then,
/// so its buttons can always be pressed.
struct TutorialQuietKey: PreferenceKey {
    static var defaultValue = false
    static func reduce(value: inout Bool, nextValue: () -> Bool) { value = value || nextValue() }
}
extension View {
    /// Marks this view as a place the step lights up.
    func tutorialTarget(_ step: TutorialStep) -> some View {
        anchorPreference(key: TutorialTargetsKey.self, value: .bounds) { [step: [$0]] }
    }
    func tutorialQuiet() -> some View { preference(key: TutorialQuietKey.self, value: true) }
}

/// Dim with holes. Taps on the dim are eaten; taps inside a hole reach the screen below. No holes = nothing is drawn and nothing
/// is blocked: a screen that forgot its tag must never lock the player in.
struct TutorialSpotlight: View {
    let holes: [CGRect]
    var hand: UnitPoint? = nil      // finger tip, as a share of the first lit place
    var body: some View {
        GeometryReader { g in
            let lit = holes.map { $0.insetBy(dx: -6, dy: -6) }
            let dim = Self.dim(Path(CGRect(origin: .zero, size: g.size).insetBy(dx: -400, dy: -400)), minus: lit)
            ZStack(alignment: .topLeading) {
                dim.fill(Color(hex: 0x0B0610).opacity(0.55))
                    .contentShape(dim)
                    .onTapGesture {}                                  // eat the tap: only the lit places answer
                    .accessibilityHidden(true)
                ForEach(lit.indices, id: \.self) { i in
                    Skin("kit_focus", inset: 10)          // UI 시트 4 gold focus frame
                        .frame(width: lit[i].width, height: lit[i].height)
                        .offset(x: lit[i].minX, y: lit[i].minY)
                        .allowsHitTesting(false)
                }
                if let first = lit.first, let hand { TutorialHand().offset(x: min(first.minX + first.width * hand.x, g.size.width - 50), y: min(first.minY + first.height * hand.y, g.size.height - 54)).allowsHitTesting(false) }
            }
        }
        .transition(.opacity)
    }
    /// The screen minus the union of the holes, so two holes that touch do not cancel each other out (even-odd would).
    static func dim(_ screen: Path, minus holes: [CGRect]) -> Path {
        guard let first = holes.first else { return screen }
        let union = holes.dropFirst().reduce(CGPath(rect: first, transform: nil)) { $0.union(CGPath(rect: $1, transform: nil)) }
        return Path(screen.cgPath.subtracting(union))
    }
}

/// UI 시트 4 kit_hand (22×24 dots, ×2): sits at the lower right of the lit place and points up-left at it, nodding a little.
struct TutorialHand: View {
    /// Only where the spot itself is the lesson (a slot of the board). Among guests, cards and goods a finger on the first one
    /// read as "take this one" (대표 2026-12-26), so there the gold frame alone shows where to choose.
    static func spot(_ step: TutorialStep) -> UnitPoint? {
        step == .placement ? UnitPoint(x: 0.255, y: 0.14) : nil      // right half of the first slot
    }
    @State private var tap = false
    @Environment(\.accessibilityReduceMotion) private var still
    var body: some View {
        PixelImage(name: "kit_hand", unit: 2)
            .offset(x: tap ? -3 : 0, y: tap ? -3 : 0)
            .onAppear { guard !still else { return }; withAnimation(.easeInOut(duration: 0.5).repeatForever(autoreverses: true)) { tap = true } }
            .accessibilityHidden(true)
    }
}

/// A first tip: one low band, words left and button right. The game goes on; it closes on 알겠어요 or when its screen goes away.
/// 문 고르기: on the bare wall between the signs and the doors. Elsewhere: over the title bar, short of the gold badge, so no card is covered.
struct FirstTipCard: View {
    let tip: FirstTip
    var width: CGFloat = 560
    var inline = false          // narrow phones: the title leads the first of two lines, so the band stays one title bar high
    let close: () -> Void
    var body: some View {
        HStack(alignment: .center, spacing: 12) { words; InnButton(title: TutorialWords.ack, action: close).fixedSize() }
        .padding(.horizontal, 16).padding(.vertical, inline ? 5 : 8)
        .frame(width: width, alignment: .leading)
        .background(Skin("kit_panel_sq", inset: 10))      // the low band has no room for the thick rim
        .accessibilityElement(children: .contain)
        .transition(.move(edge: .trailing).combined(with: .opacity))
    }
    private var words: some View {
        let gold = InfoInk.gold
        return VStack(alignment: .leading, spacing: 3) {
            if inline {
                (Text(tip.title + "  ").font(InnFont.ui(13, bold: true)).foregroundColor(gold) + Text(tip.text).font(InnFont.ui(13)).foregroundColor(InnInk.cream))
                    .lineSpacing(2).fixedSize(horizontal: false, vertical: true)
            } else {
            Text(tip.title).font(InnFont.ui(14, bold: true)).foregroundColor(gold).accessibilityAddTraits(.isHeader)
            Text(tip.text).font(InnFont.ui(13)).foregroundColor(InnInk.cream).lineSpacing(2).fixedSize(horizontal: false, vertical: true)
            }
        }.frame(maxWidth: .infinity, alignment: .leading)
    }
}

/// Lumière's guide. `hint` = the window was read: only a line at the top that lets every tap through.
struct TutorialCoach: View {
    let step: TutorialStep
    let hint: Bool
    var lit: [CGRect] = []          // read steps: what the line talks about stays visible through the window's dim
    let ack: () -> Void
    let skip: () -> Void
    @State private var asking = false

    var body: some View {
        ZStack {
            if hint {
                // Docked in the 48pt title bar (InnScaffold), not under it: at 56pt it covered the top row of every panel
                // (grade plates of shop and reward cards, guest card headers). The right side stays clear for the gold badge.
                HStack(spacing: 5) { GuestIdleSprite(id: "innkeeper", height: 38).frame(width: 44, height: 44).background(KitBox()); hintLine; Spacer(minLength: 0) }
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
                    .padding(.top, 3).padding(.leading, 12).padding(.trailing, 148)
                    .allowsHitTesting(false)
            } else if asking {
                InnAsk(title: TutorialWords.askTitle, text: TutorialWords.askText, yes: TutorialWords.askYes, no: TutorialWords.askNo,
                       cancel: { asking = false }, confirm: { asking = false; skip() })
            } else {
                window
            }
        }
        .id("\(step.rawValue)-\(hint)")
        .transition(.opacity)
        .transformPreference(TutorialQuietKey.self) { $0 = false }      // its own window is not a window of the screen
    }

    /// The stopping window. The dim behind takes every tap, so nothing moves until 알겠어요 or 건너뛰기.
    private var window: some View {
        InnModal(title: TutorialWords.title, width: 440, holes: lit) {
            VStack(alignment: .leading, spacing: 16) {
                Text(step.line).font(InnFont.ui(16, bold: true)).foregroundColor(InnInk.cream)
                    .lineSpacing(3).fixedSize(horizontal: false, vertical: true)
                HStack(spacing: 12) {
                    InnButton(title: TutorialWords.skip, wide: true) { asking = true }
                    InnButton(title: TutorialWords.ack, kind: .primary, wide: true, action: ack)
                }
            }.frame(maxWidth: .infinity, alignment: .leading)
        }
        .accessibilityElement(children: .contain)
        .accessibilityLabel(TutorialWords.speaker + " 안내")
    }

    private var hintLine: some View {
        (Text(TutorialWords.speaker + "  ").font(InnFont.ui(12, bold: true)).foregroundColor(InfoInk.gold)
            + Text(step.line).font(InnFont.ui(14, bold: true)).foregroundColor(InnInk.cream))
            .lineSpacing(1).multilineTextAlignment(.leading).lineLimit(2).minimumScaleFactor(0.85)
            .frame(maxWidth: .infinity, minHeight: 34, maxHeight: 34, alignment: .leading)
            .padding(.horizontal, 14).padding(.vertical, 5)
            .background(SideBubble())
            .frame(maxWidth: 660)
    }
}

// MARK: 단계별 도달 기록 (TestFlight, docs/game/25 §4)
/// Where a tester got to: tutorial windows shown and finished, skips, nights reached, how the journey ended.
/// Kept on the device only (Application Support/playlog.txt, at most 2,000 lines). Nothing is sent anywhere;
/// the tester sends the file from 설정 → 테스트 기록 보내기. Only TestFlight and Debug builds write or show it.
enum PlayLog {
    static let on: Bool = {
        #if DEBUG
        return true
        #else
        return Bundle.main.appStoreReceiptURL?.lastPathComponent == "sandboxReceipt"
        #endif
    }()
    static var file: URL {
        let dir = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        return dir.appendingPathComponent("playlog.txt")
    }
    private static let stamp: ISO8601DateFormatter = { let f = ISO8601DateFormatter(); f.formatOptions = [.withInternetDateTime]; return f }()

    /// One line: time, event, detail. Events: guide.show / guide.done / guide.skip, journey.start, night, journey.end.
    static func mark(_ event: String, _ detail: String = "") {
        guard on, !TestMode.on else { return }
        let line = "\(stamp.string(from: Date()))\t\(event)\t\(detail)\n"
        var text = (try? String(contentsOf: file, encoding: .utf8)) ?? ""
        text += line
        let lines = text.split(separator: "\n", omittingEmptySubsequences: true)
        if lines.count > 2000 { text = lines.suffix(2000).joined(separator: "\n") + "\n" }
        try? text.write(to: file, atomically: true, encoding: .utf8)
    }

    /// What is shared: the build, then every line.
    static func export() -> String {
        let v = Bundle.main.infoDictionary
        let head = "PickyGuestsInn \(v?["CFBundleShortVersionString"] as? String ?? "?") (\(v?["CFBundleVersion"] as? String ?? "?"))\n"
        return head + ((try? String(contentsOf: file, encoding: .utf8)) ?? "기록 없음\n")
    }
}
