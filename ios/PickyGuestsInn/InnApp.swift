import Combine
import SpriteKit
import SwiftUI

@main
struct InnApp: App {
    var body: some Scene {
        WindowGroup {
            InnRoot()
                .preferredColorScheme(.dark)
                .persistentSystemOverlays(.hidden)
        }
    }
}

private let plum = Color(red: 0.10, green: 0.08, blue: 0.15)
private let gold = Color(red: 0.95, green: 0.80, blue: 0.60)

struct InnRoot: View {
    private enum Page { case title, run, battle, night, guestbook, bestiary, practice, settings }

    @State private var page = ProcessInfo.processInfo.arguments.contains("-battle") ? Page.battle : Page.title
    @State private var tutorial = false
    @AppStorage("inn.reduceMotion") private var reduceMotion = false
    @AppStorage(InnSound.musicKey) private var musicOn = true
    @AppStorage(InnSound.effectsKey) private var effectsOn = true
    @Environment(\.accessibilityReduceMotion) private var systemReduceMotion
    @Environment(\.scenePhase) private var scenePhase

    var body: some View {
        ZStack {
            innNight.ignoresSafeArea()
            switch page {
            case .title: title
            case .run: RunScreen(back: { page = .title })
            case .battle: BattleScreen(back: { page = .title })
            case .night: NightScreen(tutorial: tutorial, back: { page = .settings })
            case .guestbook: GuestbookScreen(back: { page = .title })
            case .bestiary: BestiaryScreen(back: { page = .title })
            case .practice: PracticeScreen(back: { page = .settings })
            case .settings: settings
            }
        }
        .statusBarHidden()
        .onAppear { InnSound.music(.title) }
        .onChange(of: page) { next in
            if next != .run && next != .battle { InnSound.music(.title) }
        }
        .onChange(of: musicOn) { _ in InnSound.refreshMusic() }
        .onChange(of: scenePhase) { phase in
            if phase == .active { InnSound.resumeMusic() }
        }
    }

    private var title: some View {
        GeometryReader { proxy in
            let ins = proxy.safeAreaInsets
            let fullW = proxy.size.width + ins.leading + ins.trailing
            let fullH = proxy.size.height + ins.top + ins.bottom
            let unit = max(fullW / 672, fullH / 378)
            let x0 = (fullW - 672 * unit) / 2
            let y0 = (fullH - 378 * unit) / 2
            ZStack(alignment: .topLeading) {
                TitleKeyhole(still: reduceMotion || systemReduceMotion, unit: unit, x0: x0, y0: y0)
                    .accessibilityHidden(true)
                VStack(spacing: 8) {
                    Button("여정 시작") { page = .battle }
                        .buttonStyle(WoodButtonStyle(large: true))
                        .accessibilityIdentifier("title.start")
                    HStack(spacing: 8) {
                        Button("방명록") { page = .guestbook }.accessibilityIdentifier("title.guestbook")
                        Button("관찰 일지") { page = .bestiary }.accessibilityIdentifier("title.bestiary")
                    }
                    .buttonStyle(WoodButtonStyle())
                    Button("설정") { page = .settings }
                        .buttonStyle(WoodButtonStyle())
                        .frame(width: 187 * unit * 0.5)
                }
                .frame(width: 187 * unit)
                .offset(x: max(x0 + 31 * unit, ins.leading + 16), y: max(y0 + 118 * unit, ins.top + 8))
                Color.clear.accessibilityLabel("Inn the Night").accessibilityAddTraits(.isHeader).frame(width: 1, height: 1)
            }
            .frame(width: fullW, height: fullH, alignment: .topLeading)
            .background(innNight)
            .ignoresSafeArea()
        }
    }

