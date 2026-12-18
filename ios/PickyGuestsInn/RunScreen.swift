import SpriteKit
import SwiftUI

private let gold = Color(red: 0.95, green: 0.80, blue: 0.60)
private let plum = Color(red: 0.10, green: 0.08, blue: 0.15)
private let card = Color(red: 0.17, green: 0.13, blue: 0.21)

/// The roguelite run: board and side panel for placement and battle; card modals for the
/// moments that matter (a guest arrives, the morning report, a farewell gift, the end of a run).
struct RunScreen: View {
    let back: () -> Void
    @StateObject private var inn = RunScene()
    @State private var gift: Guest?
    @Environment(\.scenePhase) private var appPhase

    private enum Modal: Equatable { case draft, morning, ending }

    private var modal: Modal? {
        switch inn.run.phase {
        case .day: return inn.run.offer.isEmpty ? nil : .draft
        case .morning: return .morning
        case .cleared, .failed: return .ending
        case .night: return nil
        }
    }

    var body: some View {
        GeometryReader { size in
            ZStack {
                HStack(alignment: .center, spacing: 10) {
                    SpriteView(scene: inn)
                        .clipShape(RoundedRectangle(cornerRadius: 9))
                        .aspectRatio(16.0 / 9.0, contentMode: .fit)
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                        .accessibilityLabel("여관의 손님 배치판")
                    VStack(spacing: 0) {
                        ScrollView {
                            VStack(alignment: .leading, spacing: 7) {
                                Button("타이틀로", action: back).buttonStyle(InnButtonStyle())
                                header
                                switch inn.run.phase {
                                case .day: day
                                case .night: night
                                default: EmptyView()
                                }
                            }
                            .padding(10)
                            .frame(maxWidth: .infinity, alignment: .leading)
                        }
                        footer
                    }
                    .background(Color.white.opacity(0.045), in: RoundedRectangle(cornerRadius: 10))
                    .frame(width: min(225, size.size.width * 0.33))
                }
                .padding(9)

                if let modal {
                    Color.black.opacity(0.6).ignoresSafeArea()
                    modalView(modal, area: size.size)
                        .transition(.scale(scale: 0.94).combined(with: .opacity))
                }
                if let gift {
                    Color.black.opacity(0.45).ignoresSafeArea()
                    giftView(gift)
                        .transition(.scale(scale: 0.8).combined(with: .opacity))
                }
            }
            .animation(.easeOut(duration: 0.22), value: modal)
            .animation(.spring(response: 0.35, dampingFraction: 0.75), value: gift)
        }
        .onChange(of: appPhase) { phase in
            if phase != .active, inn.run.phase == .night, !inn.battlePaused { inn.togglePause() }
        }
    }

    // MARK: - Side panel

    @ViewBuilder private var footer: some View {
        if inn.run.phase == .day && inn.run.offer.isEmpty {
            VStack(alignment: .leading, spacing: 4) {
                if let reason = blockReason {
                    Text(reason)
                        .font(.caption2)
                        .foregroundStyle(.orange)
                        .accessibilityIdentifier("run.blocked")
                }
                Button("밤 시작") { inn.beginNight() }
                    .disabled(!inn.run.canBegin)
                    .opacity(inn.run.canBegin ? 1 : 0.46)
                    .buttonStyle(InnButtonStyle(prominent: true))
                    .accessibilityIdentifier("run.begin")
            }
            .padding(10)
        }
    }

    private var blockReason: String? {
        let run = inn.run
        if run.guests.isEmpty { return "머무는 손님이 없어요." }
        let waiting = run.unplaced.map(\.name)
        if !waiting.isEmpty { return "자리 필요: " + waiting.joined(separator: ", ") }
        return nil
    }

    private var header: some View {
        let run = inn.run
        let health = run.phase == .night ? inn.live.health : run.health
        return VStack(alignment: .leading, spacing: 3) {
            Text(title).font(.headline).foregroundStyle(gold)
            Text("등불 \(health)/\(run.maxHealth) · 은화 \(run.silver)")
                .font(.caption.monospacedDigit())
                .accessibilityIdentifier("run.status")
            ForEach(run.relics) { relic in
                Text("◆ " + relic.name)
                    .font(.caption2)
                    .foregroundStyle(gold.opacity(0.85))
                    .accessibilityLabel(relic.name + ", " + relic.detail)
            }
        }
    }

