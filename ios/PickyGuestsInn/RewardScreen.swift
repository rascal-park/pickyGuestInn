import SwiftUI
import UIKit

/// 밤 보상창 — GPT 시안(reward-design-preview/index.html, README)을 그대로 옮긴 전체 화면.
/// 구성: 상단(제목·소원·골드) / 카드 3열(틀 9분할·아이콘 64·초상 44×64) / 파티 4칸 / 선택 효과 / 하단 바(넘기기·다시 뽑기·받기).
/// 글씨: 효과 16, 적용 범위 15, 저주 대가 14, 버튼 높이 44 이상. 틀은 90px 원본을 3배 스케일로 보고 네 변 10pt 고정.
struct RewardScreen: View {
    @ObservedObject var journey: JourneyState
    @State private var picked: String?
    @State private var scrollX: CGFloat = 0

    private let paper = Color(red: 0.96, green: 0.91, blue: 0.84)
    private let gold = Color(red: 0.96, green: 0.81, blue: 0.51)

    private func guestFor(_ id: String) -> Guest? { id == "hunter" ? .hunt : Guest(rawValue: id) }

    private enum Kind { case common, rare, guest, curse, synergy }

    private func kind(_ id: String) -> Kind {
        if let c = ShopData.card(id) {
            if c.cursed { return .curse }
            if c.needsGuest != nil { return .guest }
            if c.needsSynergy != nil { return .synergy }
            return c.rare ? .rare : .common
        }
        if ShopData.relic(id) != nil { return .rare }
        return .common
    }

    private func palette(_ k: Kind) -> (rim: Color, base: Color, glow: Color, label: String) {
        switch k {
        case .common: return (Color(hex: 0x8597AF), Color(hex: 0x1A2433), Color(hex: 0x2C425F), "카드")
        case .rare: return (Color(hex: 0xC8A269), Color(hex: 0x152A2B), Color(hex: 0x35524A), "희귀")
        case .guest: return (Color(hex: 0xCA8FA7), Color(hex: 0x2A1E35), Color(hex: 0x55324B), "손님 전용")
        case .curse: return (Color(hex: 0xCE899C), Color(hex: 0x291C34), Color(hex: 0x523554), "저주")
        case .synergy: return (Color(hex: 0xB39AF2), Color(hex: 0x1D1A38), Color(hex: 0x3A3170), "시너지")
        }
    }

    private func frameName(_ k: Kind) -> String {
        switch k {
        case .common, .synergy: return "frame_common"
        case .rare: return "frame_rare"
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

    var body: some View {
        ZStack {
            RadialGradient(colors: [Color(hex: 0x252333), Color(hex: 0x121520)], center: .top, startRadius: 0, endRadius: 700)
                .ignoresSafeArea()
            VStack(spacing: 6) {
                header
                optionStrip.frame(maxHeight: .infinity)
                partyRow
                Text(previewText).font(.system(size: 15)).foregroundColor(paper)
                    .frame(maxWidth: .infinity, minHeight: 20, alignment: .leading)
                    .lineLimit(2).minimumScaleFactor(0.85)
                footer
            }
            .padding(.horizontal, 14).padding(.vertical, 8)
        }
        .foregroundColor(paper)
    }

    // MARK: option strip (가로 스크롤 한 줄 · +N장 · 선택 유지)

    private struct ScrollXKey: PreferenceKey {
        static var defaultValue: CGFloat = 0
        static func reduce(value: inout CGFloat, nextValue: () -> CGFloat) { value = nextValue() }
    }

    private var optionStrip: some View {
        GeometryReader { geo in
            let ids = journey.rewardOptions
            let gap: CGFloat = 8
            let expanded = ids.count > 3
            let w = expanded ? geo.size.width * 0.29 : (geo.size.width - gap * 2) / 3
            let hidden = ids.indices.filter { CGFloat($0) * (w + gap) + w > scrollX + geo.size.width + 2 }
            let allRelics = !ids.isEmpty && ids.allSatisfy { ShopData.relic($0) != nil }
            ScrollViewReader { proxy in
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: gap) {
                        ForEach(ids, id: \.self) { id in
                            cardView(id).frame(width: w, height: geo.size.height).id(id)
                        }
                    }
                    .background(GeometryReader { g in
                        Color.clear.preference(key: ScrollXKey.self, value: -g.frame(in: .named("rewardStrip")).minX)
                    })
                }
                .coordinateSpace(name: "rewardStrip")
                .onPreferenceChange(ScrollXKey.self) { scrollX = max(0, $0) }
                .overlay(alignment: .trailing) {
                    if let first = hidden.first {
                        Button { withAnimation(.easeOut(duration: 0.2)) { proxy.scrollTo(ids[first], anchor: .leading) } } label: {
                            Text("+\(hidden.count)\(allRelics ? "개" : "장") →").font(.system(size: 14, weight: .bold))
                                .padding(.horizontal, 10).frame(minHeight: 44)
                                .background(RoundedRectangle(cornerRadius: 8).fill(Color.black.opacity(0.7)))
                                .overlay(RoundedRectangle(cornerRadius: 8).stroke(gold, lineWidth: 1))
                                .foregroundColor(Color(hex: 0xFFE4AC))
                        }
                        .padding(.trailing, 4)
                        .accessibilityLabel("가려진 후보 \(hidden.count)개 보기")
                    }
                }
            }
        }
    }

