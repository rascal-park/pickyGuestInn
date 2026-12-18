import SpriteKit
import SwiftUI

private let gold = Color(red: 0.95, green: 0.80, blue: 0.60)

/// The roguelite run: board on the left, day/night/morning panel on the right.
struct RunScreen: View {
    let back: () -> Void
    @StateObject private var inn = RunScene()
    @Environment(\.scenePhase) private var appPhase

    var body: some View {
        GeometryReader { size in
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
                            case .morning: morning
                            case .cleared, .failed: ending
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
        }
        .onChange(of: appPhase) { phase in
            if phase != .active, inn.run.phase == .night, !inn.battlePaused { inn.togglePause() }
        }
    }

    // MARK: Footer (always visible)

    @ViewBuilder private var footer: some View {
        let run = inn.run
        switch run.phase {
        case .day:
            VStack(alignment: .leading, spacing: 4) {
                if let reason = blockReason {
                    Text(reason)
                        .font(.caption2)
                        .foregroundStyle(.orange)
                        .accessibilityIdentifier("run.blocked")
                }
                Button("밤 시작") { inn.beginNight() }
                    .disabled(!run.canBegin)
                    .opacity(run.canBegin ? 1 : 0.46)
                    .buttonStyle(InnButtonStyle(prominent: true))
                    .accessibilityIdentifier("run.begin")
            }
            .padding(10)
        case .morning:
            Button("다음 날로") { inn.nextDay() }
                .buttonStyle(InnButtonStyle(prominent: true))
                .accessibilityIdentifier("run.next")
                .padding(10)
        default:
            EmptyView()
        }
    }

    private var blockReason: String? {
        let run = inn.run
        if !run.offer.isEmpty { return "먼저 손님을 맞이하거나 보내세요." }
        if run.guests.isEmpty { return "머무는 손님이 없어요." }
        let waiting = run.unplaced.map(\.name)
        if !waiting.isEmpty { return "자리 필요: " + waiting.joined(separator: ", ") }
        return nil
    }

    // MARK: Header

    private var header: some View {
        let run = inn.run
        let health = run.phase == .night ? inn.live.health : run.health
        return VStack(alignment: .leading, spacing: 3) {
            Text(title).font(.headline).foregroundStyle(gold)
            Text("등불 \(health)/\(run.maxHealth) · 은화 \(run.silver)")
                .font(.caption.monospacedDigit())
                .accessibilityIdentifier("run.status")
            if !run.relics.isEmpty {
                Text(run.relics.map(\.name).joined(separator: " · "))
                    .font(.caption2)
                    .foregroundStyle(gold.opacity(0.8))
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

    // MARK: Day

    private var day: some View {
        let run = inn.run
        return VStack(alignment: .leading, spacing: 7) {
            threat
            if !run.offer.isEmpty {
                Text("손님 맞이하기").font(.caption.weight(.semibold)).foregroundStyle(gold)
                ForEach(run.offer) { guest in
                    Button { inn.welcome(guest) } label: { guestCard(guest) }
                        .buttonStyle(InnButtonStyle())
                        .accessibilityIdentifier("run.offer." + guest.rawValue)
                }
                if run.canSkipOffer {
                    Button("이번엔 보내기 (+\(RunState.skipSilver)은화)") { inn.skipOffer() }
                        .buttonStyle(InnButtonStyle())
                }
            } else {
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
                                            "손님을 고르고 빈 러그를 누르세요. 다른 손님 자리에 놓으면 그 손님은 자리에서 나와요.")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }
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

    private func guestCard(_ guest: Guest) -> some View {
        VStack(alignment: .leading, spacing: 1) {
            Text(guest.name + " · " + guest.role)
            Text("소원: " + guest.spec.wish.text).font(.caption2).opacity(0.75)
            Text("배웅 선물: " + guest.spec.relic.name).font(.caption2).opacity(0.75)
        }
    }

    // MARK: Night

    private var night: some View {
        VStack(alignment: .leading, spacing: 7) {
            Text("처치 \(inn.live.killed) / \(inn.live.total) · 등불 타격 \(inn.live.leaked)")
                .font(.caption.monospacedDigit())
                .accessibilityIdentifier("run.live")
            Button(inn.battlePaused ? "계속하기" : "일시정지") { inn.togglePause() }
                .buttonStyle(InnButtonStyle())
        }
    }

    // MARK: Morning

    private var morning: some View {
        let run = inn.run
        return VStack(alignment: .leading, spacing: 7) {
            if let report = run.report { reportView(report) }
            if !run.farewells.isEmpty {
                Text("소원을 이룬 손님").font(.caption.weight(.semibold)).foregroundStyle(gold)
                Text("배웅하면 선물을 남기고 방이 비어요. 계속 머물게 해도 돼요.")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                ForEach(run.farewells) { guest in
                    Button { inn.farewell(guest) } label: {
                        VStack(alignment: .leading, spacing: 1) {
                            Text(guest.name + " 배웅하기")
                            Text(guest.spec.relic.name + ": " + guest.spec.relic.detail).font(.caption2).opacity(0.75)
                        }
                    }
                    .buttonStyle(InnButtonStyle())
                    .accessibilityIdentifier("run.farewell." + guest.rawValue)
                }
            }
        }
    }

    private func reportView(_ report: NightReport) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            Text("처치 \(report.killed) · 등불 타격 \(report.leaked)")
            if report.repaired > 0 { Text("약초로 등불 +\(report.repaired)") }
            Text("은화 +\(report.silver)")
            ForEach(report.wishes) { guest in
                Text("✓ \(guest.name)의 소원").foregroundStyle(gold)
            }
        }
        .font(.caption.monospacedDigit())
        .accessibilityIdentifier("run.report")
    }

    // MARK: End

    private var ending: some View {
        let run = inn.run
        return VStack(alignment: .leading, spacing: 7) {
            if let report = run.report { reportView(report) }
            Text(run.phase == .cleared ? "세 밤을 모두 지켰어요. 길이 밝아졌습니다." :
                                         "\(run.night)째 밤에 등불이 꺼졌어요. 다른 손님과 자리로 다시 도전해요.")
                .font(.caption)
            if !run.departed.isEmpty {
                Text("배웅한 손님: " + run.departed.map(\.name).joined(separator: ", "))
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }
            Button("새 여정") { inn.newRun() }
                .buttonStyle(InnButtonStyle(prominent: true))
                .accessibilityIdentifier("run.restart")
        }
    }
}