    private var title: String {
        let run = inn.run
        switch run.phase {
        case .day: return "\(run.night)째 날 · 해 질 무렵"
        case .night: return "\(run.night)째 밤"
        case .morning: return "\(run.night)째 아침"
        case .cleared: return "여정 완료"
        case .failed: return "등불이 꺼졌어요"
        }
    }

    private var day: some View {
        let run = inn.run
        return VStack(alignment: .leading, spacing: 7) {
            threat
            if let slot = inn.pendingRoom {
                let cost = run.roomCost
                Button("\(slot.name) 방 열기 · \(cost)은화") { inn.openPendingRoom() }
                    .buttonStyle(InnButtonStyle(prominent: run.silver >= cost))
                    .disabled(run.silver < cost)
                Button("취소") { inn.cancelRoom() }.buttonStyle(InnButtonStyle())
            }
            Text("머무는 손님").font(.caption.weight(.semibold)).foregroundStyle(gold)
            ForEach(run.guests) { guest in
                Button {
                    inn.select(guest)
                } label: {
                    VStack(alignment: .leading, spacing: 1) {
                        Text(guest.name + (run.placement[guest].map { " · " + $0.name } ?? " · 빈자리 필요"))
                        Text("소원: " + guest.spec.wish.text + (run.wishesMet.contains(guest) ? " ✓" : ""))
                            .font(.caption2)
                            .opacity(0.75)
                    }
                }
                .buttonStyle(InnButtonStyle(prominent: inn.selected == guest))
            }
            if let guest = inn.selected {
                Text(guest.detail).font(.caption2).foregroundStyle(.secondary)
                if run.placement[guest] != nil {
                    Button("자리 비우기") { inn.unplaceSelected() }.buttonStyle(InnButtonStyle())
                }
            }
            Text(run.unplaced.isEmpty ? "잠긴 방을 누르면 은화로 열 수 있어요." :
                                        "빛나는 빈 방을 눌러 손님을 놓으세요. 다른 손님 자리에 놓으면 그 손님은 자리에서 나와요.")
                .font(.caption2)
                .foregroundStyle(.secondary)
        }
    }

    private var threat: some View {
        let wave = inn.run.tonight
        let kinds = EnemyKind.allCases.filter { wave.contains($0) }
        return VStack(alignment: .leading, spacing: 2) {
            Text("오늘 밤 찾아올 적").font(.caption.weight(.semibold)).foregroundStyle(gold)
            ForEach(kinds, id: \.self) { kind in
                Text("\(kind.name) ×\(wave.filter { $0 == kind }.count) — \(kind.hint)")
                    .font(.caption2)
            }
        }
    }

    private var night: some View {
        VStack(alignment: .leading, spacing: 7) {
            Text("처치 \(inn.live.killed) / \(inn.live.total) · 등불 타격 \(inn.live.leaked)")
                .font(.caption.monospacedDigit())
                .accessibilityIdentifier("run.live")
            Button(inn.battlePaused ? "계속하기" : "일시정지") { inn.togglePause() }
                .buttonStyle(InnButtonStyle())
        }
    }

    // MARK: - Modals

    @ViewBuilder private func modalView(_ modal: Modal, area: CGSize) -> some View {
        switch modal {
        case .draft: draftModal(area: area)
        case .morning: morningModal(area: area)
        case .ending: endingModal(area: area)
        }
    }

    private func sheet<Content: View>(area: CGSize, @ViewBuilder content: () -> Content) -> some View {
        content()
            .padding(16)
            .frame(maxWidth: min(area.width - 40, 760))
            .background(plum.opacity(0.97), in: RoundedRectangle(cornerRadius: 14))
            .overlay(RoundedRectangle(cornerRadius: 14).stroke(gold.opacity(0.35), lineWidth: 1))
            .shadow(color: .black.opacity(0.5), radius: 18)
            .frame(maxHeight: area.height - 24)
    }

    /// Card height that keeps three cards and the buttons on a landscape phone.
    private func cardHeight(_ area: CGSize, reserved: CGFloat) -> CGFloat {
        max(170, min(300, area.height - reserved))
    }

