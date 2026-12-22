import SwiftUI
import UIKit

/// 밤 보상창 — docs/selection-preview/rewards.html. 어두운 나무색 카드로 통일하고, 등급과 종류는 테두리와 이름표 색으로 구분한다.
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
        guard journey.rewardOptions.contains(where: { ShopData.card($0)?.grade == .epic }) else { return }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) { InnSound.play("epic", volume: 0.8) }
    }

    var body: some View {
        ZStack {
            InnBackdrop(kind: .counter)
            VStack(spacing: 0) {
                header
                Rectangle().fill(InnInk.line).frame(height: 1).ignoresSafeArea(edges: .horizontal)
                optionStrip.frame(maxHeight: .infinity)
                    .clipShape(RoundedRectangle(cornerRadius: 10))
                    .overlay(RoundedRectangle(cornerRadius: 10).strokeBorder(Color(hex: 0xA87951), lineWidth: 1).allowsHitTesting(false))
                    .padding(.horizontal, 8).padding(.vertical, 4)
                Rectangle().fill(InnInk.line).frame(height: 1).ignoresSafeArea(edges: .horizontal)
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
                                .frame(width: w, height: h).id(id)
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
                    Text(leading ? "← \(hidden.count)\(unit)" : "+\(hidden.count)\(unit) →").font(.system(size: 14, weight: .bold))
                        .padding(.horizontal, 10).frame(minHeight: 44)
                        .background(Capsule().fill(Color(hex: 0x30262A)))
                        .overlay(Capsule().stroke(Color(hex: 0x856D56), lineWidth: 1))
                        .foregroundColor(Color(hex: 0xFFE4AC))
                }
                .buttonStyle(.plain)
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
                Text("\(journey.night)번째 밤 · 전투 보상").font(.system(size: 12)).opacity(0.8)
                Text(allRelics ? "소품 선택" : "카드 선택").font(.system(size: 20, weight: .heavy))
                ForEach(journey.newHopes, id: \.self) { id in
                    Text("✓ \(BattleScene.specs[id]?.name ?? id)의 작은 소망이 이루어졌다 · 스킬 +30%")
                        .font(.system(size: 12, weight: .bold)).foregroundColor(paper).lineLimit(1).minimumScaleFactor(0.8)
                }
                ForEach(journey.newWishes, id: \.self) { id in
                    Text("✓ \(BattleScene.specs[id]?.name ?? id)의 소원이 이루어졌다 · 인연 \(SkillBook.bonds[id]?.name ?? "")")
                        .font(.system(size: 12, weight: .bold)).foregroundColor(gold).lineLimit(1).minimumScaleFactor(0.8)
                }
            }
            .layoutPriority(1)
            TalkLine { journey.nightTalk() }.frame(maxWidth: .infinity)
            if journey.rewardOptions.count > 3 {
                Text("후보 \(journey.rewardOptions.count)\(allRelics ? "개" : "장")").font(.system(size: 13, weight: .bold)).foregroundColor(Color(hex: 0xFFE4AC))
            }
            InnBadge(text: "보유 \(journey.gold)G")
        }
        .padding(.horizontal, 24).padding(.vertical, 4).frame(minHeight: 48)
        .background(InnInk.bar, ignoresSafeAreaEdges: .all)
    }

    private var footer: some View {
        HStack(spacing: 8) {
            InnButton(title: "넘기기 +\(journey.skipGold)G") { picked = nil; journey.skipReward() }
            InnButton(title: "다시 뽑기 · \(journey.rerollCost == 0 ? "무료" : "\(journey.rerollCost)G")", enabled: journey.canReroll) { picked = nil; journey.rerollReward() }
            InnButton(title: "가진 것 \(journey.ruleCards.count + journey.relics.count)") { showOwned = true }
            Spacer(minLength: 4)
            Text(previewText).font(.system(size: 13)).foregroundColor(paper).lineLimit(2).minimumScaleFactor(0.8).multilineTextAlignment(.center)
            Spacer(minLength: 4)
            InnButton(title: picked.map { "\(JourneyState.rewardInfo($0).name) 선택" } ?? "선택 확정", kind: .primary, enabled: picked != nil, sound: nil) {
                if let id = picked { picked = nil; InnSound.play("choice", volume: 0.7); journey.pickReward(id) }
            }
        }
        .padding(.horizontal, 18).frame(height: 52)
        .background(InnInk.bar, ignoresSafeAreaEdges: .all)
    }

    private var previewText: String {
        guard let id = picked else { return "\(journey.rewardOptions.count)\(allRelics ? "개" : "장") 중 하나를 골라 주세요." }
        let info = JourneyState.rewardInfo(id)
        let first = info.text.components(separatedBy: "\n").first ?? ""
        if let g = ShopData.card(id)?.needsGuest { return "\(info.name) · \(BattleScene.specs[g]?.name ?? g) · \(first)" }
        return "\(info.name) · \(first)"
    }

}