    private var settings: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("설정").nightText(20, bold: true)
            Toggle(isOn: $reduceMotion) { Text("화면 움직임 줄이기").nightText(14) }
                .tint(Color(red: 0.95, green: 0.70, blue: 0.35))
            Toggle(isOn: $musicOn) { Text("배경 음악").nightText(14) }
                .tint(Color(red: 0.95, green: 0.70, blue: 0.35))
            Toggle(isOn: $effectsOn) { Text("효과음").nightText(14) }
                .tint(Color(red: 0.95, green: 0.70, blue: 0.35))
            Text("연습").nightText(14, bold: true).padding(.top, 6)
            HStack(spacing: 8) {
                Button("첫날 밤 연습") { tutorial = true; page = .night }
                Button("조합 연습") { page = .practice }.accessibilityIdentifier("title.practice")
            }
            .buttonStyle(WoodButtonStyle())
            Button("타이틀로") { page = .title }
                .buttonStyle(WoodButtonStyle())
                .frame(width: 150)
                .padding(.top, 6)
        }
        .frame(maxWidth: 380)
        .padding(24)
    }
}

/// Keyhole title: scene (lantern breathes, fireflies on the path, stars twinkle) behind the door frame, keeper and logo.
private struct TitleKeyhole: View {
    var still: Bool
    let unit: CGFloat, x0: CGFloat, y0: CGFloat

    var body: some View {
        ZStack(alignment: .topLeading) {
            layer("title_scene")
            TimelineView(.animation(minimumInterval: 1.0 / 12, paused: still)) { clock in
                let time = still ? 0 : clock.date.timeIntervalSinceReferenceDate.truncatingRemainder(dividingBy: 600)
                Canvas { context, _ in
                    func spot(_ x: Double, _ y: Double) -> CGPoint { CGPoint(x: x0 + CGFloat(x) * unit, y: y0 + CGFloat(y) * unit) }
                    for (i, light) in [(340.0, 150.0, 40.0), (358.0, 168.0, 14.0)].enumerated() {
                        let beat = sin(time * (1.5 + Double(i) * 0.4) + Double(i)) * 0.5 + 0.5
                        let c = spot(light.0, light.1), r = CGFloat(light.2) * unit
                        let glow = Gradient(colors: [Color.orange.opacity(0.10 + beat * 0.10), .clear])
                        context.fill(Path(ellipseIn: CGRect(x: c.x - r, y: c.y - r, width: r * 2, height: r * 2)),
                                     with: .radialGradient(glow, center: c, startRadius: 0, endRadius: r))
                    }
                    for i in 0..<14 {
                        let twinkle = max(0, sin(time * 1.1 + Double(i) * 2.3))
                        guard twinkle > 0.6 else { continue }
                        let p = spot(Double(250 + (i * 61) % 175), Double(8 + (i * 29) % 60))
                        context.fill(Path(CGRect(x: p.x, y: p.y, width: unit, height: unit)), with: .color(Color(red: 1, green: 0.96, blue: 0.68).opacity(twinkle)))
                    }
                    for i in 0..<9 {
                        let phase = time * 0.45 + Double(i) * 1.7
                        let glow = max(0, sin(phase * 1.3)) * 0.9
                        guard glow > 0.05 else { continue }
                        let p = spot((250 + Double((i * 41) % 150) + sin(phase * 0.7) * 8).rounded(), (250 + Double((i * 23) % 70) + cos(phase) * 5).rounded())
                        context.fill(Path(CGRect(x: p.x, y: p.y, width: unit, height: unit)), with: .color(Color(red: 1, green: 0.93, blue: 0.55).opacity(glow)))
                    }
                }
            }
            layer("title_door")
            sprite("title_keeper", x: 416, y: 53, w: 246, h: 328)
            // keeper's own lantern (474,227), drawn above the sprite so the glow is visible
            TimelineView(.animation(minimumInterval: 1.0 / 12, paused: still)) { clock in
                let time = still ? 0 : clock.date.timeIntervalSinceReferenceDate.truncatingRemainder(dividingBy: 600)
                Canvas { context, _ in
                    let beat = sin(time * 1.9 + 0.7) * 0.5 + 0.5
                    let c = CGPoint(x: x0 + 474 * unit, y: y0 + 227 * unit), r = 30 * unit
                    let glow = Gradient(colors: [Color(red: 1, green: 0.78, blue: 0.4).opacity(0.22 + beat * 0.16), .clear])
                    context.fill(Path(ellipseIn: CGRect(x: c.x - r, y: c.y - r, width: r * 2, height: r * 2)),
                                 with: .radialGradient(glow, center: c, startRadius: 0, endRadius: r))
                }
            }
            sprite("title_logo", x: 31, y: 43, w: 187, h: nil)
        }
    }

