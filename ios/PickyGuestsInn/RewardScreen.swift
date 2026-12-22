import SwiftUI
import UIKit

/// 밤 보상창 — GPT 시안(reward-design-preview/index.html, README)을 그대로 옮긴 전체 화면.
/// 구성: 상단(제목·소원·골드) / 카드 3열(틀 9분할·아이콘 64·초상 44×64) / 파티 4칸 / 선택 효과 / 하단 바(넘기기·다시 뽑기·받기).
/// 글씨: 효과 16, 적용 범위 15, 저주 대가 14, 버튼 높이 44 이상. 틀은 90px 원본을 3배 스케일로 보고 네 변 10pt 고정.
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


    private enum Kind { case common, uncommon, rare, epic, guest, curse, synergy, relic }

    private func kind(_ id: String) -> Kind {
        if let c = ShopData.card(id) {
            if c.cursed { return .curse }
            if c.needsGuest != nil { return .guest }
            if c.needsSynergy != nil { return .synergy }
            return [.common, .uncommon, .rare, .epic][c.grade.rawValue]
        }
        if ShopData.relic(id) != nil { return .relic }
        return .common
    }

    private func palette(_ k: Kind) -> (rim: Color, base: Color, glow: Color, label: String) {
        switch k {
        case .common: return (Color(hex: 0x8597AF), Color(hex: 0x1A2433), Color(hex: 0x2C425F), "일반")
        case .uncommon: return (Color(hex: 0x8CC58E), Color(hex: 0x17291F), Color(hex: 0x2C5138), "고급")
        case .epic: return (Color(hex: 0xF08A4B), Color(hex: 0x33170F), Color(hex: 0x7A3420), "에픽")
        case .relic: return (Color(hex: 0xC8A269), Color(hex: 0x152A2B), Color(hex: 0x35524A), "소품")
        case .rare: return (Color(hex: 0xC8A269), Color(hex: 0x152A2B), Color(hex: 0x35524A), "희귀")
        case .guest: return (Color(hex: 0xCA8FA7), Color(hex: 0x2A1E35), Color(hex: 0x55324B), "희귀 · 손님 전용")
        case .curse: return (Color(hex: 0xCE899C), Color(hex: 0x291C34), Color(hex: 0x523554), "저주")
        case .synergy: return (Color(hex: 0xB39AF2), Color(hex: 0x1D1A38), Color(hex: 0x3A3170), "희귀 · 시너지")
        }
    }

    private func frameName(_ k: Kind) -> String {
        switch k {
        case .common, .uncommon, .synergy: return "frame_common"
        case .rare, .epic, .relic: return "frame_rare"
        case .guest: return "frame_guest"
        case .curse: return "frame_curse"
        }
    }

    /// 9분할 틀: 원본 90px, 3x 스케일 → 네 변 10pt 고정.
    private func frameImage(_ name: String) -> Image? {
        guard let cg = PixelArt.cgImage(name) else { return nil }
        let ui = UIImage(cgImage: cg, scale: 3, orientation: .up)
            .resizableImage(withCapInsets: UIEdgeInsets(top: 10, left: 10, bottom: 10, right: 10), resizingMode: .stretch)
        return Image(uiImage: ui)
    }

    private let stripGap: CGFloat = 8

    /// Inner padding of the strip: cards never touch or cross the box line.
    private let stripInset: CGFloat = 10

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

    var body: some View {
        ZStack {
            Color(hex: 0x120F14).ignoresSafeArea()
            Color.clear.overlay { Image("lobel_shop_counter").resizable().scaledToFill() }.clipped().ignoresSafeArea()      // must not widen the content under the camera
            LinearGradient(stops: [.init(color: Color(hex: 0x241620).opacity(0.26), location: 0), .init(color: Color(hex: 0x191618).opacity(0.68), location: 1)], startPoint: .top, endPoint: .bottom)
                .ignoresSafeArea()
            VStack(spacing: 0) {
                header
                Rectangle().fill(gold.opacity(0.35)).frame(height: 1)
                optionStrip.frame(maxHeight: .infinity)
                    .clipShape(RoundedRectangle(cornerRadius: 10))
                    .background(RoundedRectangle(cornerRadius: 10).fill(Color.black.opacity(0.3)))
                    .overlay(RoundedRectangle(cornerRadius: 10).stroke(gold.opacity(0.6), lineWidth: 1.5).allowsHitTesting(false))
                    .padding(.horizontal, 8).padding(.vertical, 6)
                Rectangle().fill(gold.opacity(0.35)).frame(height: 1)
                footer
            }
            if let id = detailId { detailOverlay(id) }
            if showOwned { OwnedItemsPanel(journey: journey) { showOwned = false } }
        }
        .foregroundColor(paper)
        .onAppear {
            switch TestMode.shotPanel {      // screen captures only
            case "picked": picked = journey.rewardOptions.first
            case "detail": detailId = journey.rewardOptions.first
            case "owned": journey.relics = ["k_key", "k_bell", "k_dice"]; journey.ruleCards = ["cc_opener", "gc_hunter", "sc_fire"]; showOwned = true
            default: break
            }
        }
    }

    /// Lines after the first one are the price of a card or relic.
    static func isCost(_ line: String, of text: String) -> Bool { line != text.components(separatedBy: "\n").first }

    private func detailOverlay(_ id: String) -> some View {
        let info = JourneyState.rewardInfo(id)
        return ZStack {
            Color.black.opacity(0.55).ignoresSafeArea().onTapGesture { detailId = nil }
            VStack(alignment: .leading, spacing: 8) {
                Text(info.name).font(.system(size: 19, weight: .heavy))
                ForEach(Array(info.text.components(separatedBy: "\n").enumerated()), id: \.offset) { _, line in
                    Text(line).font(.system(size: 16)).foregroundColor(Self.isCost(line, of: info.text) ? Color(hex: 0xFFC1C6) : paper).fixedSize(horizontal: false, vertical: true)
                }
                Button { detailId = nil } label: {
                    Text("닫기").font(.system(size: 15, weight: .bold)).frame(maxWidth: .infinity, minHeight: 44)
                        .background(RoundedRectangle(cornerRadius: 8).fill(Color(hex: 0x30262A)))
                        .overlay(RoundedRectangle(cornerRadius: 8).stroke(Color(hex: 0x856D56), lineWidth: 1))
                }.buttonStyle(.plain)
            }
            .padding(18).frame(maxWidth: 360)
            .background(RoundedRectangle(cornerRadius: 10).fill(Color(hex: 0x231922)))
            .overlay(RoundedRectangle(cornerRadius: 10).stroke(gold, lineWidth: 1))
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
            let w = ids.count > 3 ? inner * 0.31 : max(0, (inner - stripGap * 2) / 3)
            let h = max(0, geo.size.height - stripInset * 2)
            ScrollViewReader { proxy in
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: stripGap) {
                        ForEach(Array(ids.enumerated()), id: \.element) { i, id in
                            cardView(id, height: h).frame(width: w, height: h).id(id)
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
            Spacer()
            if journey.rewardOptions.count > 3 {
                Text("후보 \(journey.rewardOptions.count)\(allRelics ? "개" : "장")").font(.system(size: 13, weight: .bold)).foregroundColor(Color(hex: 0xFFE4AC))
            }
            Text("보유 \(journey.gold)G").font(.system(size: 15, weight: .bold)).foregroundColor(gold)
                .padding(.horizontal, 12).frame(minHeight: 44)
                .background(RoundedRectangle(cornerRadius: 8).fill(Color.black.opacity(0.25)))
                .overlay(RoundedRectangle(cornerRadius: 8).stroke(Color(hex: 0x856D56), lineWidth: 1))
        }
        .padding(.horizontal, 16).padding(.vertical, 6).frame(minHeight: 49)
        .background(Color(hex: 0x231922).opacity(0.96))
    }

    private var footer: some View {
        HStack(spacing: 8) {
            action("넘기기 (+\(journey.skipGold)G)", enabled: true) { picked = nil; journey.skipReward() }
            action("다시 뽑기 (\(journey.rerollCost == 0 ? "무료" : "\(journey.rerollCost)G"))", enabled: journey.canReroll) { picked = nil; journey.rerollReward() }
            action("가진 것 \(journey.ruleCards.count + journey.relics.count)", enabled: true) { showOwned = true }
            Spacer(minLength: 4)
            Text(previewText).font(.system(size: 13)).foregroundColor(paper).lineLimit(2).minimumScaleFactor(0.8).multilineTextAlignment(.center)
            Spacer(minLength: 4)
            Button {
                if let id = picked { picked = nil; journey.pickReward(id) }
            } label: {
                Text(picked == nil ? (allRelics ? "소품을 먼저 고르세요" : "카드를 먼저 고르세요") : "\(JourneyState.rewardInfo(picked!).name) 선택").font(.system(size: 16, weight: .bold))
                    .padding(.horizontal, 18).frame(minHeight: 44)
                    .background(RoundedRectangle(cornerRadius: 8).fill(Color(hex: 0xE6BD78)))
                    .foregroundColor(Color(hex: 0x292019))
            }
            .disabled(picked == nil).opacity(picked == nil ? 0.55 : 1)
        }
        .padding(.horizontal, 10).padding(.vertical, 6).frame(minHeight: 54)
        .background(Color(hex: 0x231922).opacity(0.96))
    }

    private func action(_ title: String, enabled: Bool, _ run: @escaping () -> Void) -> some View {
        Button(action: run) {
            Text(title).font(.system(size: 14)).padding(.horizontal, 12).frame(minHeight: 44)
                .background(RoundedRectangle(cornerRadius: 8).fill(Color(hex: 0x30262A)))
                .overlay(RoundedRectangle(cornerRadius: 8).stroke(Color(hex: 0x856D56), lineWidth: 1))
        }
        .disabled(!enabled).opacity(enabled ? 1 : 0.55)
    }

    // MARK: party

    private var targetGuest: String? { picked.flatMap { ShopData.card($0)?.needsGuest } }

    private var partyRow: some View {
        HStack(spacing: 6) {
            ForEach(journey.party, id: \.id) { m in
                let hit = m.id == targetGuest
                HStack(spacing: 4) {
                    if let p = InnArt.portrait(m.id) {
                        Image(uiImage: p).resizable().scaledToFit().frame(width: 22, height: 32)
                    }
                    VStack(alignment: .leading, spacing: 0) {
                        Text(BattleScene.specs[m.id]?.name ?? m.id).font(.system(size: 13, weight: hit ? .heavy : .regular)).lineLimit(1).minimumScaleFactor(0.8)
                        if let wish = JourneyState.wishNote(m) { Text(wish).font(.system(size: 10)).opacity(0.8).lineLimit(1).minimumScaleFactor(0.7) }
                    }
                }
                .frame(maxWidth: .infinity, minHeight: 44)
                .background(RoundedRectangle(cornerRadius: 8).fill(hit ? Color(hex: 0x383044) : Color(hex: 0x222434)))
                .overlay(RoundedRectangle(cornerRadius: 8).stroke(hit ? gold : Color(hex: 0x695B65), lineWidth: hit ? 2 : 1))
                .foregroundColor(hit ? Color(hex: 0xFFE4AC) : paper)
                .opacity(targetGuest == nil || hit ? 1 : 0.6)
            }
        }
        .accessibilityElement(children: .contain)
    }

    private var previewText: String {
        guard let id = picked else { return allRelics ? "소품을 눌러 효과를 확인하세요." : "카드를 눌러 효과를 확인하세요." }
        let info = JourneyState.rewardInfo(id)
        let first = info.text.components(separatedBy: "\n").first ?? ""
        if let g = ShopData.card(id)?.needsGuest { return "\(info.name) · \(BattleScene.specs[g]?.name ?? g) · \(first)" }
        return "\(info.name) · \(first)"
    }

    // MARK: card

    private func cardView(_ id: String, height: CGFloat) -> some View {
        let iconSize = max(34, min(64, height * 0.24))
        let roomy = height > 250
        let info = JourneyState.rewardInfo(id)
        let k = kind(id)
        let p = palette(k)
        let isPicked = picked == id
        let icon = PixelArt.cgImage("card_" + id) ?? PixelArt.cgImage("relic_" + id)
        let guest = ShopData.card(id)?.needsGuest
        let label = p.label + (ShopData.relic(id).map { " · " + $0.kind } ?? "")
        let symbol: String = { switch k { case .curse: return "☠ "; case .rare: return "★ "; case .epic: return "✦ "; case .guest: return "♥ "; case .synergy: return "◆ "; default: return "" } }()
        // 효과 본문에서 대가(저주) 줄을 14pt로 따로 보여 준다.
        let lines = info.text.components(separatedBy: "\n")
        return Button { picked = id } label: {
            VStack(spacing: 4) {
                HStack {
                    Text(symbol + label).font(.system(size: 12, weight: .heavy)).foregroundColor(p.rim)
                    Spacer()
                    if isPicked { Text("✓").font(.system(size: 14, weight: .heavy)).foregroundColor(gold) }
                }
                HStack(alignment: .top) {
                    Spacer(minLength: 0).frame(maxWidth: .infinity)
                    if let icon { Image(decorative: icon, scale: 1).interpolation(.high).resizable().scaledToFit().frame(width: iconSize, height: iconSize) }
                    else { ItemGlyph(id: id, size: iconSize) }
                    ZStack(alignment: .topTrailing) {
                        Color.clear.frame(maxWidth: .infinity)
                        if let guest, let pic = InnArt.portrait(guest) {
                            Image(uiImage: pic).resizable().scaledToFit().frame(width: iconSize * 0.69, height: iconSize)
                                .padding(2).background(RoundedRectangle(cornerRadius: 6).fill(p.base))
                                .overlay(RoundedRectangle(cornerRadius: 6).stroke(p.rim, lineWidth: 1))
                        }
                    }
                }
                Text(info.name).font(.system(size: roomy ? 17 : 15, weight: .bold)).lineLimit(roomy ? 2 : 1).minimumScaleFactor(0.7)
                VStack(spacing: 2) {
                    ForEach(Array(lines.enumerated()), id: \.offset) { i, line in
                        Text(line).font(.system(size: i > 0 ? 14 : 15, weight: .semibold))
                            .foregroundColor(i > 0 ? Color(hex: 0xFFC1C6) : paper)
                            .lineLimit(roomy ? 3 : 2).minimumScaleFactor(0.6).multilineTextAlignment(.center)
                    }
                }
                .layoutPriority(-1)
                Spacer(minLength: 0)
                Rectangle().fill(p.rim.opacity(0.5)).frame(height: 1)
                Color.clear.frame(height: 36)
            }
            .padding(.horizontal, 12).padding(.vertical, roomy ? 12 : 8)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(RoundedRectangle(cornerRadius: 7).fill(RadialGradient(colors: [p.glow, p.base], center: UnitPoint(x: 0.5, y: 0.35), startRadius: 0, endRadius: 190)))
            .overlay(frameImage(frameName(k)).map { $0.resizable(capInsets: EdgeInsets(top: 10, leading: 10, bottom: 10, trailing: 10), resizingMode: .stretch).allowsHitTesting(false) })
            .overlay(RoundedRectangle(cornerRadius: 7).stroke(isPicked ? gold : p.rim, lineWidth: isPicked ? 3 : (k == .epic || k == .uncommon ? 1.5 : 0)))
            .clipShape(RoundedRectangle(cornerRadius: 7))
            .opacity(picked == nil || isPicked ? 1 : 0.78)
            .animation(.easeOut(duration: 0.12), value: picked)
        }
        .buttonStyle(.plain)
        .overlay(alignment: .bottom) {
            Button { detailId = id } label: {
                Text("상세 ↗").font(.system(size: 14)).frame(maxWidth: .infinity, minHeight: 36)
            }
            .buttonStyle(.plain).padding(.horizontal, 10).padding(.bottom, 4)
            .accessibilityLabel("\(info.name) 상세 보기")
        }
        .accessibilityLabel("\(label) \(info.name). \(info.text)" + (isPicked ? " 선택됨" : ""))
    }
}

/// Stand-in for choices without art (회복, new cards of docs/39) until GPT delivers the icons.
struct ItemGlyph: View {
    let id: String
    let size: CGFloat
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
            .foregroundColor(Color(hex: 0xE6BD78)).frame(width: size, height: size)
            .background(RoundedRectangle(cornerRadius: 9).fill(Color(hex: 0x201720)))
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

/// 첫밤 소품 단계용 카드. docs/selection-preview/rewards.html 의 `.offer` 구조:
/// 선택 영역(종류·아이콘·이름·효과) + 분리된 `상세 ↗` 영역. 폭은 목록 폭에서 받는다.
struct RelicChoiceCard: View {
    let id: String
    let width: CGFloat
    let selected: Bool
    let anySelected: Bool
    let onTap: () -> Void
    @State private var showDetail = false

    private let paper = Color(red: 0.96, green: 0.91, blue: 0.84)
    private let gold = Color(red: 0.96, green: 0.81, blue: 0.51)

    private var frame: Image? {
        guard let cg = PixelArt.cgImage("frame_rare") else { return nil }
        let ui = UIImage(cgImage: cg, scale: 3, orientation: .up)
            .resizableImage(withCapInsets: UIEdgeInsets(top: 10, left: 10, bottom: 10, right: 10), resizingMode: .stretch)
        return Image(uiImage: ui)
    }

    var body: some View {
        let r = ShopData.relic(id)
        let tint: [Color] = selected ? [Color(hex: 0x50362E), Color(hex: 0x2B2029)] : [Color(hex: 0x313C34), Color(hex: 0x211D26)]
        VStack(spacing: 0) {
            Button(action: onTap) {
                VStack(spacing: 4) {
                    Text((selected ? "✓ " : "") + "소품").font(.system(size: 13, weight: .semibold))
                        .foregroundColor(selected ? Color(hex: 0xFFDDA0) : Color(hex: 0xEBC6A2))
                    ZStack {
                        if let img = PixelArt.cgImage("relic_" + id) {
                            Image(decorative: img, scale: 1).interpolation(.high).resizable().scaledToFit().padding(4)
                        }
                    }
                    .frame(minWidth: 36, maxWidth: 66, minHeight: 36, maxHeight: 66)
                    .aspectRatio(1, contentMode: .fit)
                    .background(RoundedRectangle(cornerRadius: 9).fill(RadialGradient(colors: [Color(hex: 0x594033), Color(hex: 0x221920)], center: UnitPoint(x: 0.5, y: 0.65), startRadius: 0, endRadius: 46)))
                    .overlay(RoundedRectangle(cornerRadius: 9).stroke(Color(hex: 0x84604B), lineWidth: 1))
                    Text(r?.name ?? id).font(.system(size: 17, weight: .bold)).multilineTextAlignment(.center)
                        .lineLimit(2).minimumScaleFactor(0.7)
                    Text(r?.text ?? "").font(.system(size: 14, weight: .bold)).foregroundColor(Color(hex: 0xFFF0D9))
                        .multilineTextAlignment(.center).lineLimit(4).minimumScaleFactor(0.6)
                        .layoutPriority(-1)
                    Spacer(minLength: 0)
                }
                .padding(.horizontal, 10).padding(.top, 9).padding(.bottom, 6)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            Rectangle().fill(Color(hex: 0x6B4B44)).frame(height: 1).padding(.horizontal, 7)
            Button { showDetail = true } label: {
                Text("상세 ↗").font(.system(size: 14)).foregroundColor(Color(hex: 0xDBC3AE))
                    .frame(maxWidth: .infinity, minHeight: 44)
            }
            .buttonStyle(.plain)
            .accessibilityLabel("\(r?.name ?? id) 상세 보기")
        }
        .frame(width: width).frame(maxHeight: .infinity)
        .background(RoundedRectangle(cornerRadius: 8).fill(LinearGradient(colors: tint, startPoint: .topLeading, endPoint: .bottomTrailing)))
        .overlay(frame.map { $0.resizable(capInsets: EdgeInsets(top: 10, leading: 10, bottom: 10, trailing: 10), resizingMode: .stretch).allowsHitTesting(false) })
        .overlay(RoundedRectangle(cornerRadius: 8).stroke(gold, lineWidth: selected ? 2 : 0).allowsHitTesting(false))
        .clipShape(RoundedRectangle(cornerRadius: 8))
        .opacity(!anySelected || selected ? 1 : 0.85)
        .animation(.easeOut(duration: 0.12), value: selected)
        .alert(r?.name ?? id, isPresented: $showDetail) { Button("닫기", role: .cancel) {} } message: { Text(r?.text ?? "") }
        .accessibilityElement(children: .contain)
    }
}
