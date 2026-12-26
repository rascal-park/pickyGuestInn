import SwiftUI
import UIKit

/// 밤 보상창 — docs/selection-preview/rewards.html(옛 시안, git cc11251). 어두운 나무색 카드로 통일하고, 등급과 종류는 테두리와 이름표 색으로 구분한다.
struct RewardScreen: View {
    @ObservedObject var journey: JourneyState
    @State private var picked: String?
    /// Where each candidate card and the strip itself sit on screen; drives the "+N" counts on both edges.
    @State private var cardFrames: [Int: CGRect] = [:]
    @State private var stripFrame: CGRect = .zero
    @State private var jumpTo: String?
    @State private var detailId: String?
    @State private var showOwned = false

    private let paper = Color(red: 0.96, green: 0.91, blue: 0.84)
    private let gold = Color(red: 0.96, green: 0.81, blue: 0.51)


    private let stripGap: CGFloat = 8

    /// Inner padding of the strip: cards never touch or cross the box line.
    private let stripInset: CGFloat = 8

    /// 목록 오른쪽 경계보다 2pt 넘게 가려진 후보 (일부만 보여도 포함). 카드마다 실제 화면 위치로 센다.
    private var hiddenIndices: [Int] {
        guard stripFrame.width > 0 else { return [] }
        return journey.rewardOptions.indices.filter { i in
            guard let f = cardFrames[i] else { return false }
            return f.maxX > stripFrame.maxX - stripInset + 2
        }
    }

    /// 왼쪽으로 지나간(일부라도 가려진) 후보.
    private var passedIndices: [Int] {
        guard stripFrame.width > 0 else { return [] }
        return journey.rewardOptions.indices.filter { i in
            guard let f = cardFrames[i] else { return false }
            return f.minX < stripFrame.minX + stripInset - 2
        }
    }

    private var allRelics: Bool {
        let ids = journey.rewardOptions
        return !ids.isEmpty && ids.allSatisfy { ShopData.relic($0) != nil }
    }