    private func layer(_ name: String) -> some View { sprite(name, x: 0, y: 0, w: 672, h: 378) }

    @ViewBuilder private func sprite(_ name: String, x: Double, y: Double, w: Double, h: Double?) -> some View {
        if let img = PixelArt.cgImage(name) {
            let height = h ?? w * Double(img.height) / Double(img.width)
            Image(decorative: img, scale: 1).interpolation(.none).resizable()
                .frame(width: w * unit, height: height * unit)
                .offset(x: x0 + x * unit, y: y0 + y * unit)
        }
    }
}

/// Title backdrop: the inn yard at night with four resting guests, a breathing lantern and fireflies.
/// Everything is placed in the background art's pixels (672 x 378).
private struct TitleYard: View {
    var still: Bool

    private static let lights: [(x: Double, y: Double, r: Double)] = [
        (519, 161, 46), (424, 172, 16), (569, 174, 20), (502, 101, 15), (421, 120, 11), (589, 120, 11), (489, 190, 18)
    ]
    /// Where guests stand in the yard, filled in this order; drawn back to front.
    private static let spots: [(x: Double, y: Double)] = [
        (372, 266), (432, 262), (548, 252), (610, 262), (470, 286), (400, 292), (528, 290), (640, 284)
    ]
    /// Guests seen off most recently come back to rest in the yard; until there are four, old friends fill in.
    private static var guests: [(guest: Guest, x: Double, y: Double)] {
        var cast = Array(InnRecord.recentFarewells.prefix(spots.count))
        for friend in [Guest.giant, .hunt, .dragon, .rabbit] where cast.count < 4 && !cast.contains(friend) {
            cast.append(friend)
        }
        return zip(cast, spots).map { (guest: $0, x: $1.x, y: $1.y) }.sorted { $0.y < $1.y }
    }
    let cast = TitleYard.guests

    var body: some View {
        GeometryReader { proxy in
            let ins = proxy.safeAreaInsets
            let fullW = proxy.size.width + ins.leading + ins.trailing
            let fullH = proxy.size.height + ins.top + ins.bottom
            let unit = max(fullW / 672, fullH / 378)
            let x0 = (fullW - 672 * unit) / 2
            let y0 = (fullH - 378 * unit) / 2
            ZStack(alignment: .topLeading) {
                if let yard = PixelArt.cgImage("title_bg") {
                    Image(decorative: yard, scale: 1).interpolation(.none).resizable()
                        .frame(width: 672 * unit, height: 378 * unit)
                        .offset(x: x0, y: y0)
                }
                TimelineView(.animation(minimumInterval: 1.0 / 12, paused: still)) { clock in
                    let time = still ? 0 : clock.date.timeIntervalSinceReferenceDate.truncatingRemainder(dividingBy: 600)
                    Canvas { context, _ in
                        func spot(_ x: Double, _ y: Double) -> CGPoint { CGPoint(x: x0 + CGFloat(x) * unit, y: y0 + CGFloat(y) * unit) }
                        for (i, light) in Self.lights.enumerated() {
                            let beat = sin(time * (1.7 + Double(i) * 0.21) + Double(i)) * 0.5 + 0.5
                            let center = spot(light.x, light.y)
                            let radius = CGFloat(light.r) * unit
                            let glow = Gradient(colors: [Color.orange.opacity(0.16 + beat * 0.10), .clear])
                            context.fill(Path(ellipseIn: CGRect(x: center.x - radius, y: center.y - radius, width: radius * 2, height: radius * 2)),
                                         with: .radialGradient(glow, center: center, startRadius: 0, endRadius: radius))
                        }
                        for (i, stay) in cast.enumerated() {
                            guard let cel = InnArt.cel(stay.guest, 0) else { continue }
                            let bob: CGFloat = Int(time / 0.7 + Double(i) * 0.35) % 2 == 0 ? 0 : 1
                            let feet = spot(stay.x, stay.y)
                            let width = cel.size.width / 2 * unit, height = cel.size.height / 2 * unit
                            let box = CGRect(x: feet.x - cel.anchor / 2 * unit, y: feet.y - height + bob * unit, width: width, height: height - bob * unit)
                            context.fill(Path(ellipseIn: CGRect(x: feet.x - 14 * unit, y: feet.y - 3 * unit, width: 28 * unit, height: 5 * unit)),
                                         with: .color(.black.opacity(0.35)))
                            context.draw(Image(decorative: cel.texture.cgImage(), scale: 1).interpolation(.none), in: box)
                        }
                        for i in 0..<12 {
                            let phase = time * 0.45 + Double(i) * 1.7
                            let glow = max(0, sin(phase * 1.3)) * 0.9
                            guard glow > 0.05 else { continue }
                            let x = 140 + Double((i * 53) % 300) + sin(phase * 0.7) * 10
                            let y = 210 + Double((i * 37) % 110) + cos(phase) * 6
                            let p = spot(x.rounded(), y.rounded())
                            context.fill(Path(CGRect(x: p.x, y: p.y, width: unit, height: unit)),
                                         with: .color(Color(red: 1, green: 0.93, blue: 0.55).opacity(glow)))
                        }
                    }
                }
            }
        }
        .background(innNight)
    }
}

