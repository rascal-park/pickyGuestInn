import SpriteKit
import SwiftUI

/// One journey: night 1 (fixed slimes) -> reward -> maintenance -> doors -> night 2 -> ... -> night 3 with the Slime King.
/// Party is shaped only in the maintenance screen (guests join or are turned away, rows are swapped). No editing during a fight.
struct BattleScreen: View {
    let back: () -> Void
    var resume = false
    @StateObject private var battle = BattleScene(size: CGSize(width: 667, height: 375))
    @StateObject private var journey = JourneyState()
    @State private var showPause = false
    @State private var confirmQuit = false
    @AppStorage(InnSound.musicKey) private var musicOn = true
    @AppStorage(InnSound.effectsKey) private var effectsOn = true
    @AppStorage(InnHaptic.key) private var hapticOn = true
    @AppStorage(InnSound.sfxVolumeKey) private var sfxVol = 0.55
    @State private var openSynergy: String?
    @State private var pickedReward: String?
    private enum Hub { case home, shop, recruit, lineup }
    @State private var hub: Hub = .home

    private let paper = Color(red: 0.95, green: 0.8, blue: 0.6)

    var body: some View {
        ZStack {
            SpriteView(scene: battle).ignoresSafeArea()
            if journey.step == .fight && battle.phase == .fight { hud }
            switch journey.step {
            case .prepare: prepare
            case .reward: reward
            case .maintenance: maintenance
            case .doors: doors
            case .event: eventView
            case .ended: ended
            case .fight: EmptyView()
            }
            if showPause { pauseMenu }
            #if DEBUG
            if !journey.statDelta.isEmpty && journey.step != .fight {
                VStack { Spacer()
                    Text(journey.statDelta).font(.system(size: 13, weight: .bold)).foregroundColor(.white)
                        .padding(.horizontal, 12).padding(.vertical, 6).background(Color.black.opacity(0.75)).cornerRadius(8).padding(.bottom, 12)
                }.allowsHitTesting(false)
            }
            #endif
        }
        .background(Color.black)
        .onAppear {
            InnSound.music(.camp)
            battle.onFinish = { win, hp, wishes in
                DispatchQueue.main.asyncAfter(deadline: .now() + 1.6) { journey.fightEnded(win: win, hp: hp, wishes: wishes) }
            }
            if resume { journey.resume() }
            if ProcessInfo.processInfo.arguments.contains("-autostart") { journey.startFight() }
        }
        .onChange(of: journey.step) { step in
            if step == .fight {
                battle.start(party: journey.party, buffs: journey.effectiveBuffs,
                             encounter: JourneyState.encounter(night: journey.night, door: journey.door, level: journey.level), rules: Set(journey.ruleCards + journey.relics))
                InnSound.music(.battle)
            } else {
                InnSound.music(.camp)
            }
        }
        .onChange(of: battle.waveText) { text in
            if journey.step == .fight && battle.phase == .fight { InnSound.music(text.contains("보스") ? .boss : .battle) }
        }
    }

