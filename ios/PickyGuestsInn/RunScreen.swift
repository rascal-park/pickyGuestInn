import SpriteKit
import SwiftUI

private let gold = Color(red: 0.95, green: 0.80, blue: 0.60)
private let plum = Color(red: 0.10, green: 0.08, blue: 0.15)
private let card = Color(red: 0.17, green: 0.13, blue: 0.21)

/// The roguelite run: battle board and side panel for the line and the fight; card modals for the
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
                        .accessibilityLabel("여관 앞 전투 화면")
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
                if inn.run.guests.isEmpty {
                    Text("머무는 손님이 없어요.").font(.caption2).foregroundStyle(.orange)
                }
                Button("밤 시작") { inn.beginNight() }
                    .disabled(!inn.run.canBegin)
                    .opacity(inn.run.canBegin ? 1 : 0.46)
                    .buttonStyle(InnButtonStyle(prominent: true))
                    .accessibilityIdentifier("run.begin")
            }
            .padding(10)
        } else if inn.run.phase == .night && inn.live.between {
            Button("다음 무리 맞서기") { inn.continueWave() }
                .buttonStyle(InnButtonStyle(prominent: true))
                .padding(10)
                .accessibilityIdentifier("run.nextWave")
        }
    }

    private var header: some View {
        let run = inn.run
        return VStack(alignment: .leading, spacing: 3) {
            Text(title).font(.headline).foregroundStyle(gold)
            Text("등불 \(run.health)/\(run.maxHealth) · 은화 \(run.silver)")
                .font(.caption.monospacedDigit())
                .accessibilityIdentifier("run.status")
            ForEach(run.relics) { relic in
                HStack(spacing: 4) {
                    relicIcon(relic, size: 18)
                    Text(relic.name)
                        .font(.caption2)
                        .foregroundStyle(gold.opacity(0.85))
                }
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(relic.name + ", " + relic.detail)
            }
        }
    }

    private var title: String {
        let run = inn.run
        switch run.phase {
        case .day: return "\(run.night)째 날 · 해 질 무렵"
        case .night: return "\(run.night)째 밤 · 무리 \(min(inn.live.wave + 1, max(inn.live.waves, 1)))/\(inn.live.waves)"
        case .morning: return "\(run.night)째 아침"
        case .cleared: return "여정 완료"
        case .failed: return "등불이 꺼졌어요"
        }
    }

    private var day: some View {
        let run = inn.run
        return VStack(alignment: .leading, spacing: 7) {
            threat
            Text("줄 순서 (앞줄부터) · \(run.guests.count)/\(run.rooms)명")
                .font(.caption.weight(.semibold))
                .foregroundStyle(gold)
            lineEditor(run.guests)
            if run.rooms < RunState.maxRooms {
                Button("방 열기 · \(run.roomCost)은화 (파티 +1)") { inn.openRoom() }
                    .buttonStyle(InnButtonStyle())
                    .disabled(!run.canOpenRoom)
                    .opacity(run.canOpenRoom ? 1 : 0.46)
            }
            Text("손님을 차례로 두 번 누르면 자리를 바꿔요. 앞줄은 맞고, 뒷줄은 사거리가 닿아야 공격해요.")
                .font(.caption2)
                .foregroundStyle(.secondary)
        }
    }

    private func lineEditor(_ order: [Guest]) -> some View {
        VStack(alignment: .leading, spacing: 5) {
            ForEach(Array(order.enumerated()), id: \.element) { index, guest in
                HStack(spacing: 4) {
                    Button {
                        inn.select(guest)
                    } label: {
                        VStack(alignment: .leading, spacing: 1) {
                            Text("\(index + 1). " + guest.name)
                            Text(status(of: guest))
                                .font(.caption2)
                                .opacity(0.75)
                        }
                    }
                    .buttonStyle(InnButtonStyle(prominent: inn.selected == guest))
                    VStack(spacing: 2) {
                        Button("▲") { inn.move(guest, by: -1) }
                            .disabled(index == 0)
                        Button("▼") { inn.move(guest, by: 1) }
                            .disabled(index == order.count - 1)
                    }
                    .font(.caption2)
                    .foregroundStyle(gold)
                    .frame(width: 22)
                }
            }
            if let guest = inn.selected {
                Text(guest.detail).font(.caption2).foregroundStyle(.secondary)
            }
        }
    }

    private func status(of guest: Guest) -> String {
        if let member = inn.member(guest) {
            return member.alive ? "체력 \(member.hp)/\(member.maxHP)" : "쓰러짐"
        }
        return "소원: " + guest.spec.wish.text + (inn.run.wishesMet.contains(guest) ? " ✓" : "")
    }

    private var threat: some View {
        let waves = inn.run.tonight
        return VStack(alignment: .leading, spacing: 2) {
            Text("오늘 밤 몰려올 무리").font(.caption.weight(.semibold)).foregroundStyle(gold)
            ForEach(Array(waves.enumerated()), id: \.offset) { index, wave in
                Text("\(index + 1). " + summary(wave)).font(.caption2)
            }
            ForEach(EnemyKind.allCases.filter { kind in waves.contains { $0.contains(kind) } && kind != .slime },
                    id: \.self) { kind in
                Text("· \(kind.name): \(kind.hint)").font(.caption2).foregroundStyle(.secondary)
            }
        }
    }

    private func summary(_ wave: [EnemyKind]) -> String {
        EnemyKind.allCases.compactMap { kind -> String? in
            let count = wave.filter { $0 == kind }.count
            return count > 0 ? "\(kind.name) \(count)" : nil
        }.joined(separator: ", ")
    }

    private var night: some View {
        VStack(alignment: .leading, spacing: 7) {
            Text("처치 \(inn.live.kills) · 쓰러진 손님 \(inn.live.fallen)")
                .font(.caption.monospacedDigit())
                .accessibilityIdentifier("run.live")
            if inn.live.between {
                Text("숨 고르기: 살아 있는 손님이 조금 회복했어요. 손님을 차례로 두 번 누르면 자리를 바꿔요.")
                    .font(.caption2)
                    .foregroundStyle(gold)
                if inn.live.wave < inn.run.tonight.count {
                    Text("다음 무리: " + summary(inn.run.tonight[inn.live.wave])).font(.caption2)
                }
            }
            lineEditor(inn.lineup)
            Button {
                inn.serveSoup()
            } label: {
                HStack(spacing: 6) {
                    if let bowl = InnArt.image("ui_soup") {
                        Image(uiImage: bowl).resizable().interpolation(.none).frame(width: 22, height: 22)
                    }
                    Text(inn.live.soupUsed ? "수프를 다 먹었어요" : "따뜻한 수프 · 모두 +\(inn.live.soupAmount) (\(inn.live.soupLeft)그릇)")
                }
            }
            .buttonStyle(InnButtonStyle())
            .disabled(inn.live.soupUsed)
            .opacity(inn.live.soupUsed ? 0.46 : 1)
            .accessibilityIdentifier("run.soup")
            if !inn.live.between {
                Button(inn.battlePaused ? "계속하기" : "일시정지") { inn.togglePause() }
                    .buttonStyle(InnButtonStyle())
            }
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
        let height = cardHeight(area, reserved: 170)
        return sheet(area: area) {
            VStack(spacing: 10) {
                VStack(spacing: 2) {
                    Text("\(run.night)째 날 · 손님이 찾아왔어요").font(.headline).foregroundStyle(gold)
                    Text("한 명을 맞이해 파티에 넣으세요. " + threatLine)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                }
                if !run.hasRoom {
                    HStack(spacing: 8) {
                        Text("방이 꽉 찼어요 (\(run.guests.count)/\(run.rooms)).")
                            .font(.caption)
                            .foregroundStyle(.orange)
                        if run.rooms < RunState.maxRooms {
                            Button("방 열기 · \(run.roomCost)은화") { inn.openRoom() }
                                .buttonStyle(InnButtonStyle(prominent: run.canOpenRoom))
                                .disabled(!run.canOpenRoom)
                                .frame(maxWidth: 160)
                        }
                    }
                }
                HStack(alignment: .top, spacing: 10) {
                    ForEach(run.offer) { guest in
                        guestCard(guest, height: height, action: run.hasRoom ? "맞이하기" : "방이 없어요") {
                            inn.welcome(guest)
                        }
                        .disabled(!run.hasRoom)
                        .opacity(run.hasRoom ? 1 : 0.55)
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
        let kinds = EnemyKind.allCases.filter { kind in kind != .slime && inn.run.tonight.contains { $0.contains(kind) } }
        guard !kinds.isEmpty else { return "" }
        return "오늘 밤: " + kinds.map { "\($0.name)(\($0.hint))" }.joined(separator: ", ")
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
                    Text("소원을 이룬 손님을 배웅하면 선물(유물)을 남기고 자리가 비어요. 계속 머물게 해도 돼요.")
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
            if !report.won {
                Text("파티가 모두 쓰러졌어요. 등불 −\(report.lanternLost)")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.orange)
            }
            HStack(spacing: 14) {
                Text("처치 \(report.killed)")
                Text("쓰러진 손님 \(report.fallen)")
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
                               "\(run.night)째 밤에 여정이 끝났어요. 다른 손님과 줄 순서로 다시 도전해요.")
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
            HStack(spacing: 8) {
                relicIcon(relic, size: 36)
                Text(relic.name).font(.title3.weight(.semibold)).foregroundStyle(gold)
            }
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

    @ViewBuilder private func relicIcon(_ relic: Relic, size: CGFloat) -> some View {
        if let icon = InnArt.image("relic_" + relic.rawValue) {
            Image(uiImage: icon).resizable().interpolation(.none).frame(width: size, height: size)
        } else {
            Text("◆").font(.system(size: size * 0.6)).foregroundStyle(gold).frame(width: size, height: size)
        }
    }

    @ViewBuilder private func portrait(_ guest: Guest) -> some View {
        if let picture = InnArt.portrait(guest) {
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
        let pictureHeight = height * 0.45
        return Button(action: perform) {
            VStack(alignment: .leading, spacing: 4) {
                portrait(guest)
                    .frame(width: 170, height: pictureHeight, alignment: .top)
                    .clipped()
                    .clipShape(RoundedRectangle(cornerRadius: 8))
                Text(guest.name).font(.subheadline.weight(.semibold)).foregroundStyle(gold)
                Text(guest.role + " · 체력 \(spec.hp)").font(.caption2).foregroundStyle(.secondary)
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