    // MARK: header / footer

    private var header: some View {
        HStack(alignment: .firstTextBaseline, spacing: 8) {
            VStack(alignment: .leading, spacing: 2) {
                Text("\(journey.night)번째 밤을 넘겼다").font(.system(size: 20, weight: .heavy))
                ForEach(journey.newWishes, id: \.self) { id in
                    Text("✓ \(BattleScene.specs[id]?.name ?? id)의 소원이 이루어졌다 · \(JourneyState.wishText[id] ?? "")")
                        .font(.system(size: 13, weight: .bold)).foregroundColor(gold).lineLimit(1).minimumScaleFactor(0.8)
                }
            }
            Spacer()
            Text(journey.night == 1 ? "첫 밤의 선물 · 1장 고르기" : "\(journey.rewardOptions.count)택1").font(.system(size: 13)).opacity(0.8)
            Text("보유 \(journey.gold)G").font(.system(size: 15, weight: .bold)).foregroundColor(gold)
        }
    }

    private var footer: some View {
        HStack(spacing: 8) {
            action("넘기기 (+\(journey.skipGold)G)", enabled: true) { picked = nil; journey.skipReward() }
            action("다시 뽑기 (\(journey.rerollCost == 0 ? "무료" : "\(journey.rerollCost)G"))", enabled: journey.canReroll) { picked = nil; journey.rerollReward() }
            if !journey.relics.isEmpty { relicChips }
            Spacer(minLength: 0)
            Button {
                if let id = picked { picked = nil; journey.pickReward(id) }
            } label: {
                Text(picked == nil ? "카드를 먼저 고르세요" : "이걸로 받기").font(.system(size: 16, weight: .bold))
                    .padding(.horizontal, 18).frame(minHeight: 44)
                    .background(RoundedRectangle(cornerRadius: 8).fill(Color(hex: 0xE6BD78)))
                    .foregroundColor(Color(hex: 0x292019))
            }
            .disabled(picked == nil).opacity(picked == nil ? 0.55 : 1)
        }
    }

    private func action(_ title: String, enabled: Bool, _ run: @escaping () -> Void) -> some View {
        Button(action: run) {
            Text(title).font(.system(size: 14)).padding(.horizontal, 12).frame(minHeight: 44)
                .background(RoundedRectangle(cornerRadius: 8).fill(Color(hex: 0x30262A)))
                .overlay(RoundedRectangle(cornerRadius: 8).stroke(Color(hex: 0x856D56), lineWidth: 1))
        }
        .disabled(!enabled).opacity(enabled ? 1 : 0.55)
    }

    /// 보유 소품: 맨 아래 글자 한 줄 대신 아이콘 칩.
    private var relicChips: some View {
        HStack(spacing: 4) {
            Text("소품").font(.system(size: 12)).opacity(0.7)
            ForEach(journey.relics.prefix(8), id: \.self) { id in
                if let img = PixelArt.cgImage("relic_" + id) {
                    Image(decorative: img, scale: 1).resizable().scaledToFit().frame(width: 28, height: 28)
                        .accessibilityLabel(ShopData.relic(id)?.name ?? id)
                }
            }
            if journey.relics.count > 8 { Text("+\(journey.relics.count - 8)").font(.system(size: 12)) }
        }
        .padding(.horizontal, 6).frame(minHeight: 36)
        .background(RoundedRectangle(cornerRadius: 8).fill(Color.black.opacity(0.3)))
    }