struct InnButtonStyle: ButtonStyle {
    var prominent = false
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(.footnote, design: .default, weight: .semibold))
            .multilineTextAlignment(.center)
            .frame(maxWidth: .infinity, minHeight: 38)
            .padding(.horizontal, 6)
            .foregroundStyle(prominent ? plum : gold)
            .background(prominent ? gold.opacity(configuration.isPressed ? 0.75 : 1) :
                                     Color.white.opacity(configuration.isPressed ? 0.14 : 0.065))
            .overlay(RoundedRectangle(cornerRadius: 6).stroke(gold.opacity(0.25)))
            .clipShape(RoundedRectangle(cornerRadius: 6))
    }
}

private struct NightScreen: View {
    let tutorial: Bool
    let back: () -> Void
    @StateObject private var inn = InnScene()
    @Environment(\.scenePhase) private var appPhase

    var body: some View {
        GeometryReader { size in
            HStack(alignment: .center, spacing: 10) {
                SpriteView(scene: inn)
                    .clipShape(RoundedRectangle(cornerRadius: 9))
                    .aspectRatio(16.0 / 9.0, contentMode: .fit)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .accessibilityLabel("여관의 손님 배치판")
                ScrollView {
                    VStack(alignment: .leading, spacing: 7) {
                        Button("타이틀로", action: back).buttonStyle(InnButtonStyle())
                        Text(heading).font(.headline).foregroundStyle(gold)
                        Text("등불  \(inn.report.health) / \(NightRules.fullHealth)")
                            .font(.caption.monospacedDigit())
                            .accessibilityIdentifier("battle.health")
                        switch inn.phase {
                        case .prepare:
                            preparation
                        case .battle:
                            stats
                            Button(inn.battlePaused ? "계속하기" : "일시정지") { inn.togglePause() }
                                .buttonStyle(InnButtonStyle())
                                .accessibilityIdentifier("battle.pause")
                        case .won, .lost:
                            stats
                            Button("다시 배치") { inn.reset() }
                                .buttonStyle(InnButtonStyle(prominent: true))
                                .accessibilityIdentifier("battle.retry")
                        }
                    }
                    .padding(10)
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
                .background(Color.white.opacity(0.045), in: RoundedRectangle(cornerRadius: 10))
                .frame(width: min(205, size.size.width * 0.31))
            }
            .padding(9)
        }
        .onChange(of: appPhase) { phase in
            if phase != .active, inn.phase == .battle, !inn.battlePaused { inn.togglePause() }
        }
    }

    private var preparation: some View {
        Group {
            Text(tutorial ? "카드를 고르고 빈 러그를 누르세요. 두 범위가 통로에서 겹치면 서리로 늦춘 적을 용이 공격합니다." :
                            "길잡이 불이 꺼진 밤, 손님을 배치해 등불을 지켜요.")
                .font(.caption2)
                .foregroundStyle(.secondary)
            ForEach([Guest.dragon, .giant]) { guest in
                let name = guest.name + (inn.placement[guest].map { " · " + $0.name } ?? "")
                Button(name) { inn.select(guest) }
                    .buttonStyle(InnButtonStyle(prominent: inn.selected == guest))
            }
            Button("추천 배치") { inn.recommend() }
                .buttonStyle(InnButtonStyle())
                .accessibilityIdentifier("battle.recommend")
            Button("밤 시작") { inn.begin() }
                .disabled(!inn.ready)
                .opacity(inn.ready ? 1 : 0.46)
                .buttonStyle(InnButtonStyle(prominent: true))
                .accessibilityIdentifier("battle.start")
        }
    }

    private var heading: String {
        switch inn.phase {
        case .prepare: return tutorial ? "첫날 밤 튜토리얼" : "첫날 · 해 질 무렵"
        case .battle: return "첫날 밤"
        case .won: return "방어 성공"
        case .lost: return "방어 실패"
        }
    }

    private var stats: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text("처치  \(inn.report.killed) / \(NightRules.wave)")
            Text("서리로 늦춘 적  \(inn.report.slowed)")
            Text("등불 타격  \(inn.report.leaked)")
        }
        .font(.caption.monospacedDigit())
        .accessibilityIdentifier("battle.result")
    }
}