    private func epicSound() {
        guard journey.rewardOptions.contains(where: { (ShopData.card($0)?.grade ?? ShopData.relic($0)?.grade) == .epic }) else { return }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) { InnSound.play("epic", volume: 0.8) }
    }

    var body: some View {
        ZStack {
            InnBackdrop(kind: .counter)
            VStack(spacing: 0) {
                header
                Rectangle().fill(InnInk.rim).frame(height: 1).ignoresSafeArea(edges: .horizontal)
                optionStrip.frame(maxHeight: .infinity)
                    .padding(.horizontal, 4)
                    .tutorialTarget(.pickCard)
                Rectangle().fill(InnInk.rim).frame(height: 1).ignoresSafeArea(edges: .horizontal)
                footer
            }
            if let id = detailId { OfferDetail(id: id) { detailId = nil } }
            if showOwned { OwnedItemsPanel(journey: journey) { showOwned = false } }
        }
        .foregroundColor(paper)
        .onChange(of: picked) { p in if p != nil { InnSound.play("card", volume: 0.6) } }
        .onChange(of: journey.rewardOptions) { _ in epicSound() }
        .onAppear {
            epicSound()
            switch TestMode.shotPanel {      // screen captures only
            case "picked": picked = journey.rewardOptions.first
            case "detail": detailId = journey.rewardOptions.first
            case "owned": journey.relics = ["k_key", "k_bell", "k_dice"]; journey.ruleCards = ["cc_opener", "gc_hunter", "sc_fire"]; showOwned = true
            default: break
            }
        }
    }

    // MARK: option strip (가로 스크롤 한 줄 · +N장 · 선택 유지)

    private struct CardFramesKey: PreferenceKey {
        static var defaultValue: [Int: CGRect] = [:]
        static func reduce(value: inout [Int: CGRect], nextValue: () -> [Int: CGRect]) { value.merge(nextValue()) { $1 } }
    }

    private var optionStrip: some View {
        GeometryReader { geo in
            let ids = journey.rewardOptions
            let inner = max(0, geo.size.width - stripInset * 2)
            let w = ids.count > 3 ? inner * 0.29 : max(0, (inner - stripGap * 2) / 3)
            let h = max(0, geo.size.height - stripInset * 2)
            ScrollViewReader { proxy in
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: stripGap) {
                        ForEach(Array(ids.enumerated()), id: \.element) { i, id in
                            OfferCard(id: id, height: h, selected: picked == id, dimmed: picked != nil && picked != id, onTap: { picked = id }, onDetail: { detailId = id })
                                .frame(width: w, height: h).modifier(DealtCard(order: i, grade: ShopData.card(id)?.grade ?? ShopData.relic(id)?.grade)).id(id)
                                .background(GeometryReader { g in
                                    Color.clear.preference(key: CardFramesKey.self, value: [i: g.frame(in: .global)])
                                })
                        }
                    }
                    .padding(stripInset)
                }
                .onPreferenceChange(CardFramesKey.self) { cardFrames = $0 }
                .onChange(of: jumpTo) { id in
                    guard let id else { return }
                    withAnimation(.easeOut(duration: 0.25)) { proxy.scrollTo(id, anchor: .center) }
                    jumpTo = nil
                }
            }
            .overlay(alignment: .trailing) { edgeBadge(hiddenIndices, leading: false) }
            .overlay(alignment: .leading) { edgeBadge(passedIndices, leading: true) }
            .onAppear { stripFrame = geo.frame(in: .global) }
            .onChange(of: geo.frame(in: .global)) { stripFrame = $0 }
        }
        .onChange(of: journey.rewardOptions) { _ in cardFrames = [:] }
    }

    /// "+N장 →" on the right (or "← N장" on the left) with a fade, counting cards that are even partly out of view.
    @ViewBuilder private func edgeBadge(_ hidden: [Int], leading: Bool) -> some View {
        if !hidden.isEmpty {
            let unit = allRelics ? "개" : "장"
            ZStack(alignment: leading ? .leading : .trailing) {
                LinearGradient(colors: [Color.black.opacity(0.75), .clear], startPoint: leading ? .leading : .trailing, endPoint: leading ? .trailing : .leading)
                    .frame(width: 70)
                    .allowsHitTesting(false)
                Button {
                    let ids = journey.rewardOptions
                    if let target = leading ? hidden.last : hidden.first, ids.indices.contains(target) { jumpTo = ids[target] }
                } label: {
                    Text(leading ? "← \(hidden.count)\(unit)" : "+\(hidden.count)\(unit) →").font(InnFont.ui(14, bold: true)).padding(.horizontal, 12).frame(minHeight: 44)
                }
                .buttonStyle(SkinButtonStyle())
                .padding(.horizontal, 6)
                .accessibilityLabel(leading ? "지나간 후보 \(hidden.count)개 보기" : "가려진 후보 \(hidden.count)개 보기")
            }
            .frame(maxHeight: .infinity)
        }
    }

    // MARK: header / footer

    private var header: some View {
        HStack(alignment: .center, spacing: 10) {
            VStack(alignment: .leading, spacing: 2) {
                HStack(alignment: .firstTextBaseline, spacing: 8) {
                Text((allRelics ? "소품 선택" : "카드 선택") + (journey.picks > 1 ? " \(min(journey.picks, journey.picksDone + 1))/\(journey.picks)" : "")).font(InnFont.ui(20, bold: true))
                Text("\(journey.night)번째 밤 · " + (journey.door?.kind == .rest ? "보온병 한 잔" : "전투 보상")).font(InnFont.ui(12)).opacity(0.8)
                }.lineLimit(1).fixedSize()
                ForEach(journey.newHopes, id: \.self) { id in
                    Text("✓ \(BattleScene.specs[id]?.name ?? id)의 작은 소원이 이루어졌다 · 스킬 +30%")
                        .font(InnFont.ui(12, bold: true)).foregroundColor(paper).lineLimit(1).minimumScaleFactor(0.8)
                }
                ForEach(journey.newWishes, id: \.self) { id in
                    Text("✓ \(BattleScene.specs[id]?.name ?? id)의 소원이 이루어졌다 · 인연 \(SkillBook.bonds[id]?.name ?? "")")
                        .font(InnFont.ui(12, bold: true)).foregroundColor(gold).lineLimit(1).minimumScaleFactor(0.8)
                }
            }
            .layoutPriority(1)
            TalkLine(size: 12) { journey.nightTalk() }.frame(maxWidth: .infinity)
            if journey.rewardOptions.count > 3 {
                Text("후보 \(journey.rewardOptions.count)\(allRelics ? "개" : "장")").font(InnFont.ui(13, bold: true)).foregroundColor(Color(hex: 0xFFE4AC))
            }
            InnBadge(text: "보유 \(journey.gold)G").tutorialTarget(.settlement)      // the window talks about the gold up here
        }
        .padding(.horizontal, 24).padding(.vertical, journey.newHopes.isEmpty && journey.newWishes.isEmpty ? 4 : 10).frame(minHeight: 48)
        .background { SkinBar() }
    }

    private var footer: some View {
        HStack(spacing: 8) {
            InnButton(title: "넘기기 +\(journey.skipGold)G") { picked = nil; journey.skipReward() }.tutorialTarget(.pickCard)
            InnButton(title: "다시 뽑기 · \(journey.rerollCost == 0 ? "무료" : "\(journey.rerollCost)G")", enabled: journey.canReroll) { picked = nil; journey.rerollReward() }
            InnButton(title: "가진 것 \(journey.ruleCards.count + journey.statCards.count + journey.relics.count)") { showOwned = true }
            if journey.canUseKeys { InnButton(title: "열쇠로 +1장") { journey.useKeys() } }
            Spacer(minLength: 4)
            Text(previewText).font(InnFont.ui(13)).foregroundColor(paper).lineLimit(2).minimumScaleFactor(0.8).multilineTextAlignment(.center)
            Spacer(minLength: 4)
            InnButton(title: picked.map { "\(JourneyState.rewardInfo($0).name) 선택" } ?? "선택 확정", kind: .primary, enabled: picked != nil, sound: nil) {
                if let id = picked { picked = nil; InnSound.play("choice", volume: 0.7); journey.pickReward(id) }
            }
            .tutorialTarget(.pickCard)
        }
        .padding(.horizontal, 18).frame(height: 52)
        .background { SkinBar() }
    }

    private var previewText: String {
        guard let id = picked else { return "\(journey.rewardOptions.count)\(allRelics ? "개" : "장") 중 하나를 골라 주세요." }
        let info = JourneyState.rewardInfo(id)
        let first = info.text.components(separatedBy: "\n").first ?? ""
        if let g = ShopData.card(id)?.needsGuest { return "\(info.name) · \(BattleScene.specs[g]?.name ?? g) · \(first)" }
        return "\(info.name) · \(first)"
    }

}