    private func draftModal(area: CGSize) -> some View {
        let run = inn.run
        let height = cardHeight(area, reserved: 150)
        return sheet(area: area) {
            VStack(spacing: 10) {
                VStack(spacing: 2) {
                    Text("\(run.night)째 날 · 손님이 찾아왔어요").font(.headline).foregroundStyle(gold)
                    Text("한 명을 맞이해 방에 묵게 하세요. " + threatLine)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                }
                HStack(alignment: .top, spacing: 10) {
                    ForEach(run.offer) { guest in
                        guestCard(guest, height: height, action: "맞이하기") { inn.welcome(guest) }
                            .accessibilityIdentifier("run.offer." + guest.rawValue)
                    }
                }
                if run.canSkipOffer {
                    Button("이번엔 보내기 · 은화 +\(RunState.skipSilver)") { inn.skipOffer() }
                        .buttonStyle(InnButtonStyle())
                        .frame(maxWidth: 220)
                }
            }
        }
    }

    private var threatLine: String {
        let wave = inn.run.tonight
        let kinds = EnemyKind.allCases.filter { wave.contains($0) && $0 != .slime }
        guard !kinds.isEmpty else { return "" }
        let parts = kinds.map { kind -> String in
            let count = wave.filter { $0 == kind }.count
            return "\(kind.name) ×\(count)"
        }
        return "오늘 밤: " + parts.joined(separator: ", ")
    }

    private func morningModal(area: CGSize) -> some View {
        let run = inn.run
        let height = cardHeight(area, reserved: 170)
        return sheet(area: area) {
            VStack(spacing: 10) {
                Text("\(run.night)째 아침").font(.headline).foregroundStyle(gold)
                if let report = run.report { reportLine(report) }
                if run.farewells.isEmpty {
                    Text("아직 소원을 이룬 손님이 없어요. 소원을 이루면 배웅하고 선물을 받을 수 있어요.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                } else {
                    Text("소원을 이룬 손님을 배웅하면 선물(유물)을 남기고 방이 비어요. 계속 머물게 해도 돼요.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(alignment: .top, spacing: 10) {
                            ForEach(run.farewells) { guest in
                                guestCard(guest, height: height, action: "배웅하기", farewell: true) {
                                    inn.farewell(guest)
                                    gift = guest
                                }
                                .accessibilityIdentifier("run.farewell." + guest.rawValue)
                            }
                        }
                    }
                }
                Button(run.farewells.isEmpty ? "다음 날로" : "모두 머물게 하고 다음 날로") { inn.nextDay() }
                    .buttonStyle(InnButtonStyle(prominent: true))
                    .frame(maxWidth: 260)
                    .accessibilityIdentifier("run.next")
            }
        }
    }

    private func reportLine(_ report: NightReport) -> some View {
        VStack(spacing: 3) {
            HStack(spacing: 14) {
                Text("처치 \(report.killed)")
                Text("등불 타격 \(report.leaked)")
                if report.repaired > 0 { Text("약초 수리 +\(report.repaired)") }
                Text("은화 +\(report.silver)")
            }
            .font(.caption.monospacedDigit())
            if !report.wishes.isEmpty {
                Text("✓ 소원 달성: " + report.wishes.map(\.name).joined(separator: ", "))
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(gold)
            }
        }
        .accessibilityIdentifier("run.report")
    }

    private func endingModal(area: CGSize) -> some View {
        let run = inn.run
        let cleared = run.phase == .cleared
        return sheet(area: area) {
            VStack(spacing: 10) {
                Text(cleared ? "여정 완료" : "등불이 꺼졌어요")
                    .font(.title3.weight(.semibold))
                    .foregroundStyle(gold)
                Text(cleared ? "세 밤을 모두 지켰어요. 길이 밝아졌습니다." :
                               "\(run.night)째 밤에 등불이 꺼졌어요. 다른 손님과 자리로 다시 도전해요.")
                    .font(.caption)
                    .multilineTextAlignment(.center)
                if let report = run.report { reportLine(report) }
                if !run.guests.isEmpty || !run.departed.isEmpty {
                    HStack(spacing: 8) {
                        ForEach(run.departed + run.guests) { guest in
                            VStack(spacing: 3) {
                                portrait(guest)
                                    .frame(width: 58, height: 76)
                                    .clipShape(RoundedRectangle(cornerRadius: 6))
                                    .opacity(run.departed.contains(guest) ? 1 : 0.7)
                                Text(run.departed.contains(guest) ? "배웅" : "머묾")
                                    .font(.caption2)
                                    .foregroundStyle(run.departed.contains(guest) ? gold : .secondary)
                            }
                        }
                    }
                }
                if !run.relics.isEmpty {
                    Text("모은 유물: " + run.relics.map(\.name).joined(separator: ", "))
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }
                HStack(spacing: 8) {
                    Button("타이틀로", action: back).buttonStyle(InnButtonStyle())
                    Button("새 여정") { inn.newRun() }
                        .buttonStyle(InnButtonStyle(prominent: true))
                        .accessibilityIdentifier("run.restart")
                }
                .frame(maxWidth: 320)
            }
        }
    }