    // MARK: HUD
    private var hud: some View {
        VStack {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("\(journey.night)/\(JourneyState.totalNights)번째 밤 · " + battle.waveText).font(.system(size: 13, weight: .bold))
                    if journey.ids.contains(where: { InnBond.table[$0] != nil }) {
                        HStack(spacing: 4) {
                            Text("◇ 인연").font(.system(size: 12, weight: .bold))
                            ForEach(0..<4, id: \.self) { Text($0 < battle.bondCount ? "●" : "○").font(.system(size: 12)) }
                            Text(battle.bondHalted ? "정지" : "\(battle.bondCount)/4").font(.system(size: 12))
                        }
                        .foregroundColor(Color(red: 1, green: 0.95, blue: 0.8)).padding(.horizontal, 8).frame(height: 24)
                        .background(Capsule().fill(Color(red: 0.08, green: 0.1, blue: 0.22).opacity(0.85)))
                        .accessibilityLabel("여관 인연, 공격 4회 중 \(battle.bondCount)회")
                    }
                    synergyChips(JourneyState.synergyProgress(for: journey.ids), lit: battle.litSynergies, compact: true)
                    if !battle.chainText.isEmpty {
                        Text(battle.chainText).font(.system(size: 16, weight: .heavy)).foregroundColor(.orange)
                    }
                }
                Spacer()
                HStack(spacing: 8) {
                    Button("Ⅱ") { openPause() }
                    Button(battle.speedMultiplier == 1 ? "1x" : "2x") { battle.toggleSpeed() }
                }
                .buttonStyle(.bordered).tint(.gray)
            }
            Spacer()
        }
        .padding(10).foregroundColor(.white)
    }

    // MARK: night 1 card
    private var prepare: some View {
        card {
            Text("첫 번째 밤").font(.system(size: 22, weight: .heavy))
            Text("여관주인과 함께할 첫 손님을 1~2명 고르세요. 문 너머에서 슬라임이 몰려옵니다.").font(.system(size: 13))
            ForEach(journey.visitors, id: \.self) { id in
                let spec = BattleScene.specs[id]
                let on = journey.ids.contains(id)
                Button { journey.toggleStart(id) } label: {
                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text((on ? "✓ " : "") + (spec?.name ?? id)).font(.system(size: 13, weight: .bold))
                            if let spec { Text("체력 \(Int(spec.hp)) · 공격 \(Int(spec.atk)) · 간격 \(String(format: "%.1f", spec.cooldown))초")
                                .font(.system(size: 10)).foregroundColor(.gray) }
                            if let w = JourneyState.wishText[id] { Text("소원 · " + w).font(.system(size: 10)).foregroundColor(paper) }
                        }
                        Spacer()
                    }
                }
                .buttonStyle(.borderedProminent).tint(on ? .brown : Color(red: 0.25, green: 0.18, blue: 0.3))
                .disabled(!on && journey.startGuests >= JourneyState.maxStartGuests)
            }
            if !journey.startRelics.isEmpty {
                Text("첫 소품을 하나 고르세요.").font(.system(size: 12, weight: .bold))
                ForEach(journey.startRelics, id: \.self) { id in
                    let on = journey.relics.contains(id)
                    Button { journey.toggleStartRelic(id) } label: {
                        Text((on ? "✓ " : "") + (ShopData.relic(id).map { "\($0.name) · \($0.text)" } ?? id)).font(.system(size: 11, weight: .bold))
                    }.buttonStyle(.borderedProminent).tint(on ? .brown : Color(red: 0.25, green: 0.18, blue: 0.3))
                }
            }
            if MetaProgress.load().maxLevel > 0 {
                HStack {
                    Button("−") { journey.setLevel(journey.level - 1) }.buttonStyle(.bordered)
                    Text(journey.level == 0 ? "보통의 밤" : "더 긴 밤 \(journey.level)단계 (적 +\(journey.level * 8)%)").font(.system(size: 12, weight: .bold))
                    Button("+") { journey.setLevel(journey.level + 1) }.buttonStyle(.bordered)
                }
            }
            lineupPicker
            synergyList
            Button("문을 연다") { journey.visitors = []; journey.startFight() }
                .buttonStyle(.borderedProminent).tint(.brown).disabled(journey.startGuests < 1 || !journey.startChoiceDone)
            Button("타이틀로") { back() }.font(.system(size: 12))
        }
    }

    // MARK: reward (wish)
    private var reward: some View {
        card {
            Text("\(journey.night)번째 밤을 넘겼다").font(.system(size: 22, weight: .heavy))
            ForEach(journey.newWishes, id: \.self) { id in
                Text("✓ \(BattleScene.specs[id]?.name ?? id)의 소원이 이루어졌다 · " + (JourneyState.wishText[id] ?? "") + " (체력·공격 +10%)")
                    .font(.system(size: 12, weight: .bold)).foregroundColor(paper)
            }
            Text(journey.night == 1 ? "첫 밤의 선물이다. 카드 한 장을 고르세요." : "하나를 고르세요. (\(journey.rewardOptions.count)택1)").font(.system(size: 13))
            HStack(spacing: 6) {
                ForEach(journey.rewardOptions, id: \.self) { id in
                    let info = JourneyState.rewardInfo(id)
                    Button { pickedReward = id } label: {
                        VStack(spacing: 3) {
                            Text((pickedReward == id ? "✓ " : "") + info.tag).font(.system(size: 10, weight: .bold)).foregroundColor(info.tag == "저주" ? .red : (info.tag == "희귀" ? .yellow : paper))
                            Text(info.name).font(.system(size: 12, weight: .bold))
                            Text(info.text).font(.system(size: 10)).foregroundColor(paper)
                        }.frame(width: 104, height: 84)
                    }
                    .tint(pickedReward == id ? Color(red: 0.75, green: 0.5, blue: 0.2) : .brown)
                }
            }
            .buttonStyle(.borderedProminent).multilineTextAlignment(.center)
            Button(pickedReward == nil ? "카드를 먼저 고르세요" : "이걸로 받기") {
                if let id = pickedReward { pickedReward = nil; journey.pickReward(id) }
            }
            .buttonStyle(.borderedProminent).tint(.brown).disabled(pickedReward == nil)
            HStack(spacing: 12) {
                Button("다시 뽑기 (\(journey.rerollCost == 0 ? "무료" : "\(journey.rerollCost)G"))") { pickedReward = nil; journey.rerollReward() }
                    .disabled(!journey.canReroll)
                Button("넘기기 (+\(journey.skipGold)G)") { pickedReward = nil; journey.skipReward() }
                Text("보유 \(journey.gold)G").font(.system(size: 11)).foregroundColor(.gray)
            }
            .buttonStyle(.bordered).font(.system(size: 12))
            if !journey.relics.isEmpty {
                Text("소품: " + journey.relics.compactMap { ShopData.relic($0)?.name }.joined(separator: ", ")).font(.system(size: 10)).foregroundColor(paper)
            }
        }
    }

    // MARK: maintenance
    @ViewBuilder private var maintenance: some View {
        switch hub {
        case .recruit: InnRecruitScreen(journey: journey) { hub = .home }
        case .lineup: InnLineupScreen(journey: journey) { hub = .home }
        case .shop: InnShopScreen(journey: journey) { hub = .home }
        default:
            InnHubScreen(journey: journey, openShop: { hub = .shop }, openRecruit: { hub = .recruit }, openLineup: { hub = .lineup })
                .onChange(of: journey.step) { _ in hub = .home }
        }
    }

    private var hubHome: some View {
        VStack(spacing: 8) {
            Text("여관").font(.system(size: 22, weight: .heavy))
            Text("다음 문을 열기 전에 정리합니다. 전투 중에는 바꿀 수 없습니다.").font(.system(size: 12)).foregroundColor(.gray)
            HStack(spacing: 8) {
                Button(journey.shopOpen ? "상점" : "상점 (닫힘)") { hub = .shop }.disabled(!journey.shopOpen)
                Button(journey.visitors.isEmpty ? "손님 영입 (없음)" : "손님 영입 (\(journey.visitors.count))") { hub = .recruit }.disabled(journey.visitors.isEmpty)
                Button("배치") { hub = .lineup }
            }
            .buttonStyle(.borderedProminent).tint(Color(red: 0.45, green: 0.3, blue: 0.2))
            Button("다음 밤") { journey.openDoors() }.buttonStyle(.borderedProminent).tint(.brown)
        }
    }

    /// Recruit screen. Full party is allowed: pick who leaves (innkeeper excluded) after seeing the bond change.
    private var recruitPanel: some View {
        VStack(spacing: 8) {
            Text("손님 영입").font(.system(size: 20, weight: .heavy))
            if let joining = journey.joining {
                replacePanel(joining)
            } else {
                if journey.party.count >= JourneyState.maxParty {
                    Text("여관이 가득 찼습니다. 받으면 손님 한 명이 떠납니다.").font(.system(size: 11)).foregroundColor(.gray)
                }
                ForEach(journey.visitors, id: \.self) { id in visitorRow(id) }
                if journey.visitors.isEmpty { Text("더 찾아온 손님이 없습니다.").font(.system(size: 12)).foregroundColor(.gray) }
            }
        }
    }

    private var shopPanel: some View {
        VStack(spacing: 6) {
            Text("떠돌이 상인 · 보유 \(journey.gold)골드").font(.system(size: 13, weight: .bold))
            if !journey.relics.isEmpty {
                Text("소품: " + journey.relics.compactMap { ShopData.relic($0)?.name }.joined(separator: ", ")).font(.system(size: 10)).foregroundColor(paper)
            }
            shopSection("카드", journey.stock.filter { ShopData.card($0) != nil })
            shopSection("소품", journey.stock.filter { ShopData.relic($0) != nil })
            shopSection("회복", journey.stock.filter { $0.hasPrefix("heal") })
            shopSection("손님 소개", journey.stock.filter { $0.hasPrefix("g_") })
            if journey.stock.isEmpty { Text("모두 팔렸습니다.").font(.system(size: 11)).foregroundColor(.gray) }
        }
        .padding(8).background(RoundedRectangle(cornerRadius: 8).fill(Color.white.opacity(0.06)))
    }

    @ViewBuilder private func shopSection(_ title: String, _ ids: [String]) -> some View {
        if !ids.isEmpty {
            VStack(spacing: 4) {
                Text("— \(title) —").font(.system(size: 10, weight: .bold)).foregroundColor(paper).frame(maxWidth: .infinity, alignment: .leading)
                ForEach(ids, id: \.self) { id in
                    let c = ShopData.card(id), r = ShopData.relic(id)
                    let gid = id.hasPrefix("g_") ? String(id.dropFirst(2)) : nil
                    let name = id == "heal" ? "체력 회복" : (id == "heal_big" ? "큰 체력 회복" : (gid.flatMap { BattleScene.specs[$0]?.name } ?? c?.name ?? r?.name ?? id))
                    let text = id == "heal" ? "전원 체력 40% 회복" : (id == "heal_big" ? "전원 체력 80% 회복" : (gid != nil ? ("소원 · " + (JourneyState.wishText[gid!] ?? "")) : (c?.text ?? r?.text ?? "")))
                    let tag = c?.rare == true ? "희귀 · " : ""
                    let full = gid != nil && journey.party.count >= JourneyState.maxParty
                    HStack {
                        VStack(alignment: .leading, spacing: 1) {
                            Text(tag + name).font(.system(size: 12, weight: .bold))
                            Text(text).font(.system(size: 10)).foregroundColor(.gray)
                        }
                        Spacer()
                        Button(full ? "만석" : "\(journey.price(id))G") { journey.buy(id) }
                            .buttonStyle(.borderedProminent).tint(.brown).disabled(full || journey.gold < journey.price(id))
                    }
                }
            }
        }
    }

    // MARK: 수상한 문 event
    private var eventView: some View {
        card {
            if let e = journey.eventId.flatMap({ EventData.event($0) }) {
                Text("\(e.kind) · \(e.name)").font(.system(size: 20, weight: .heavy))
                Text(e.text).font(.system(size: 13)).multilineTextAlignment(.center)
                if let r = journey.eventResult {
                    Text(r).font(.system(size: 13, weight: .bold)).foregroundColor(paper).multilineTextAlignment(.center)
                    Button("다음 문으로") { journey.finishEvent() }.buttonStyle(.borderedProminent).tint(.brown)
                } else {
                    ForEach(e.options) { o in
                        Button(o.text) { journey.chooseEvent(o) }
                            .buttonStyle(.borderedProminent).tint(.brown).disabled(!journey.eventEnabled(o))
                    }
                }
                Text("보유 \(journey.gold)G").font(.system(size: 11)).foregroundColor(.gray)
            } else {
                Button("다음 문으로") { journey.finishEvent() }.buttonStyle(.borderedProminent).tint(.brown)
            }
        }
    }

    private func visitorRow(_ id: String) -> some View {
        let spec = BattleScene.specs[id]
        let gain = journey.previewGain(id)
        return HStack(spacing: 10) {
            GuestIdleSprite(id: id, height: 112)
            VStack(alignment: .leading, spacing: 2) {
                Text("손님 · \(spec?.name ?? id)").font(.system(size: 13, weight: .bold))
                if let spec { Text("체력 \(Int(spec.hp)) · 공격 \(Int(spec.atk)) · 간격 \(String(format: "%.1f", spec.cooldown))초")
                    .font(.system(size: 10)).foregroundColor(.gray) }
                if let w = JourneyState.wishText[id] { Text("소원 · " + w).font(.system(size: 10)).foregroundColor(paper) }
                if gain.isEmpty { Text("새 시너지 없음").font(.system(size: 11)).foregroundColor(.gray) }
                ForEach(gain, id: \.self) { Text("▲ " + $0).font(.system(size: 11, weight: .bold)).foregroundColor(.green) }
            }
            Spacer(minLength: 4)
            Button("받는다") { journey.accept(id) }.buttonStyle(.borderedProminent).tint(.brown)
            Button("돌려보낸다") { journey.refuse(id) }.buttonStyle(.bordered).tint(.gray)
        }
        .font(.system(size: 12))
        .padding(8).background(RoundedRectangle(cornerRadius: 8).fill(Color.white.opacity(0.06)))
    }

    /// Party is full: choose who makes room. The innkeeper is mandatory and is not offered.
    private func replacePanel(_ id: String) -> some View {
        VStack(spacing: 6) {
            Text("\(BattleScene.specs[id]?.name ?? id)을(를) 받으려면 누가 떠나야 할까요?").font(.system(size: 12, weight: .bold))
            HStack(spacing: 6) {
                ForEach(Array(journey.party.enumerated()).filter { $0.element.id != "innkeeper" }, id: \.offset) { i, m in
                    do {
                        let d = journey.previewReplace(id, leaving: i)
                        VStack(spacing: 2) {
                            Button("\(BattleScene.specs[m.id]?.name ?? m.id)") { journey.replace(at: i) }
                                .buttonStyle(.borderedProminent).tint(Color(red: 0.5, green: 0.25, blue: 0.2))
                            ForEach(d.gain, id: \.self) { Text("▲ " + $0).font(.system(size: 10, weight: .bold)).foregroundColor(.green) }
                            ForEach(d.lose, id: \.self) { Text("▼ " + $0).font(.system(size: 10, weight: .bold)).foregroundColor(.red) }
                        }
                    }
                }
                Button("취소") { journey.cancelJoin() }.buttonStyle(.bordered).tint(.gray)
            }
            .font(.system(size: 12))
        }
        .padding(8).background(RoundedRectangle(cornerRadius: 8).fill(Color.white.opacity(0.06)))
    }

    // MARK: doors
    private var doors: some View {
        card {
            Text(journey.night == 1 ? "첫 번째 분기" : "문을 고르세요").font(.system(size: 22, weight: .heavy))
            Text("\(journey.night + 1)번째 밤으로 이어지는 문입니다. 무엇이 기다리는지 보고 고르세요.").font(.system(size: 12))
            HStack(spacing: 8) {
                ForEach(journey.doors) { d in
                    Button { journey.choose(d) } label: {
                        VStack(spacing: 5) {
                            Text("🚪").font(.system(size: 26))
                            Text(d.name).font(.system(size: 13, weight: .bold))
                            Text(d.hint).font(.system(size: 10)).frame(minHeight: 42, alignment: .top)
                            Text(d.reward).font(.system(size: 10, weight: .bold)).foregroundColor(paper)
                            if let p = journey.foePreview(d) { Text(p).font(.system(size: 9)).foregroundColor(.cyan) }
                        }
                        .multilineTextAlignment(.center).frame(width: 142)
                    }
                }
            }
            .buttonStyle(.borderedProminent).tint(Color(red: 0.25, green: 0.18, blue: 0.3))
        }
    }

    // MARK: end of run
    private var ended: some View {
        card {
            Text(journey.cleared ? "문틈으로 아침빛이 스며든다." : "여관의 불이 꺼졌다").font(.system(size: 22, weight: .heavy))
            Text(journey.cleared ? "여관의 밤이 한 뼘 짧아졌다. (\(JourneyState.clearCount)번째 아침)" : "\(journey.night)번째 밤에서 파티가 쓰러졌습니다.").font(.system(size: 13))
            let meta = MetaProgress.load()
            Text("여관 평판 +\(journey.repGain)  (합계 \(meta.reputation)" + (meta.nextTier.map { " / 다음 \($0)" } ?? "") + ")")
                .font(.system(size: 12, weight: .semibold)).foregroundColor(.orange)
            if !journey.newTiers.isEmpty { Text("평판 단계 \(meta.tier) 도달!").font(.system(size: 12)).foregroundColor(.yellow) }
            VStack(alignment: .leading, spacing: 2) {
                ForEach(Array(journey.log.enumerated()), id: \.offset) { Text("· " + $0.element).font(.system(size: 11)).foregroundColor(.gray) }
            }
            HStack {
                Button("새 여정") { journey.reset() }.buttonStyle(.borderedProminent).tint(.brown)
                Button(journey.cleared ? "아침을 맞으러 타이틀로" : "타이틀로") { back() }.buttonStyle(.bordered).tint(.gray)
            }
        }
    }

    // MARK: parts
    /// Two rows of two. Tap a guest, then another one to swap their places.
    private var lineupPicker: some View {
        VStack(spacing: 6) {
            Text("자리 정하기 · 두 명을 차례로 누르면 자리가 바뀝니다 (여관주인: 앞열 열쇠·탱커 / 뒷열 랜턴·딜러)").font(.system(size: 11)).foregroundColor(.gray)
            ForEach(0..<2, id: \.self) { row in
                HStack(spacing: 8) {
                    Text(row == 0 ? "앞열" : "뒷열").font(.system(size: 11, weight: .bold)).frame(width: 34)
                    ForEach(0..<2, id: \.self) { col in
                        let i = row * 2 + col
                        if i < journey.party.count {
                            let m = journey.party[i]
                            Button("\(BattleScene.specs[m.id]?.name ?? "")" + (m.id == "innkeeper" ? "(\(JourneyState.keeperRole(slot: i)))" : "") + "  \(Int((m.hpFrac * 100).rounded()))%") { journey.tapSlot(i) }
                                .buttonStyle(.borderedProminent)
                                .tint(journey.picking == i ? .orange : Color(red: 0.35, green: 0.26, blue: 0.2))
                                .frame(width: 138)
                        } else {
                            Text("빈 자리").font(.system(size: 11)).foregroundColor(.gray).frame(width: 138)
                        }
                    }
                }
            }
        }
    }

    /// Chips: bright = on, dim = "name 1/2". Tap one for its effect and what is missing.
    private func synergyChips(_ list: [JourneyState.SynProgress], lit fired: Set<String> = [], compact: Bool = false) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            HStack(spacing: 4) {
                ForEach(list) { s in
                    let flash = fired.contains(s.name)
                    let c = Color(hue: s.hue, saturation: 0.55, brightness: 0.95)
                    Button { openSynergy = openSynergy == s.name ? nil : s.name } label: {
                        HStack(spacing: 3) {
                            Circle().fill(c).frame(width: 7, height: 7)
                            Text(s.name + (s.lit ? " ✔" : " \(s.have)/\(s.need)")).font(.system(size: compact ? 11 : 12, weight: s.lit ? .heavy : .regular))
                        }
                        .padding(.horizontal, 6).padding(.vertical, 3)
                        .background(Capsule().fill(s.lit ? c.opacity(flash ? 0.7 : 0.35) : Color.white.opacity(0.08)))
                        .overlay(Capsule().stroke(s.lit ? c : Color.gray.opacity(0.4), lineWidth: 1))
                        .opacity(s.lit ? 1 : 0.55)
                        .scaleEffect(flash ? 1.12 : 1)
                        .animation(.easeOut(duration: 0.25), value: flash)
                    }.buttonStyle(.plain).foregroundColor(.white)
                }
            }
            if let s = list.first(where: { $0.name == openSynergy }) {
                Text(s.lit ? s.text : "\(s.missing.joined(separator: ", "))이(가) 있으면 켜집니다. " + s.text)
                    .font(.system(size: 10)).foregroundColor(paper).frame(maxWidth: 330, alignment: .leading)
            }
        }
    }

    private var synergyList: some View {
        let list = JourneyState.synergyProgress(for: journey.ids)
        return VStack(alignment: .leading, spacing: 3) {
            if list.isEmpty { Text("활성 시너지 없음").font(.system(size: 11)).foregroundColor(.gray) }
            else { synergyChips(list) }
            ForEach(list.filter { $0.lit }) { Text("◆ \($0.name): \($0.text)").font(.system(size: 11)).foregroundColor(paper) }
        }
    }

    private func card<C: View>(@ViewBuilder _ content: @escaping () -> C) -> some View {
        ZStack {
            Color.black.opacity(0.78).ignoresSafeArea()
            // Landscape screens are short: scroll when the card is taller than the screen, centre it otherwise.
            GeometryReader { proxy in
                ScrollView(.vertical, showsIndicators: true) {
                    VStack(spacing: 9) { content() }
                        .padding(18).frame(maxWidth: 560).foregroundColor(.white)
                        .background(RoundedRectangle(cornerRadius: 10).fill(Color(red: 0.10, green: 0.08, blue: 0.15)))
                        .padding(.vertical, 8)
                        .frame(maxWidth: .infinity, minHeight: proxy.size.height)
                }
            }
        }
    }

    // MARK: pause menu
    private var pauseMenu: some View {
        ZStack {
            Color.black.opacity(0.7).ignoresSafeArea()
            VStack(spacing: 10) {
                Text(confirmQuit ? "여정을 포기할까요?" : "일시정지").font(.system(size: 22, weight: .heavy))
                if confirmQuit {
                    Text("이번 여정은 여기서 끝나고 진행 상황은 사라집니다. 지금까지의 평판은 남습니다.")
                        .font(.system(size: 12)).multilineTextAlignment(.center)
                    Button("포기하고 타이틀로") { showPause = false; confirmQuit = false; journey.forfeit() }
                        .buttonStyle(.borderedProminent).tint(.red)
                    Button("돌아가기") { confirmQuit = false }.buttonStyle(.bordered).tint(.gray)
                } else {
                    Button("계속하기") { closePause() }.buttonStyle(.borderedProminent).tint(.brown)
                    Toggle("배경 음악", isOn: $musicOn).toggleStyle(.switch).frame(width: 170)
                        .onChange(of: musicOn) { _ in InnSound.refreshMusic() }
                    Toggle("효과음", isOn: $effectsOn).toggleStyle(.switch).frame(width: 170)
                    Slider(value: $sfxVol, in: 0.1...1).frame(width: 170).disabled(!effectsOn)
                    Toggle("진동", isOn: $hapticOn).toggleStyle(.switch).frame(width: 170)
                    Button("타이틀로 나가기") { confirmQuit = true }.buttonStyle(.bordered).tint(.gray)
                }
            }
            .padding(20).frame(width: 300).foregroundColor(.white)
            .background(RoundedRectangle(cornerRadius: 10).fill(Color(red: 0.10, green: 0.08, blue: 0.15)))
        }
    }

    private func openPause() { if !battle.halted { battle.togglePause() }; confirmQuit = false; showPause = true }
    private func closePause() { if battle.halted { battle.togglePause() }; showPause = false; confirmQuit = false }
}