/// Name plate, its colour and the rim of a card or relic. Shape signs keep the kinds apart without colour.
enum OfferLook {
    static func of(_ id: String) -> (label: String, ink: Color, skin: String) {
        if let c = ShopData.card(id) {
            if c.cursed { return ("☠ 저주 카드", Color(hex: 0xF098AC), "curse") }
            if let g = c.needsGuest { return ("♥ 희귀 · \(BattleScene.specs[g]?.name ?? "손님") 전용", GuestTone.ink(g), "pink@" + g) }
            if let p = c.pair { return ("♥♥ 희귀 · 짝 시너지", GuestTone.ink(p[0]), "pink@" + p[0]) }
            if c.needsSynergy != nil { return ("◆ 희귀 · 시너지", Color(hex: 0xC4AEFA), "violet") }
            switch c.grade {
            case .common: return ("일반 카드", Color(hex: 0xEBC6A2), "wood")
            case .uncommon: return ("고급 카드", Color(hex: 0x9CDC9C), "green")
            case .rare: return ("★ 희귀 카드", Color(hex: 0x9CC4F4), "blue")
            case .epic: return ("✦ 에픽 카드", Color(hex: 0xFFA060), "epic")
            }
        }
        if let relic = ShopData.relic(id) { return (["", "◇ ", "★ ", "✦ "][relic.grade.rawValue] + relic.grade.name + " 소품", Color(hex: [0xBAD0AC, 0x9CDC9C, 0x9CC4F4, 0xFFA060][relic.grade.rawValue]), "relic") }
        return ("보상", Color(hex: 0xEBC6A2), "wood")
    }
    static func skin(_ id: String) -> String { of(id).skin }
}

/// One card or relic to choose from: kind, picture, name, effect, price, and a separate `상세` row. Night rewards and the first relic share it.
struct OfferCard: View {
    let id: String
    let height: CGFloat
    let selected: Bool
    let dimmed: Bool
    let onTap: () -> Void
    let onDetail: () -> Void