    private func giftView(_ guest: Guest) -> some View {
        let relic = guest.spec.relic
        return VStack(spacing: 10) {
            Text(guest.name + "이(가) 떠나며 선물을 남겼어요")
                .font(.caption)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
            ZStack {
                Circle()
                    .fill(RadialGradient(colors: [gold.opacity(0.55), .clear], center: .center,
                                         startRadius: 4, endRadius: 70))
                    .frame(width: 140, height: 140)
                portrait(guest)
                    .frame(width: 74, height: 96)
                    .clipShape(RoundedRectangle(cornerRadius: 8))
                    .overlay(RoundedRectangle(cornerRadius: 8).stroke(gold, lineWidth: 1.5))
            }
            Text("◆ " + relic.name).font(.title3.weight(.semibold)).foregroundStyle(gold)
            Text(relic.detail).font(.footnote)
            Text("이번 여정 동안 계속 적용돼요.").font(.caption2).foregroundStyle(.secondary)
            Button("받기") { gift = nil }
                .buttonStyle(InnButtonStyle(prominent: true))
                .frame(maxWidth: 180)
                .accessibilityIdentifier("run.gift.ok")
        }
        .padding(20)
        .frame(maxWidth: 320)
        .background(plum, in: RoundedRectangle(cornerRadius: 16))
        .overlay(RoundedRectangle(cornerRadius: 16).stroke(gold.opacity(0.6), lineWidth: 1))
        .shadow(color: gold.opacity(0.25), radius: 24)
    }

    // MARK: - Cards

    @ViewBuilder private func portrait(_ guest: Guest) -> some View {
        if let picture = InnArt.image(guest.rawValue + "-portrait") {
            Image(uiImage: picture)
                .resizable()
                .interpolation(.high)
                .scaledToFill()
        } else {
            ZStack {
                card
                Text(String(guest.name.prefix(1))).font(.largeTitle).foregroundStyle(gold)
            }
        }
    }

    private func guestCard(_ guest: Guest, height: CGFloat, action: String, farewell: Bool = false,
                           perform: @escaping () -> Void) -> some View {
        let spec = guest.spec
        let pictureHeight = height * 0.5
        return Button(action: perform) {
            VStack(alignment: .leading, spacing: 4) {
                portrait(guest)
                    .frame(width: 170, height: pictureHeight, alignment: .top)
                    .clipped()
                    .clipShape(RoundedRectangle(cornerRadius: 8))
                Text(guest.name).font(.subheadline.weight(.semibold)).foregroundStyle(gold)
                Text(guest.role).font(.caption2).foregroundStyle(.secondary)
                if farewell {
                    Text("◆ " + spec.relic.name).font(.caption.weight(.semibold)).foregroundStyle(gold)
                    Text(spec.relic.detail).font(.caption2)
                } else {
                    Text("소원 · " + spec.wish.text).font(.caption2)
                    if !spec.disturbedBy.isEmpty {
                        Text("싫어하는 이웃 · " + spec.disturbedBy.map(\.name).joined(separator: ", "))
                            .font(.caption2)
                            .foregroundStyle(.orange)
                    }
                    Text("배웅 선물 · " + spec.relic.name).font(.caption2).foregroundStyle(.secondary)
                }
                Spacer(minLength: 0)
                Text(action)
                    .font(.footnote.weight(.semibold))
                    .frame(maxWidth: .infinity, minHeight: 30)
                    .foregroundStyle(plum)
                    .background(gold, in: RoundedRectangle(cornerRadius: 6))
            }
            .padding(8)
            .frame(width: 186, height: height, alignment: .topLeading)
            .background(card, in: RoundedRectangle(cornerRadius: 10))
            .overlay(RoundedRectangle(cornerRadius: 10).stroke(gold.opacity(0.3), lineWidth: 1))
        }
        .buttonStyle(.plain)
        .multilineTextAlignment(.leading)
    }
}