    // MARK: party

    private var targetGuest: String? { picked.flatMap { ShopData.card($0)?.needsGuest } }

    private var partyRow: some View {
        HStack(spacing: 6) {
            ForEach(journey.party, id: \.id) { m in
                let hit = m.id == targetGuest
                HStack(spacing: 4) {
                    if let g = guestFor(m.id), let p = InnArt.portrait(g) {
                        Image(uiImage: p).resizable().scaledToFit().frame(width: 22, height: 32)
                    }
                    Text(BattleScene.specs[m.id]?.name ?? m.id).font(.system(size: 13, weight: hit ? .heavy : .regular)).lineLimit(1).minimumScaleFactor(0.8)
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
        guard let id = picked else { return "카드를 눌러 효과와 적용 대상을 확인하세요." }
        let info = JourneyState.rewardInfo(id)
        if let g = ShopData.card(id)?.needsGuest { return "적용 대상: \(BattleScene.specs[g]?.name ?? g) · \(info.name)" }
        return "적용 대상: 파티 전체 · \(info.name)"
    }

    // MARK: card

    private func cardView(_ id: String) -> some View {
        let info = JourneyState.rewardInfo(id)
        let k = kind(id)
        let p = palette(k)
        let isPicked = picked == id
        let icon = PixelArt.cgImage("card_" + id) ?? PixelArt.cgImage("relic_" + id)
        let guest = ShopData.card(id)?.needsGuest.flatMap { guestFor($0) }
        let isRelic = ShopData.relic(id) != nil
        let label = isRelic ? "소품" : p.label
        let symbol: String = { switch k { case .curse: return "☠ "; case .rare: return "★ "; case .guest: return "♥ "; case .synergy: return "◆ "; default: return "" } }()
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
                    if let icon { Image(decorative: icon, scale: 1).interpolation(.high).resizable().scaledToFit().frame(width: 64, height: 64) }
                    ZStack(alignment: .topTrailing) {
                        Color.clear.frame(maxWidth: .infinity)
                        if let guest, let pic = InnArt.portrait(guest) {
                            Image(uiImage: pic).resizable().scaledToFit().frame(width: 44, height: 64)
                                .padding(2).background(RoundedRectangle(cornerRadius: 6).fill(p.base))
                                .overlay(RoundedRectangle(cornerRadius: 6).stroke(p.rim, lineWidth: 1))
                        }
                    }
                }
                Text(info.name).font(.system(size: 17, weight: .bold)).lineLimit(2).minimumScaleFactor(0.8)
                ScrollView(.vertical, showsIndicators: false) {
                    VStack(alignment: .leading, spacing: 2) {
                        ForEach(Array(lines.enumerated()), id: \.offset) { i, line in
                            Text(line).font(.system(size: i > 0 && k == .curse ? 14 : 16))
                                .foregroundColor(i > 0 && k == .curse ? Color(hex: 0xFFC1C6) : paper)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                    }.frame(maxWidth: .infinity, alignment: .leading)
                }
            }
            .padding(.horizontal, 14).padding(.vertical, 12)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(RoundedRectangle(cornerRadius: 7).fill(RadialGradient(colors: [p.glow, p.base], center: UnitPoint(x: 0.5, y: 0.35), startRadius: 0, endRadius: 190)))
            .overlay(frameImage(frameName(k)).map { $0.resizable(capInsets: EdgeInsets(top: 10, leading: 10, bottom: 10, trailing: 10), resizingMode: .stretch).allowsHitTesting(false) })
            .overlay(RoundedRectangle(cornerRadius: 7).stroke(gold, lineWidth: isPicked ? 3 : 0))
            .scaleEffect(isPicked ? 1.02 : 1)
            .opacity(picked == nil || isPicked ? 1 : 0.78)
            .animation(.easeOut(duration: 0.12), value: picked)
        }
        .buttonStyle(.plain)
        .accessibilityLabel("\(label) \(info.name). \(info.text)" + (isPicked ? " 선택됨" : ""))
    }
}

extension Color {
    init(hex: UInt32) {
        self.init(red: Double((hex >> 16) & 0xFF) / 255, green: Double((hex >> 8) & 0xFF) / 255, blue: Double(hex & 0xFF) / 255)
    }
}