    var body: some View {
        let info = JourneyState.rewardInfo(id)
        let lines = info.text.components(separatedBy: "\n")
        let look = OfferLook.of(id)
        VStack(spacing: 0) {
            Button(action: onTap) {
                VStack(spacing: 4) {
                    Text((selected ? "✓ " : "") + look.label).font(InnFont.ui(12, bold: true))
                        .foregroundColor(selected ? Color(hex: 0xFFDDA0) : look.ink).lineLimit(1).minimumScaleFactor(0.8)
                    Spacer(minLength: 0)
                    art
                    Text(info.name).font(InnFont.ui(16, bold: true)).lineLimit(1).minimumScaleFactor(0.7)
                    if let quote = ShopData.card(id)?.quote, height > 215 {
                        Text("“" + quote + "”").font(InnFont.ui(12)).foregroundColor(look.ink).lineLimit(1).minimumScaleFactor(0.8)
                    }
                    ForEach(Array(lines.enumerated()), id: \.offset) { i, line in
                        Text(glued(line)).font(InnFont.ui(i > 0 ? 13 : 14, bold: i == 0))
                            .foregroundColor(Color(hex: i > 0 ? 0xFFC4A8 : 0xFFF0D9))
                            .lineLimit(3).minimumScaleFactor(0.75).multilineTextAlignment(.center)
                    }
                    if let guest, height > 215 {
                        Text("“" + GuestTone.line(guest) + "”").font(InnFont.ui(12)).foregroundColor(look.ink).lineLimit(1).minimumScaleFactor(0.8)
                    }
                    Spacer(minLength: 0)
                }
                .padding(.horizontal, 15).padding(.top, 9).padding(.bottom, 4)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("\(look.label) \(info.name). \(info.text)" + (selected ? " 선택됨" : ""))
            Rectangle().fill(Color(hex: 0x6B4B44)).frame(height: 1).padding(.horizontal, 12)
            Button(action: onDetail) {
                Text("상세 ↗").font(InnFont.ui(13)).foregroundColor(Color(hex: 0xDEC6AE)).frame(maxWidth: .infinity, minHeight: 40).contentShape(Rectangle())
            }
            .buttonStyle(.plain).accessibilityLabel("\(info.name) 상세 보기")
        }
        .foregroundColor(InnInk.cream)
        .modifier(OfferFrame(selected: selected, skin: look.skin))
        .opacity(dimmed ? 0.8 : 1)
        .animation(.easeOut(duration: 0.12), value: selected)
    }

    /// The picture on its tile; a card made for one guest shows the guest beside it.
    @ViewBuilder private var art: some View {
        if let pair = ShopData.card(id)?.pair { PairPane(pair: pair, tall: height > 215) }
        else if let guest { GuestPane(id: id, guest: guest, tall: height > 215) }
        else { ItemIcon(id: id, size: height > 215 ? 66 : 44).padding(5).background(Skin("ui_tile", inset: 10, mode: .stretch)) }
    }
    private var guest: String? { ShopData.card(id)?.needsGuest }
}

/// Cards are turned over one after the other. 희귀 comes with a blue light, 에픽 with a pillar of gold.
private struct DealtCard: ViewModifier {
    let order: Int
    let grade: CardGrade?
    @AppStorage("inn.reduceMotion") private var reduceMotion = false
    @Environment(\.accessibilityReduceMotion) private var system
    @State private var up = false
    @State private var lit = false
    private var still: Bool { reduceMotion || system }
    private var light: Color? { grade == .epic ? Color(hex: 0xFFC04A) : grade == .rare ? Color(hex: 0x5AA2FF) : nil }

    func body(content: Content) -> some View {
        content
            .overlay {
                if let light, !still {
                    GeometryReader { g in
                        LinearGradient(colors: [light.opacity(0), light.opacity(grade == .epic ? 0.95 : 0.6), light.opacity(0)], startPoint: .leading, endPoint: .trailing)
                            .frame(width: g.size.width * (grade == .epic ? 0.7 : 1)).scaleEffect(x: lit ? 1.3 : 0.15, y: 1)
                            .frame(maxWidth: .infinity).opacity(up && !lit ? 1 : 0)
                    }
                    .allowsHitTesting(false)
                }
            }
            .compositingGroup()
            .shadow(color: (light ?? .clear).opacity(up || still ? 0.8 : 0), radius: grade == .epic ? 8 : 5)
            .rotation3DEffect(.degrees(up || still ? 0 : 88), axis: (x: 0, y: 1, z: 0), perspective: 0.5)
            .opacity(up || still ? 1 : 0)
            .onAppear {
                guard !still, !up else { return }
                let wait = 0.08 + 0.09 * Double(order)
                withAnimation(.easeOut(duration: 0.22).delay(wait)) { up = true }
                withAnimation(.easeOut(duration: grade == .epic ? 0.8 : 0.45).delay(wait + 0.22)) { lit = true }
                if grade == .rare { DispatchQueue.main.asyncAfter(deadline: .now() + wait + 0.15) { InnSound.play("rare", volume: 0.4) } }
            }
    }
}

/// Full text of a card or relic.
struct OfferDetail: View {
    let id: String
    let close: () -> Void
    var body: some View {
        let info = JourneyState.rewardInfo(id)
        InnModal(title: info.name, note: OfferLook.of(id).label, close: close) {
            HStack(alignment: .top, spacing: 14) {
            ItemIcon(id: id).padding(6).background(Skin("ui_tile", inset: 10, mode: .stretch))
            VStack(alignment: .leading, spacing: 8) {
            ForEach(Array(info.text.components(separatedBy: "\n").enumerated()), id: \.offset) { i, line in
                Text(line).font(InnFont.ui(16)).foregroundColor(Color(hex: i > 0 ? 0xFFC4A8 : 0xFFF0D9)).fixedSize(horizontal: false, vertical: true)
            }
            }.frame(maxWidth: .infinity, alignment: .leading)
            }
        }
    }
}

/// Everything the party carries: totals, guests (synergy, skill, wish, bond), rule cards and relics. Opened from the reward, lineup and pause screens.
struct OwnedItemsPanel: View {
    @ObservedObject var journey: JourneyState
    let close: () -> Void
    private let paper = Color(red: 0.96, green: 0.91, blue: 0.84)
    private let gold = Color(red: 0.96, green: 0.81, blue: 0.51)