private struct PracticeScreen: View {
    let back: () -> Void
    @State private var nextToDragon = false
    @State private var run: TrainingRules?
    @State private var playing = false
    private let pulse = Timer.publish(every: 1.0 / 30, on: .main, in: .common).autoconnect()

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Button("타이틀로", action: back).buttonStyle(InnButtonStyle()).frame(width: 91)
                Text("등불 하나, 다른 이웃").font(.headline).foregroundStyle(gold)
                Spacer()
            }
            GeometryReader { geo in
                let plan = TrainingPlan.arrangement(besideDragon: nextToDragon)
                HStack(spacing: 14) {
                    PracticeBoard(plan: plan, run: run)
                    VStack(alignment: .leading, spacing: 7) {
                        Button("통로 쪽 · D2") { select(false) }
                            .buttonStyle(InnButtonStyle(prominent: !nextToDragon))
                            .accessibilityIdentifier("practice.road")
                        Button("용 옆 · B3") { select(true) }
                            .buttonStyle(InnButtonStyle(prominent: nextToDragon))
                            .accessibilityIdentifier("practice.beside")
                        Text("사냥꾼은 등불에 드러난 적을 조준할 수 있습니다.")
                            .font(.caption)
                        Text(plan.disruptsDragon ? "이웃 효과: 밝은 빛 때문에 용의 불숨결이 멈춥니다." :
                                                   "이웃 효과: 용과 떨어져 있어 불숨결을 쓸 수 있습니다.")
                            .font(.caption)
                            .foregroundStyle(plan.disruptsDragon ? .orange : gold)
                            .accessibilityIdentifier("practice.effect")
                        Button(playing ? "일시정지" : run?.done == true ? "다시 시작" : "웨이브 시작") {
                            if playing { playing = false; return }
                            if run?.done != false { run = TrainingRules(plan: plan) }
                            playing = true
                        }
                        .buttonStyle(InnButtonStyle(prominent: true))
                        .accessibilityIdentifier("practice.start")
                        if let run {
                            Text("탐지 \(run.revealed) · 쇠뇌 \(run.bolts) · 불숨결 \(run.breaths)")
                                .font(.caption2.monospacedDigit())
                            if run.done { Text("방어선 통과 \(run.leaks)마리").font(.caption2) }
                        }
                    }
                    .frame(width: min(210, geo.size.width * 0.32), alignment: .leading)
                }
            }
        }
        .padding(12)
        .onReceive(pulse) { _ in
            guard playing, var next = run else { return }
            next.step(1.0 / 30)
            run = next
            if next.done { playing = false }
        }
    }

    private func select(_ beside: Bool) {
        nextToDragon = beside
        run = nil
        playing = false
    }
}