/// One card or relic to choose from: kind, picture, name, effect, price, and a separate `상세` row. Night rewards and the first relic share it.
struct OfferCard: View {
    let id: String
    let height: CGFloat
    let selected: Bool
    let dimmed: Bool
    let onTap: () -> Void
    let onDetail: () -> Void

    /// Label, colour of the rim and the label, card colour. Shape signs keep the kinds apart without colour.
    private var look: (label: String, rim: Color, fill: [Color]) {
        if let c = ShopData.card(id) {
            if c.cursed { return ("☠ 저주 카드", Color(hex: 0xCE899C), [Color(hex: 0x462D40), Color(hex: 0x251B2A)]) }
            if c.needsGuest != nil { return ("♥ 희귀 · 손님 전용", Color(hex: 0xE0A3BB), InnInk.wood) }
            if c.needsSynergy != nil { return ("◆ 희귀 · 시너지", Color(hex: 0xBBA6F2), InnInk.wood) }
            switch c.grade {
            case .common: return ("일반 카드", InnInk.rim, InnInk.wood)
            case .uncommon: return ("고급 카드", Color(hex: 0x8CC58E), InnInk.wood)
            case .rare: return ("★ 희귀 카드", Color(hex: 0x8DB4E2), InnInk.wood)
            case .epic: return ("✦ 에픽 카드", Color(hex: 0xF08A4B), InnInk.wood)
            }
        }
        if let relic = ShopData.relic(id) { return ("소품 · " + relic.kind, Color(hex: 0xA3B59A), [Color(hex: 0x313C34), Color(hex: 0x211D26)]) }
        return ("보상", InnInk.rim, InnInk.wood)
    }