/// Title -> game: the camera dives into the keyhole of the door, the night world behind it turns into pixels,
/// then fades to black. About 1.5 s, cannot be skipped. `done` is called once, at the very end.
struct KeyholeTransition: View {
    let done: () -> Void
    @State private var start = Date()
    @State private var finished = false

    private static let hole = CGPoint(x: 0.607, y: 0.452)            // keyhole position inside the 1848 x 851 key art
    private static let zoomTime = 0.8, pixelTime = 0.5, fadeTime = 0.2
    private static let zoom: CGFloat = 14
    private static let pixelWidths = [120, 76, 48, 30]

    /// The part of the art that fills the screen at the end of the dive, drawn with fewer and fewer pixels.
    private static func pixelFrames(_ art: CGImage, aspect: CGFloat, scale: CGFloat) -> [CGImage] {
        let srcW = CGFloat(art.width), srcH = CGFloat(art.height)
        let cw = srcW / scale, ch = cw / aspect
        let rect = CGRect(x: hole.x * srcW - cw / 2, y: hole.y * srcH - ch / 2, width: cw, height: ch).integral
        guard let crop = art.cropping(to: rect) else { return [] }
        return pixelWidths.compactMap { w in
            let h = max(1, Int(CGFloat(w) / aspect))
            guard let ctx = CGContext(data: nil, width: w, height: h, bitsPerComponent: 8, bytesPerRow: 0,
                                      space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else { return nil }
            ctx.interpolationQuality = .medium
            ctx.draw(crop, in: CGRect(x: 0, y: 0, width: w, height: h))
            return ctx.makeImage()
        }
    }

    var body: some View {
        GeometryReader { proxy in
            let ins = proxy.safeAreaInsets
            let fullW = proxy.size.width + ins.leading + ins.trailing
            let fullH = proxy.size.height + ins.top + ins.bottom
            let unit = min(fullW / TitleKeyhole.gridW, fullH / TitleKeyhole.gridH)     // same placement as the title
            let art = PixelArt.cgImage("title_v5")
            let imgW = TitleKeyhole.gridW * unit, imgH = TitleKeyhole.gridH * unit
            let x0 = (fullW - imgW) / 2, y0 = (fullH - imgH) / 2
            let kh = CGPoint(x: x0 + Self.hole.x * imgW, y: y0 + Self.hole.y * imgH)
            let frames = art.map { Self.pixelFrames($0, aspect: fullW / fullH, scale: Self.zoom * imgW / CGFloat($0.width)) } ?? []
            TimelineView(.animation) { timeline in
                let t = timeline.date.timeIntervalSince(start)
                ZStack {
                    Color.black
                    if t < Self.zoomTime || frames.isEmpty, let art {
                        let p = min(1, t / Self.zoomTime), e = p * p * p            // slow start, fast dive
                        let s = pow(Self.zoom, e)
                        Image(decorative: art, scale: 1).interpolation(.high).resizable()
                            .frame(width: imgW, height: imgH)
                            .position(x: x0 + imgW / 2, y: y0 + imgH / 2)
                            .scaleEffect(s, anchor: UnitPoint(x: kh.x / fullW, y: kh.y / fullH))
                            .offset(x: (fullW / 2 - kh.x) * e, y: (fullH / 2 - kh.y) * e)
                    } else if !frames.isEmpty {
                        let step = min(frames.count - 1, Int((t - Self.zoomTime) / (Self.pixelTime / Double(frames.count))))
                        Image(decorative: frames[max(0, step)], scale: 1).interpolation(.none).resizable()
                            .frame(width: fullW, height: fullH)
                            .opacity(t < Self.zoomTime + Self.pixelTime ? 1 : max(0, 1 - (t - Self.zoomTime - Self.pixelTime) / Self.fadeTime))
                    }
                }
                .frame(width: fullW, height: fullH)
                .onChange(of: t > Self.zoomTime + Self.pixelTime + Self.fadeTime) { over in
                    if over && !finished { finished = true; done() }
                }
            }
            .frame(width: fullW, height: fullH)
            .ignoresSafeArea()
        }
        .background(Color.black.ignoresSafeArea())
        .onAppear { start = Date(); InnSound.play("welcome", volume: 0.7) }
        .allowsHitTesting(true)
    }
}


/// Full-body waiting pose (idle cut 0/1 alternating) for recruit candidates. Never cropped: scaledToFit inside a fixed box, feet on the bottom edge.
struct GuestIdleSprite: View {
    let id: String
    var height: CGFloat = 112

    var body: some View {
        TimelineView(.periodic(from: .now, by: 0.6)) { ctx in
            let frame = Int(ctx.date.timeIntervalSinceReferenceDate / 0.6) % 2
            ZStack(alignment: .bottom) {
                Ellipse().fill(Color(red: 1, green: 0.85, blue: 0.5).opacity(0.22)).frame(width: height * 0.7, height: height * 0.12)   // footlight, not a frame
                if let img = InnArt.image("b_\(id)_idle_\(frame)") {
                    Image(uiImage: img).interpolation(.none).resizable().scaledToFit().frame(width: height * 0.9, height: height)
                } else {
                    Color.clear.frame(width: height * 0.9, height: height)
                }
            }
        }
        .frame(width: height * 0.9, height: height)
    }
}
