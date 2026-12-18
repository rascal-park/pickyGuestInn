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
    private enum Page { case title, run, night, codex, practice, settings }

    @State private var page = Page.title
    @State private var tutorial = false
    @AppStorage("inn.reduceMotion") private var reduceMotion = false
    @Environment(\.accessibilityReduceMotion) private var systemReduceMotion

    var body: some View {
        ZStack {
            plum.ignoresSafeArea()
            switch page {
            case .title: title
            case .run: RunScreen(back: { page = .title })
            case .night: NightScreen(tutorial: tutorial, back: { page = .title })
            case .codex: CodexScreen(back: { page = .title })
            case .practice: PracticeScreen(back: { page = .title })
            case .settings: settings
            }
        }
        .statusBarHidden()
    }

    private var title: some View {
        GeometryReader { proxy in
            ZStack(alignment: .leading) {
                if let picture = InnArt.image("title") {
                    Image(uiImage: picture)
                        .resizable()
                        .interpolation(.high)
                        .scaledToFit()
                        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .trailing)
                        .accessibilityHidden(true)
                }
                LanternAtmosphere(still: reduceMotion || systemReduceMotion)
                    .allowsHitTesting(false)
                    .accessibilityHidden(true)
                LinearGradient(stops: [.init(color: plum.opacity(0.9), location: 0),
                                       .init(color: plum.opacity(0.63), location: 0.23),
                                       .init(color: .clear, location: 0.64)],
                               startPoint: .leading, endPoint: .trailing)
                    .allowsHitTesting(false)
                VStack(alignment: .leading, spacing: 8) {
                    Text("PICKY GUESTS INN")
                        .font(.system(.caption2, design: .serif, weight: .semibold))
                        .tracking(3)
                        .foregroundStyle(gold)
                    Text("까다로운\n손님들의 여관")
                        .font(.system(size: min(44, max(29, proxy.size.height * 0.105)), weight: .semibold, design: .serif))
                        .accessibilityAddTraits(.isHeader)
                    Button("여정 시작") { page = .run }
                        .buttonStyle(InnButtonStyle(prominent: true))
                        .accessibilityIdentifier("title.start")
                    HStack(spacing: 6) {
                        Button("손님 도감") { page = .codex }.accessibilityIdentifier("title.codex")
                        Button("조합 연습") { page = .practice }.accessibilityIdentifier("title.practice")
                    }
                    .buttonStyle(InnButtonStyle())
                    HStack(spacing: 6) {
                        Button("첫날 밤 연습") { tutorial = true; page = .night }
                        Button("설정") { page = .settings }
                    }
                    .buttonStyle(InnButtonStyle())
                }
                .frame(width: min(226, proxy.size.width * 0.39), alignment: .leading)
                .padding(.leading, 16)
            }
        }
    }

    private var settings: some View {
        VStack(alignment: .leading, spacing: 16) {
            Button("타이틀") { page = .title }.buttonStyle(InnButtonStyle())
            Text("설정").font(.title2.bold())
            Toggle("타이틀 움직임 줄이기", isOn: $reduceMotion).tint(gold)
        }
        .frame(maxWidth: 360)
        .padding(24)
    }
}

private struct LanternAtmosphere: View {
    var still: Bool