    var body: some View {
        let info = JourneyState.rewardInfo(id)
        let lines = info.text.components(separatedBy: "\n")
        let look = self.look
        let plain = look.rim == InnInk.rim
        VStack(spacing: 0) {
            Button(action: onTap) {
                VStack(spacing: 4) {
                    Text((selected ? "✓ " : "") + look.label).font(.system(size: 12, weight: plain ? .regular : .bold))
                        .foregroundColor(selected ? Color(hex: 0xFFDDA0) : (plain ? Color(hex: 0xEBC6A2) : look.rim)).lineLimit(1).minimumScaleFactor(0.8)
                    art
                    Text(info.name).font(.system(size: 16, weight: .bold)).lineLimit(1).minimumScaleFactor(0.7)
                    ForEach(Array(lines.enumerated()), id: \.offset) { i, line in
                        Text(line).font(.system(size: i > 0 ? 13 : 14, weight: i > 0 ? .regular : .bold))
                            .foregroundColor(Color(hex: i > 0 ? 0xFFC4A8 : 0xFFF0D9))
                            .lineLimit(3).minimumScaleFactor(0.75).multilineTextAlignment(.center)
                    }
                    Spacer(minLength: 0)
                }
                .padding(.horizontal, 9).padding(.top, 8).padding(.bottom, 4)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("\(look.label) \(info.name). \(info.text)" + (selected ? " 선택됨" : ""))
            Rectangle().fill(Color(hex: 0x6B4B44)).frame(height: 1).padding(.horizontal, 7)
            Button(action: onDetail) {
                Text("상세 ↗").font(.system(size: 13)).foregroundColor(Color(hex: 0xDEC6AE)).frame(maxWidth: .infinity, minHeight: 40).contentShape(Rectangle())
            }
            .buttonStyle(.plain).accessibilityLabel("\(info.name) 상세 보기")
        }
        .foregroundColor(InnInk.cream)
        .modifier(OfferFrame(selected: selected, fill: look.fill, rim: look.rim))
        .opacity(dimmed ? 0.8 : 1)
        .animation(.easeOut(duration: 0.12), value: selected)
    }

    /// The picture on its lit tile; a card made for one guest shows that guest beside it.
    private var art: some View {
        let size = max(40, min(66, height * 0.27))
        return HStack(spacing: 6) {
            ZStack {
                if let img = PixelArt.cgImage("card_" + id) ?? PixelArt.cgImage("relic_" + id) {
                    Image(decorative: img, scale: 1).interpolation(.high).resizable().scaledToFit().padding(4)
                } else { ItemGlyph(id: id, size: size * 0.8, tile: false) }
            }
            .frame(width: size, height: size)
            .background(RoundedRectangle(cornerRadius: 9).fill(RadialGradient(colors: [Color(hex: 0x594033), Color(hex: 0x221920)], center: UnitPoint(x: 0.5, y: 0.65), startRadius: 0, endRadius: size * 0.7)))
            .overlay(RoundedRectangle(cornerRadius: 9).strokeBorder(Color(hex: 0x84604B), lineWidth: 1))
            if let guest = ShopData.card(id)?.needsGuest, let pic = InnArt.portrait(guest) {
                Image(uiImage: pic).resizable().scaledToFill().frame(width: size * 0.69, height: size)
                    .clipShape(RoundedRectangle(cornerRadius: 6))
                    .overlay(RoundedRectangle(cornerRadius: 6).strokeBorder(Color(hex: 0xE0A3BB), lineWidth: 1))
            }
        }
    }
}

/// Full text of a card or relic.
struct OfferDetail: View {
    let id: String
    let close: () -> Void
    var body: some View {
        let info = JourneyState.rewardInfo(id)
        InnNote(title: info.name, close: close) {
            ForEach(Array(info.text.components(separatedBy: "\n").enumerated()), id: \.offset) { i, line in
                Text(line).font(.system(size: 16)).foregroundColor(Color(hex: i > 0 ? 0xFFC4A8 : 0xFFF0D9)).fixedSize(horizontal: false, vertical: true)
            }
        }
    }
}

/// Stand-in for choices without art (회복, new cards of docs/39) until GPT delivers the icons.
struct ItemGlyph: View {
    let id: String
    let size: CGFloat
    var tile = true          // false where the caller already draws the tile
    private var symbol: String {
        switch id {
        case "s_attack": return "flame.fill"
        case "s_hp": return "heart.fill"
        case "s_haste": return "hare.fill"
        case "cu_tip": return "dollarsign.circle.fill"
        case "cu_lastcall": return "bell.fill"
        case "cr_coin": return "circle.circle.fill"
        case "sc_steam": return "cup.and.saucer.fill"
        case "e_ember": return "flame.circle.fill"
        case "e_wall": return "shield.fill"
        case "e_step": return "figure.walk"
        case "e_warm": return "sun.max.fill"
        case "e_keys": return "key.fill"
        case "e_table": return "fork.knife"
        case "e_bell": return "bell.badge.fill"
        case "e_promise": return "star.fill"
        default: return "cross.fill"
        }
    }
    var body: some View {
        Image(systemName: symbol).resizable().scaledToFit().padding(size * 0.2)
            .foregroundColor(Color(hex: symbol == "cross.fill" ? 0xA6C69A : 0xE6BD78)).frame(width: size, height: size)
            .background(RoundedRectangle(cornerRadius: 9).fill(Color(hex: 0x201720)).opacity(tile ? 1 : 0))
    }
}

/// Everything the party carries: totals, guests (synergy, skill, wish, bond), rule cards and relics. Opened from the reward, lineup and pause screens.
struct OwnedItemsPanel: View {
    @ObservedObject var journey: JourneyState
    let close: () -> Void
    private let paper = Color(red: 0.96, green: 0.91, blue: 0.84)
    private let gold = Color(red: 0.96, green: 0.81, blue: 0.51)

    var body: some View {
        ZStack {
            Color.black.opacity(0.7).ignoresSafeArea().onTapGesture(perform: close)
            VStack(spacing: 8) {
                HStack {
                    Text("가진 것").font(.system(size: 18, weight: .heavy))
                    Text(totals).font(.system(size: 13)).foregroundColor(gold)
                    Spacer()
                    Button(action: close) {
                        Text("닫기").font(.system(size: 14, weight: .bold)).padding(.horizontal, 14).frame(minHeight: 44)
                            .background(RoundedRectangle(cornerRadius: 8).fill(Color(hex: 0x30262A)))
                    }.buttonStyle(.plain)
                }
                ScrollView {
                    VStack(alignment: .leading, spacing: 10) {
                        heading("손님")
                        ForEach(Array(journey.party.enumerated()), id: \.offset) { i, m in guestRow(m, front: i < 2) }
                        heading("카드")
                        itemList(journey.ruleCards)
                        if !journey.gifts.isEmpty { heading("배웅한 손님의 선물"); giftList }
                        heading("소품")
                        itemList(journey.relics)
                    }.frame(maxWidth: .infinity, alignment: .leading)
                }
            }
            .padding(14).frame(maxWidth: 620).foregroundColor(paper)
            .background(RoundedRectangle(cornerRadius: 10).fill(Color(hex: 0x231922)))
            .overlay(RoundedRectangle(cornerRadius: 10).stroke(gold.opacity(0.7), lineWidth: 1))
            .padding(.vertical, 12).padding(.horizontal, 20)
        }
    }