private struct PracticeBoard: View {
    let plan: TrainingPlan
    let run: TrainingRules?

    var body: some View {
        ZStack {
            if let floor = InnArt.image("floor") {
                Image(uiImage: floor).resizable().scaledToFit().accessibilityHidden(true)
            }
            Canvas { context, size in
                let scale = min(size.width / InnBoard.width, size.height / InnBoard.height)
                let x0 = (size.width - InnBoard.width * scale) / 2
                let y0 = (size.height - InnBoard.height * scale) / 2
                func position(_ p: InnPoint) -> CGPoint { CGPoint(x: x0 + p.x * scale, y: y0 + p.y * scale) }
                let center = position(plan.guide.point), radius = 145 * scale
                let glow = Path(ellipseIn: CGRect(x: center.x - radius, y: center.y - radius,
                                                  width: radius * 2, height: radius * 2))
                context.fill(glow, with: .color(gold.opacity(0.21)))
                context.stroke(glow, with: .color(gold.opacity(0.64)), style: StrokeStyle(lineWidth: 1, dash: [4, 3]))
                for (guest, slot) in [(Guest.hunt, plan.hunter), (.dragon, plan.dragon), (.guide, plan.guide)] {
                    let p = position(slot.point)
                    let firing = run?.projectiles.contains(where: { $0.guest == guest }) == true
                    if let cel = InnArt.cel(guest, guest == .guide ? 2 : firing ? (guest == .hunt ? 3 : 2) : 0) {
                        let sprite = Image(decorative: cel.texture.cgImage(), scale: 1).interpolation(.none)
                        context.draw(sprite, in: CGRect(x: p.x - cel.anchor * scale, y: p.y - cel.size.height * scale,
                                                        width: cel.size.width * scale, height: cel.size.height * scale))
                    }
                    context.draw(Text(slot.name).font(.caption2.bold()).foregroundColor(.white),
                                 at: CGPoint(x: p.x, y: p.y + 10))
                }
                if let run {
                    for enemy in run.enemies {
                        let p = position(enemy.point)
                        let body = CGRect(x: p.x - 13 * scale, y: p.y - 30 * scale, width: 26 * scale, height: 30 * scale)
                        if enemy.visible, let slime = InnArt.texture("slime_idle_01", crop: CGRect(x: 141, y: 194, width: 232, height: 272)) {
                            context.draw(Image(decorative: slime.cgImage(), scale: 1).interpolation(.none), in: body)
                        } else {
                            context.fill(Path(ellipseIn: body), with: .color(.purple.opacity(0.40)))
                        }
                    }
                    for shot in run.projectiles {
                        let origin = shot.guest == .hunt ? plan.hunter.point : plan.dragon.point
                        let from = InnPoint(x: origin.x, y: origin.y - 38)
                        let to = InnPoint(x: shot.lastPoint.x, y: shot.lastPoint.y - 14)
                        let progress = max(0, 1 - shot.time / 0.25)
                        for index in 0..<9 {
                            let point = position(from.toward(to, max(0, progress - Double(index) * 0.04)))
                            let rect = CGRect(x: point.x, y: point.y + sin(Double(index)) * 2, width: 3, height: 3)
                            context.fill(Path(rect), with: .color((shot.guest == .hunt ? Color.yellow : .orange).opacity(0.9 - Double(index) * 0.075)))
                        }
                    }
                }
            }
            .accessibilityLabel("사냥꾼과 용의 배치, 안내원의 등불 범위")
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .clipped()
    }
}