    var body: some View {
        InnModal(title: "가진 것", note: totals, width: 740, fills: true, close: close) {
            ScrollView {
                VStack(alignment: .leading, spacing: 10) {
                    heading("손님")
                    LazyVGrid(columns: [GridItem(.flexible(), spacing: 8, alignment: .top), GridItem(.flexible(), alignment: .top)], spacing: 8) {
                        ForEach(Array(journey.party.enumerated()), id: \.offset) { i, m in guestCard(m, front: i < 2) }
                    }
                    heading("카드")
                    itemList(journey.ruleCards + journey.statCards)
                    if !journey.gifts.isEmpty { heading("배웅한 손님의 선물"); giftList }
                    heading("소품")
                    itemList(journey.relics)
                }.frame(maxWidth: .infinity, alignment: .leading)
            }
        }
    }

    private var totals: String {
        let b = journey.effectiveBuffs
        let pct = { (v: CGFloat) -> Int in Int((v * 100).rounded()) }
        return "공격 \(pct(b.attack))% · 체력 \(pct(b.hp))% · 공격 간격 \(pct(b.haste))%"
    }

    private func heading(_ t: String) -> some View { Text(t).font(InnFont.ui(13, bold: true)).foregroundColor(gold) }

    private func guestCard(_ m: PartyMember, front: Bool) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 6) {
                GuestIdleSprite(id: m.id, height: 34)
                Text(innDisplayName(m.id)).font(InnFont.ui(14, bold: true)).lineLimit(1).minimumScaleFactor(0.8)
                Spacer(minLength: 2)
                ThemeTags(id: m.id, front: front)
            }
            SkillBox(id: m.id, front: front, member: m)
            WishNext(member: m)
        }
        .padding(13).frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .background(Skin("ui_tile", inset: 10))
    }

    private var giftList: some View {
        ForEach(InnTheme.allCases.filter { journey.giftPower[$0] != nil }, id: \.self) { t in
            HStack(spacing: 8) {
                PixelIcon(name: "synergy_\(t.rawValue)_3", size: 28)
                VStack(alignment: .leading, spacing: 1) {
                    Text(t.giftName).font(InnFont.ui(14, bold: true))
                    numberedText(t.giftText(journey.giftPower[t] ?? 1), size: 13)
                }
            }
        }
    }

    @ViewBuilder private func itemList(_ ids: [String]) -> some View {
        if ids.isEmpty { Text("아직 없습니다.").font(InnFont.ui(13)).opacity(0.6) }
        let once = ids.enumerated().filter { ids.firstIndex(of: $0.element) == $0.offset }.map { $0.element }      // the same card twice = one line with ×2
        ForEach(once, id: \.self) { id in
            let info = JourneyState.rewardInfo(id), n = ids.filter { $0 == id }.count
            HStack(alignment: .top, spacing: 8) {
                ItemIcon(id: id, size: 44)
                VStack(alignment: .leading, spacing: 1) {
                    Text(info.name + (n > 1 ? " ×\(n)" : "")).font(InnFont.ui(14, bold: true))
                    ForEach(Array(info.text.components(separatedBy: "\n").enumerated()), id: \.offset) { i, line in
                        numberedText(line, size: 13, color: i > 0 ? Color(hex: 0xFFC1C6) : paper, number: i > 0 ? Color(hex: 0xFFC1C6) : gold).fixedSize(horizontal: false, vertical: true)
                    }
                }
            }
        }
    }
}

extension Color {
    init(hex: UInt32) {
        self.init(red: Double((hex >> 16) & 0xFF) / 255, green: Double((hex >> 8) & 0xFF) / 255, blue: Double(hex & 0xFF) / 255)
    }
}