    private var totals: String {
        let b = journey.effectiveBuffs
        let pct = { (v: CGFloat) -> Int in Int((v * 100).rounded()) }
        return "공격 \(pct(b.attack))% · 체력 \(pct(b.hp))% · 공격 간격 \(pct(b.haste))%"
    }

    private func heading(_ t: String) -> some View { Text(t).font(.system(size: 13, weight: .bold)).foregroundColor(gold) }

    private func guestRow(_ m: PartyMember, front: Bool) -> some View {
        let skill = SkillBook.skill(m.id, front: front)
        let theme = SkillBook.themeNames(m.id, front: front)
        let title: String = [innDisplayName(m.id), theme, skill?.name ?? ""].joined(separator: " · ")
        return VStack(alignment: .leading, spacing: 2) {
            Text(title).font(.system(size: 14, weight: .bold))
            Text(skill?.text ?? "").font(.system(size: 13)).fixedSize(horizontal: false, vertical: true)
            BondLine(member: m)
        }
    }

    private var giftList: some View {
        ForEach(InnTheme.allCases.filter { journey.giftPower[$0] != nil }, id: \.self) { t in
            Text("\(t.giftName) · \(t.giftText(journey.giftPower[t] ?? 1))").font(.system(size: 13)).fixedSize(horizontal: false, vertical: true)
        }
    }

    @ViewBuilder private func itemList(_ ids: [String]) -> some View {
        if ids.isEmpty { Text("아직 없습니다.").font(.system(size: 13)).opacity(0.6) }
        ForEach(ids, id: \.self) { id in
            let info = JourneyState.rewardInfo(id)
            HStack(alignment: .top, spacing: 8) {
                if let img = PixelArt.cgImage("card_" + id) ?? PixelArt.cgImage("relic_" + id) {
                    Image(decorative: img, scale: 1).interpolation(.high).resizable().scaledToFit().frame(width: 36, height: 36)
                } else { ItemGlyph(id: id, size: 36) }
                VStack(alignment: .leading, spacing: 1) {
                    Text(info.name).font(.system(size: 14, weight: .bold))
                    ForEach(Array(info.text.components(separatedBy: "\n").enumerated()), id: \.offset) { i, line in
                        Text(line).font(.system(size: 13)).foregroundColor(i > 0 ? Color(hex: 0xFFC1C6) : paper).fixedSize(horizontal: false, vertical: true)
                    }
                }
            }
        }
    }
}

/// 소망, 소원 and bond of one guest. The step in progress is bright, what comes later is dim, an open bond is gold.
struct BondLine: View {
    let member: PartyMember
    var showProgress = true
    private var dim: Color { Color(white: 0.72) }
    private var hopeLine: String {
        let goal = Int(member.hopeGoal), now = Int(min(member.hopeGoal, member.wish ?? 0))
        return "작은 소망 · " + SkillBook.hopeText(member.id, since: member.since ?? 1) + (showProgress ? " (\(now)/\(goal))" : "") + " → 스킬 +30%"
    }
    var body: some View {
        if let bond = SkillBook.bonds[member.id], let wish = SkillBook.wishes[member.id] {
            VStack(alignment: .leading, spacing: 1) {
                if !member.hoped { line(hopeLine, nil) }
                else if !member.grown { line("✓ 작은 소망 · 스킬 +30%", dim) }
                if !member.grown { line("소원 · " + wish.scene + " → 스킬 +60%, 인연", member.hoped ? nil : dim) }
                Text((member.grown ? "인연 · " : "잠긴 인연 · ") + bond.name + ": " + bond.text).font(.system(size: 12, weight: member.grown ? .bold : .regular))
                    .foregroundColor(member.grown ? Color(red: 0.96, green: 0.81, blue: 0.51) : dim)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }
    private func line(_ text: String, _ color: Color?) -> some View {
        Text(text).font(.system(size: 12)).foregroundColor(color).fixedSize(horizontal: false, vertical: true)
    }
}

extension Color {
    init(hex: UInt32) {
        self.init(red: Double((hex >> 16) & 0xFF) / 255, green: Double((hex >> 8) & 0xFF) / 255, blue: Double(hex & 0xFF) / 255)
    }
}