    var body: some View {
        TimelineView(.animation(minimumInterval: 0.12, paused: still)) { clock in
            Canvas { context, size in
                let height = min(size.height, size.width / (1671.0 / 941.0))
                let width = height * (1671.0 / 941.0)
                let x0 = size.width - width, y0 = (size.height - height) / 2
                let time = still ? 0 : clock.date.timeIntervalSinceReferenceDate.truncatingRemainder(dividingBy: 36)
                let lamps: [(Double, Double)] = [(0.4813, 0.461), (0.7555, 0.590), (0.7416, 0.3765),
                                                    (0.758, 0.377), (0.8275, 0.2665), (0.8707, 0.271)]
                for (i, lamp) in lamps.enumerated() {
                    let beat = sin(time * (1.5 + Double(i) * 0.14) + Double(i))
                    let x = x0 + lamp.0 * width
                    let y = y0 + lamp.1 * height
                    let radius = (i == 0 ? 16.0 : 7.0) * width / 790
                    let gradient = Gradient(colors: [.orange.opacity(0.25 + beat * 0.10), .clear])
                    let box = CGRect(x: x - radius, y: y - radius, width: radius * 2, height: radius * 2)
                    context.fill(Path(ellipseIn: box), with: .radialGradient(gradient, center: CGPoint(x: x, y: y),
                                                                            startRadius: 0, endRadius: radius))
                    if !still {
                        let size = width / 440
                        let tip = CGRect(x: x + (beat > 0 ? size : 0), y: y - size * (i == 0 ? 4 : 2),
                                         width: size, height: size * (beat > 0.28 ? 3 : 2))
                        context.fill(Path(tip), with: .color(.yellow.opacity(0.53 + beat * 0.20)))
                    }
                }
                if !still {
                    for i in 0..<6 {
                        let phase = time * 0.8 + Double(i) * 1.37
                        let glow = max(0, sin(phase)) * 0.68
                        let p = CGRect(x: x0 + width * (0.29 + Double(i) * 0.024 + sin(phase * 0.61) * 0.008),
                                       y: y0 + height * (0.86 + Double(i % 3) * 0.036 + cos(phase) * 0.009),
                                       width: 2, height: 2)
                        context.fill(Path(p), with: .color(gold.opacity(glow)))
                    }
                }
            }
        }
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

private struct CodexScreen: View {
    let back: () -> Void
    @State private var selected = Guest.hunt

    var body: some View {
        VStack(alignment: .leading, spacing: 9) {
            HStack(spacing: 8) {
                Button("타이틀로", action: back).buttonStyle(InnButtonStyle()).frame(width: 91)
                Text("손님 도감").font(.headline).foregroundStyle(gold)
            }
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(Guest.allCases) { guest in
                        Button(guest.name) { selected = guest }
                            .buttonStyle(InnButtonStyle(prominent: selected == guest))
                            .fixedSize()
                            .accessibilityIdentifier("codex." + guest.rawValue)
                    }
                }
            }
            GeometryReader { area in
                HStack(alignment: .center, spacing: 20) {
                    if let illustration = InnArt.portrait(selected) {
                        Image(uiImage: illustration)
                            .resizable()
                            .scaledToFit()
                            .frame(width: area.size.width * 0.52)
                            .accessibilityLabel(selected.name + " 일러스트")
                    }
                    VStack(alignment: .leading, spacing: 8) {
                        Text(selected.name).font(.title2.weight(.semibold))
                        Text(selected.role).font(.subheadline).foregroundStyle(gold)
                        Text(selected.detail).font(.footnote).foregroundStyle(.secondary)
                        Text("체력 \(selected.spec.hp) · 소원: " + selected.spec.wish.text).font(.caption)
                        Text("배웅 선물: \(selected.spec.relic.name) (\(selected.spec.relic.detail))").font(.caption)
                        if !selected.spec.disturbedBy.isEmpty {
                            Text("싫어하는 이웃: " + selected.spec.disturbedBy.map(\.name).joined(separator: ", "))
                                .font(.caption)
                                .foregroundStyle(.orange)
                        }
                        TimelineView(.periodic(from: .now, by: 0.22)) { clock in
                            let pose = Int(clock.date.timeIntervalSinceReferenceDate / 0.22) % 4
                            if let cel = InnArt.cel(selected, pose) {
                                Image(decorative: cel.texture.cgImage(), scale: 1)
                                    .interpolation(.none)
                                    .frame(width: 110, height: 115, alignment: .bottomLeading)
                                    .accessibilityHidden(true)
                            }
                        }
                    }
                    Spacer(minLength: 0)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
        .padding(12)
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
