import SpriteKit
import SwiftUI

/// The roguelite run. The yard fills the screen; a small HUD sits in the corners (status and the
/// chosen guest top left, tonight's monsters top right, actions bottom right). Paper cards come up
/// for the moments that matter: a guest arrives, the morning, a farewell gift, the end of a run.
struct RunScreen: View {
    let back: () -> Void
    @StateObject private var inn = RunScene()
    @State private var gift: Guest?
    @State private var shownRelic: Relic?
    @Environment(\.scenePhase) private var appPhase
    @AppStorage("inn.coach.run") private var coached = false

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
        GeometryReader { proxy in
            ZStack {
                SpriteView(scene: inn)
                    .ignoresSafeArea()
                    .accessibilityLabel("여관 앞 전투 화면")
                hud
                    .padding(6)
                if showCoach {
                    Color.black.opacity(0.45).ignoresSafeArea()
                    coach
                        .transition(.scale(scale: 0.94).combined(with: .opacity))
                }
                if let modal {
                    Color.black.opacity(0.62).ignoresSafeArea()
                    modalView(modal, area: proxy.size)
                        .transition(.scale(scale: 0.94).combined(with: .opacity))
                }
                if let gift {
                    Color.black.opacity(0.5).ignoresSafeArea()
                    giftView(gift)
                        .transition(.scale(scale: 0.8).combined(with: .opacity))
                }
            }
            .animation(.easeOut(duration: 0.22), value: modal)
            .animation(.easeOut(duration: 0.22), value: showCoach)
            .animation(.spring(response: 0.35, dampingFraction: 0.75), value: gift)
        }
        .background(innNight.ignoresSafeArea())
        .onChange(of: appPhase) { phase in
            if phase != .active, inn.run.phase == .night, !inn.battlePaused { inn.togglePause() }
        }
    }

    // MARK: - First run guide

    private var showCoach: Bool {
        !coached && modal == nil && gift == nil && inn.run.phase == .day && inn.run.night == 1 && !inn.run.guests.isEmpty
    }

    private var coach: some View {
        VStack(alignment: .leading, spacing: 9) {
            Text("여관 주인의 밤").inkText(18, bold: true)
            coachLine("1", "밤마다 숲에서 몬스터 무리가 몰려와요. 손님들이 여관 앞에 줄을 서서 저절로 싸워요.")
            coachLine("2", "주인이 할 일은 줄 세우기예요. 오른쪽 맨 앞 손님이 먼저 맞아요. 튼튼한 손님은 앞에, 멀리 쏘는 손님은 뒤에. 손님을 끌어서 바꿔요.")
            coachLine("3", "싸우는 동안 위험하면 수프로 회복하고, 무리 사이 숨 고르기 때 줄을 다시 바꿀 수 있어요.")
            coachLine("4", "소원을 이룬 손님은 아침에 배웅해요. 선물(유물)을 남기고 방명록에 한마디를 써요. 세 밤을 지키면 여정 완료!")
            Button("알겠어요") { coached = true }
                .buttonStyle(WoodButtonStyle())
                .frame(width: 150)
                .frame(maxWidth: .infinity)
                .accessibilityIdentifier("run.coach.ok")
        }
        .frame(width: 470)
        .paper(padding: 16)
    }

    private func coachLine(_ number: String, _ text: String) -> some View {
        HStack(alignment: .top, spacing: 8) {
            Text(number).inkText(13, bold: true, color: innRedInk).frame(width: 14)
            Text(text).inkText(12).fixedSize(horizontal: false, vertical: true)
        }
    }

    // MARK: - HUD

    private var hud: some View {
        VStack(spacing: 0) {
            HStack(alignment: .top, spacing: 10) {
                VStack(alignment: .leading, spacing: 6) {
                    status
                    if let guest = inn.selected { guestInfo(guest) }
                }
                Spacer(minLength: 0)
                if !inn.run.tonight.isEmpty && (inn.run.phase == .day || inn.run.phase == .night) { wavePanel }
            }
            Spacer(minLength: 0)
            HStack(alignment: .bottom, spacing: 10) {
                hint
                Spacer(minLength: 0)
                actions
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

    private var status: some View {
        let run = inn.run
        return VStack(alignment: .leading, spacing: 5) {
            HStack(spacing: 8) {
                Button("타이틀", action: back)
                    .buttonStyle(WoodButtonStyle())
                    .frame(width: 72)
                Text(title).nightText(15, bold: true)
            }
            HStack(spacing: 3) {
                ForEach(0..<run.maxHealth, id: \.self) { index in
                    PixelImage(name: index < run.health ? "icon_lantern" : "icon_lantern_off", unit: 2)
                }
                PixelImage(name: "icon_silver", unit: 2).padding(.leading, 8)
                Text("\(run.silver)").nightText(14, bold: true)
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("등불 \(run.health)/\(run.maxHealth), 은화 \(run.silver)")
            .accessibilityIdentifier("run.status")
            if !run.relics.isEmpty {
                HStack(spacing: 4) {
                    ForEach(run.relics) { relic in
                        Button {
                            shownRelic = shownRelic == relic ? nil : relic
                        } label: {
                            relicIcon(relic, size: 22)
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel(relic.name + ", " + relic.detail)
                    }
                }
                if let relic = shownRelic, run.relics.contains(relic) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(relic.name).inkText(12, bold: true)
                        Text(relic.detail).inkText(11).fixedSize(horizontal: false, vertical: true)
                    }
                    .frame(width: 210, alignment: .leading)
                    .paper(padding: 8)
                    .onTapGesture { shownRelic = nil }
                }
            }
        }
    }

    private func guestInfo(_ guest: Guest) -> some View {
        let spec = guest.spec
        let member = inn.member(guest)
        let maxHP = member?.maxHP ?? spec.hp
        let hp = member?.hp ?? maxHP
        let wished = inn.run.wishesMet.contains(guest)
        return VStack(alignment: .leading, spacing: 4) {
            HStack(alignment: .firstTextBaseline, spacing: 6) {
                Text(guest.name).inkText(14, bold: true)
                Text(guest.role).inkText(10, color: innInk.opacity(0.65))
            }
            HStack(spacing: 6) {
                PixelImage(name: "icon_heart", unit: 2)
                PixelBar(fraction: Double(hp) / Double(max(1, maxHP)), width: 80, height: 7)
                Text("\(hp)/\(maxHP)").inkText(11, bold: true)
            }
            Text(guest.detail).inkText(10.5).fixedSize(horizontal: false, vertical: true)
            Text((wished ? "✓ 소원 · " : "소원 · ") + spec.wish.text)
                .inkText(10.5, bold: wished, color: wished ? innRedInk : innInk)
                .fixedSize(horizontal: false, vertical: true)
            if !spec.disturbedBy.isEmpty {
                Text("싫어하는 이웃 · " + spec.disturbedBy.map(\.name).joined(separator: ", "))
                    .inkText(10.5, color: innRedInk)
            }
        }
        .frame(width: 240, alignment: .leading)
        .paper(padding: 9)
        .onTapGesture { inn.select(nil) }
    }

    private var wavePanel: some View {
        let waves = inn.run.tonight
        let night = inn.run.phase == .night
        let current = night ? inn.live.wave : -1
        return VStack(alignment: .trailing, spacing: 2) {
            Text(night ? "무리 \(min(inn.live.wave + 1, max(waves.count, 1)))/\(waves.count) · 처치 \(inn.live.kills)" : "오늘 밤 무리")
                .nightText(12, bold: true)
                .accessibilityIdentifier("run.live")
            ForEach(Array(waves.enumerated()), id: \.offset) { index, wave in
                HStack(spacing: 2) {
                    ForEach(EnemyKind.allCases.filter { kind in wave.contains(kind) }, id: \.self) { kind in
                        FoeSprite(kind: kind, height: 32)
                            .frame(width: 26, height: 22, alignment: .bottom)
                            .clipped()
                        Text("×\(wave.filter { item in item == kind }.count)").nightText(11, bold: true)
                    }
                }
                .padding(.horizontal, 6)
                .padding(.vertical, 1)
                .background(index == current ? Color.white.opacity(0.16) : Color.clear)
                .opacity(index < current ? 0.35 : 1)
            }
        }
        .padding(7)
        .background(Color.black.opacity(0.38))
        .accessibilityElement(children: .combine)
    }

    @ViewBuilder private var hint: some View {
        let run = inn.run
        if inn.selected == nil && run.phase == .day && run.offer.isEmpty && run.guests.count > 1 {
            Text("손님을 끌어 줄 순서를 바꿔요 · 오른쪽이 앞줄").nightText(12)
                .padding(.horizontal, 10)
                .padding(.vertical, 6)
                .background(Color.black.opacity(0.4))
        } else if run.phase == .day && run.offer.isEmpty && run.guests.isEmpty {
            Text("머무는 손님이 없어요").nightText(12, bold: true)
                .padding(.horizontal, 10)
                .padding(.vertical, 6)
                .background(Color.black.opacity(0.4))
        } else if run.phase == .night && run.night == 1 && !inn.live.between {
            Text("손님들은 저절로 싸워요 · 위험하면 수프!").nightText(12)
                .padding(.horizontal, 10)
                .padding(.vertical, 6)
                .background(Color.black.opacity(0.4))
        } else if run.phase == .night && inn.live.between {
            Text("숨 고르기 · 조금 회복했어요. 끌어서 줄을 바꿀 수 있어요").nightText(12)
                .padding(.horizontal, 10)
                .padding(.vertical, 6)
                .background(Color.black.opacity(0.4))
        }
    }

    @ViewBuilder private var actions: some View {
        let run = inn.run
        if run.phase == .day && run.offer.isEmpty {
            HStack(alignment: .bottom, spacing: 8) {
                if run.rooms < RunState.maxRooms { openRoomButton }
                Button("밤 시작") { inn.beginNight() }
                    .buttonStyle(WoodButtonStyle(large: true))
                    .frame(width: 168)
                    .disabled(!run.canBegin)
                    .accessibilityIdentifier("run.begin")
            }
        } else if run.phase == .night {
            HStack(alignment: .bottom, spacing: 8) {
                soupButton
                if inn.live.between {
                    Button("다음 무리") { inn.continueWave() }
                        .buttonStyle(WoodButtonStyle(large: true))
                        .frame(width: 168)
                        .accessibilityIdentifier("run.nextWave")
                } else {
                    Button(inn.battlePaused ? "계속" : "멈춤") { inn.togglePause() }
                        .buttonStyle(WoodButtonStyle())
                        .frame(width: 84)
                        .accessibilityIdentifier("run.pause")
                }
            }
        }
    }

    private var openRoomButton: some View {
        Button {
            inn.openRoom()
        } label: {
            HStack(spacing: 4) {
                Text("방 열기")
                PixelImage(name: "icon_silver", unit: 1.5)
                Text("\(inn.run.roomCost)")
            }
        }
        .buttonStyle(WoodButtonStyle())
        .frame(width: 128)
        .disabled(!inn.run.canOpenRoom)
        .accessibilityIdentifier("run.openRoom")
    }

    private var soupButton: some View {
        Button {
            inn.serveSoup()
        } label: {
            HStack(spacing: 4) {
                if let bowl = PixelArt.cgImage("ui_soup") {
                    Image(decorative: bowl, scale: 1).interpolation(.none).resizable().frame(width: 22, height: 22)
                }
                Text(inn.live.soupUsed ? "수프 없음" : "수프 +\(inn.live.soupAmount) ×\(inn.live.soupLeft)")
            }
        }
        .buttonStyle(WoodButtonStyle())
        .frame(width: 150)
        .disabled(inn.live.soupUsed)
        .accessibilityIdentifier("run.soup")
    }

    // MARK: - Modals

    @ViewBuilder private func modalView(_ modal: Modal, area: CGSize) -> some View {
        switch modal {
        case .draft: draftModal(area: area)
        case .morning: morningModal(area: area)
        case .ending: endingModal(area: area)
        }
    }

    /// Scrolls only when the content is taller than the screen; otherwise it sits in the middle.
    private func centered<Content: View>(_ area: CGSize, @ViewBuilder content: () -> Content) -> some View {
        ScrollView(.vertical, showsIndicators: false) {
            content()
                .padding(.vertical, 10)
                .frame(maxWidth: .infinity)
                .frame(minHeight: area.height)
        }
    }

    private func draftModal(area: CGSize) -> some View {
        let run = inn.run
        let count = CGFloat(max(3, run.offer.count))
        let width = max(132, min(200, (area.width - 60 - 14 * count) / count))
        let height = max(220, min(268, area.height - 130))
        return centered(area) {
            VStack(spacing: 12) {
                VStack(spacing: 3) {
                    if run.choosingParty {
                        Text("여정을 함께할 손님 · \(RunState.startingPicks - run.startPicksLeft + 1)/\(RunState.startingPicks)").nightText(18, bold: true)
                        Text("두 명을 골라 첫 파티를 꾸려요. 공격하는 손님이 한 명은 있어야 해요").nightText(12)
                    } else {
                        Text("\(run.night)째 날 · 손님이 찾아왔어요").nightText(18, bold: true)
                        Text("한 명을 맞이해 함께 밤을 지켜요").nightText(12)
                    }
                }
                if !run.hasRoom && !run.choosingParty {
                    HStack(spacing: 8) {
                        Text("방이 꽉 찼어요 (\(run.guests.count)/\(run.rooms))").nightText(12, bold: true)
                        if run.rooms < RunState.maxRooms { openRoomButton }
                    }
                }
                HStack(alignment: .top, spacing: 14) {
                    ForEach(Array(run.offer.enumerated()), id: \.element) { index, guest in
                        offerCard(guest, width: width, height: height, tilt: [-1.2, 0.8, -0.4, 1.0][index % 4])
                    }
                }
                if run.canSkipOffer {
                    Button("이번엔 보내기 · 은화 +\(RunState.skipSilver)") { inn.skipOffer() }
                        .buttonStyle(WoodButtonStyle())
                        .frame(width: 230)
                }
            }
        }
    }

    private func offerCard(_ guest: Guest, width: CGFloat, height: CGFloat, tilt: Double) -> some View {
        let spec = guest.spec
        let run = inn.run
        let open = run.canWelcome(guest)
        let fighter = spec.ability.attacks
        let reason = !run.hasRoom ? "방이 없어요" : run.choosingParty ? "공격수가 필요해요" : "맞이할 수 없어요"
        return VStack(alignment: .leading, spacing: 3) {
            HStack(alignment: .bottom, spacing: 0) {
                GuestPhoto(guest: guest, width: width * 0.46, height: height * 0.30, tilt: -1)
                Spacer(minLength: 0)
                GuestSprite(guest: guest, height: height * 0.22)
            }
            .padding(.top, 6)
            Text(guest.name).inkText(14, bold: true)
            HStack(spacing: 4) {
                Text(guest.role + " · 체력 \(spec.hp)").inkText(10, color: innInk.opacity(0.7))
                if fighter { Text("공격").inkText(9, bold: true, color: innRedInk).padding(.horizontal, 3).overlay(Rectangle().strokeBorder(innRedInk.opacity(0.7), lineWidth: 1)) }
            }
            Text(guest.detail).inkText(10).lineLimit(3).minimumScaleFactor(0.8)
            Text("소원 · " + spec.wish.text).inkText(10, bold: true).lineLimit(2).minimumScaleFactor(0.8)
            if !spec.disturbedBy.isEmpty {
                Text("싫어함 · " + spec.disturbedBy.map(\.name).joined(separator: ", "))
                    .inkText(10, color: innRedInk)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
            }
            HStack(spacing: 4) {
                relicIcon(spec.relic, size: 16)
                Text("선물 · " + spec.relic.name).inkText(10, bold: true).lineLimit(1).minimumScaleFactor(0.8)
            }
            Spacer(minLength: 0)
            Button(open ? "맞이하기" : reason) { inn.welcome(guest) }
                .buttonStyle(WoodButtonStyle())
                .disabled(!open)
                .accessibilityIdentifier("run.offer." + guest.rawValue)
        }
        .frame(width: width, height: height, alignment: .topLeading)
        .paper(padding: 9)
        .opacity(open ? 1 : 0.7)
        .rotationEffect(.degrees(tilt))
    }

    private func morningModal(area: CGSize) -> some View {
        let run = inn.run
        let width = max(150, min(190, (area.width - 120) / 3))
        let height = max(200, min(236, area.height - 170))
        return centered(area) {
            VStack(spacing: 12) {
                VStack(spacing: 6) {
                    Text("\(run.night)째 아침").inkText(18, bold: true)
                    if let report = run.report { reportLine(report) }
                    Text(run.farewells.isEmpty ? "아직 소원을 이룬 손님이 없어요." :
                                                 "소원을 이룬 손님을 배웅하면 선물을 남기고 방이 비어요. 더 머물게 해도 돼요.")
                        .inkText(11, color: innInk.opacity(0.75))
                        .multilineTextAlignment(.center)
                }
                .frame(maxWidth: 480)
                .paper()
                if !run.farewells.isEmpty {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(alignment: .top, spacing: 14) {
                            ForEach(run.farewells) { guest in
                                farewellCard(guest, width: width, height: height)
                            }
                        }
                        .padding(.horizontal, 16)
                        .padding(.vertical, 6)
                    }
                    .frame(maxWidth: CGFloat(run.farewells.count) * (width + 32) + 32)
                }
                Button(run.farewells.isEmpty ? "다음 날로" : "모두 머물게 하고 다음 날로") { inn.nextDay() }
                    .buttonStyle(WoodButtonStyle(large: true))
                    .frame(width: 290)
                    .accessibilityIdentifier("run.next")
            }
        }
    }

    private func farewellCard(_ guest: Guest, width: CGFloat, height: CGFloat) -> some View {
        let spec = guest.spec
        return VStack(alignment: .leading, spacing: 4) {
            ZStack(alignment: .bottomTrailing) {
                GuestPhoto(guest: guest, width: width * 0.62, height: height * 0.40, tilt: -1.5)
                InkStamp(text: "소원 성취", unit: 1.0)
                    .offset(x: 12, y: 10)
            }
            .frame(maxWidth: .infinity)
            .padding(.top, 6)
            Text(guest.name).inkText(14, bold: true)
            Text("✓ " + spec.wish.text).inkText(10, color: innRedInk).lineLimit(2).minimumScaleFactor(0.8)
            HStack(spacing: 4) {
                relicIcon(spec.relic, size: 16)
                Text("선물 · " + spec.relic.name).inkText(10, bold: true).lineLimit(1).minimumScaleFactor(0.8)
            }
            Spacer(minLength: 0)
            Button("배웅하기") {
                inn.farewell(guest)
                gift = guest
            }
            .buttonStyle(WoodButtonStyle())
            .accessibilityIdentifier("run.farewell." + guest.rawValue)
        }
        .frame(width: width, height: height, alignment: .topLeading)
        .paper(padding: 9)
    }

    private func reportLine(_ report: NightReport) -> some View {
        VStack(spacing: 4) {
            if !report.won {
                Text("파티가 모두 쓰러졌어요 · 등불 −\(report.lanternLost)").inkText(12, bold: true, color: innRedInk)
            }
            HStack(spacing: 14) {
                Text("처치 \(report.killed)")
                Text("쓰러짐 \(report.fallen)")
                if report.repaired > 0 { Text("약초 수리 +\(report.repaired)") }
                HStack(spacing: 3) {
                    PixelImage(name: "icon_silver", unit: 1.5)
                    Text("+\(report.silver)")
                }
            }
            .inkText(12, bold: true)
            if !report.wishes.isEmpty {
                Text("✓ 소원 성취 · " + report.wishes.map(\.name).joined(separator: ", "))
                    .inkText(12, bold: true, color: innRedInk)
            }
        }
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier("run.report")
    }

    private func endingModal(area: CGSize) -> some View {
        let run = inn.run
        let cleared = run.phase == .cleared
        let everyone = run.departed + run.guests
        return centered(area) {
            VStack(spacing: 10) {
                Text(cleared ? "여정 완료" : "등불이 꺼졌어요").inkText(20, bold: true)
                Text(cleared ? "세 밤을 모두 지켰어요. 숲길이 다시 밝아졌어요." :
                               "\(run.night)째 밤에 여정이 끝났어요. 다른 손님, 다른 줄로 다시 도전해요.")
                    .inkText(12)
                    .multilineTextAlignment(.center)
                if let report = run.report { reportLine(report) }
                if !everyone.isEmpty {
                    HStack(spacing: 10) {
                        ForEach(everyone) { guest in
                            let left = run.departed.contains(guest)
                            VStack(spacing: 3) {
                                GuestPhoto(guest: guest, width: 46, height: 60, tilt: left ? -2 : 1)
                                    .opacity(left ? 1 : 0.75)
                                Text(left ? "배웅" : "머묾").inkText(10, bold: left, color: left ? innRedInk : innInk.opacity(0.6))
                            }
                        }
                    }
                    .padding(.top, 4)
                }
                if !run.relics.isEmpty {
                    HStack(spacing: 4) {
                        ForEach(run.relics) { relic in relicIcon(relic, size: 20) }
                    }
                }
                HStack(spacing: 10) {
                    Button("타이틀로", action: back).buttonStyle(WoodButtonStyle())
                    Button("새 여정") { inn.newRun() }
                        .buttonStyle(WoodButtonStyle())
                        .accessibilityIdentifier("run.restart")
                }
                .frame(width: 300)
            }
            .frame(maxWidth: 520)
            .paper(padding: 16)
        }
    }

    private func giftView(_ guest: Guest) -> some View {
        let relic = guest.spec.relic
        return VStack(spacing: 8) {
            Text(guest.name + "이(가) 방명록에 한마디를 남겼어요").inkText(11, color: innInk.opacity(0.7))
            HStack(alignment: .center, spacing: 14) {
                GuestPhoto(guest: guest, width: 70, height: 92, tilt: -2)
                Text("“" + guest.guestbookLine + "”")
                    .inkText(12)
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(width: 170, alignment: .leading)
            }
            PixelImage(name: "ui_rule", unit: 1.2)
            HStack(spacing: 8) {
                relicIcon(relic, size: 34)
                VStack(alignment: .leading, spacing: 2) {
                    Text(relic.name).inkText(15, bold: true)
                    Text(relic.detail).inkText(11).fixedSize(horizontal: false, vertical: true)
                }
            }
            Text("이번 여정 동안 계속 적용돼요.").inkText(10, color: innInk.opacity(0.6))
            Button("받기") { gift = nil }
                .buttonStyle(WoodButtonStyle())
                .frame(width: 140)
                .accessibilityIdentifier("run.gift.ok")
        }
        .frame(width: 300)
        .paper(padding: 16)
    }

    // MARK: - Pieces

    @ViewBuilder private func relicIcon(_ relic: Relic, size: CGFloat) -> some View {
        if let icon = PixelArt.cgImage("relic_" + relic.rawValue) {
            Image(decorative: icon, scale: 1).interpolation(.none).resizable().frame(width: size, height: size)
        } else {
            Text("◆").inkText(size * 0.6, color: innRedInk).frame(width: size, height: size)
        }
    }
}
