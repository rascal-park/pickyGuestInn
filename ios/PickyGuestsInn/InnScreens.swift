import SwiftUI

/// Full-screen night-break screens (docs/inn-flow-preview/LAYOUT.md): recruit and lineup.
/// Each is its own screen with a top bar, a body and a bottom bar. Selection is local; only the confirm button changes the run.
private let screenPaper = Color(red: 0.95, green: 0.8, blue: 0.6)
private let screenGold = Color(red: 0.95, green: 0.75, blue: 0.3)
private let screenPanel = Color(red: 0.10, green: 0.08, blue: 0.15)

/// Top bar 42pt, bottom bar 52pt, body in between. Everything sits inside the system safe area plus 12pt on the sides.
struct InnScaffold<Body: View, Left: View, Mid: View, Right: View>: View {
    let title: String
    let gold: Int
    var subtitle: String? = nil        // 상점 상단 할인 표기 등 (docs/lobel-shop)
    var balancePrefix: String? = nil   // "보유" 등
    var barColor: Color? = nil         // 상·하단 바 배경 (nil = 기존)
    var background: AnyView? = nil     // nil = 기존 단색
    @ViewBuilder var content: () -> Body
    @ViewBuilder var left: () -> Left
    @ViewBuilder var mid: () -> Mid
    @ViewBuilder var right: () -> Right

    var body: some View {
        ZStack {
            Color(red: 0.06, green: 0.05, blue: 0.10).ignoresSafeArea()
            if let background { background }
            VStack(spacing: 0) {
                HStack(spacing: 12) {
                    Text(title).font(.system(size: subtitle == nil ? 18 : 19, weight: .heavy))
                    if let subtitle { Text(subtitle).font(.system(size: 13)).foregroundColor(Color(hex: 0xF0C381)) }
                    Spacer()
                    Text((balancePrefix.map { $0 + " " } ?? "") + "\(gold)G").font(.system(size: subtitle == nil ? 14 : 16, weight: .bold)).foregroundColor(subtitle == nil ? screenGold : Color(hex: 0xFFDFA3))
                }.frame(height: 42).padding(.horizontal, barColor == nil ? 0 : 12).background(barColor ?? Color.clear)
                content().frame(maxWidth: .infinity, maxHeight: .infinity).padding(.vertical, 6)
                HStack(spacing: 8) {
                    left()
                    Spacer(minLength: 4)
                    mid()
                    Spacer(minLength: 4)
                    right()
                }.frame(height: 52).padding(.horizontal, barColor == nil ? 0 : 6).background(barColor ?? Color.clear)
            }
            .padding(.horizontal, 12).foregroundColor(.white)
        }
    }
}

private struct InnButton: View {
    let title: String
    var kind: Kind = .normal
    var enabled = true
    let action: () -> Void
    enum Kind { case normal, primary, danger }
    var body: some View {
        Button(action: action) {
            Text(title).font(.system(size: 14, weight: .bold)).padding(.horizontal, 14)
                .frame(minWidth: 88, minHeight: 44)
                .background(RoundedRectangle(cornerRadius: 8).fill(fill))
        }
        .buttonStyle(.plain).disabled(!enabled).opacity(enabled ? 1 : 0.4)
    }
    private var fill: Color {
        switch kind {
        case .primary: return Color(red: 0.62, green: 0.4, blue: 0.2)
        case .danger: return Color(red: 0.5, green: 0.2, blue: 0.2)
        case .normal: return Color.white.opacity(0.14)
        }
    }
}

// MARK: recruit
struct InnRecruitScreen: View {
    @ObservedObject var journey: JourneyState
    let leave: () -> Void
    /// 영입 확정 직후 호출 — 완료 화면 없이 바로 배치표로 넘어간다 (recruit.html 기준).
    let onRecruited: (String) -> Void
    var leaveTitle = "영입 건너뛰기"
    @State private var picked: String?
    @State private var leaving: Int?
    @State private var detailId: String?   // `상세`를 누르고 있는 동안만 표시

    private var full: Bool { journey.party.count >= journey.partyCap }
    private var cands: [String] { journey.visitors }

    var body: some View {
        InnScaffold(title: "손님 영입", gold: journey.gold, subtitle: "여관 방명록", barColor: Color(hex: 0x231922).opacity(0.96), background: AnyView(ZStack { Color(hex: 0x1C1515); RadialGradient(colors: [Color(hex: 0x62402E).opacity(0.33), .clear], center: UnitPoint(x: 0.65, y: 0), startRadius: 0, endRadius: 520) }.ignoresSafeArea()), content: { bodyView }, left: {
            InnButton(title: leaveTitle, action: leave)
        }, mid: {
            Text(statusText).font(.system(size: 12)).foregroundColor(screenPaper).multilineTextAlignment(.center).lineLimit(2)
        }, right: {
            InnButton(title: confirmTitle, kind: .primary, enabled: canConfirm, action: confirm)
        })
        .onChange(of: picked) { _ in leaving = nil }
    }

    private var canConfirm: Bool { picked != nil && (!full || leaving != nil) }
    private func displayName(_ id: String) -> String { innDisplayName(id) }
    private var leavingName: String? {
        guard let i = leaving, i < journey.party.count else { return nil }
        return displayName(journey.party[i].id)
    }
    /// 만석이면 버튼에 나갈 손님 이름을 보여 줘서 잘못된 교체를 막는다 (docs/30 C-25).
    private var confirmTitle: String {
        guard full else { return "영입하기" }
        return "교체하기"
    }
    private var statusText: String {
        guard let p = picked else { return cands.isEmpty ? "더 찾아온 손님이 없습니다." : "합류할 손님을 고르세요." }
        if full && leaving == nil { return "아래 '교체할 손님'에서 떠날 손님을 고르세요." }
        if full, let n = leavingName { return "\(n) 대신 \(displayName(p))이(가) 합류합니다." }
        return "빈자리에 합류합니다."
    }

    private func confirm() {
        guard let id = picked else { return }
        if full, let i = leaving { journey.accept(id); journey.replace(at: i) } else if !full { journey.accept(id) }
        // 영입은 1회에 딱 1명: 나머지 후보는 떠난다 (재방문 금지 목록에는 넣지 않음).
        journey.visitors.removeAll()
        picked = nil; leaving = nil
        onRecruited(id)
    }

    private var bodyView: some View {
        GeometryReader { g in
            candidateStage(height: g.size.height)
        }
    }

    /// recruit.html: 가로 스크롤 후보 한 줄 + 만석이면 `교체할 손님` 줄.
    private func candidateStage(height: CGFloat) -> some View {
        VStack(spacing: 6) {
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(alignment: .bottom, spacing: 8) {
                    ForEach(cands, id: \.self) { id in candidateCard(id, height: height) }
                    if cands.isEmpty { Text("더 찾아온 손님이 없습니다.").font(.system(size: 13)).foregroundColor(.gray).frame(maxWidth: .infinity) }
                }.padding(.horizontal, 2)
            }
            if full && picked != nil { replacementRow }
            if picked != nil { detail.padding(.horizontal, 6).frame(maxWidth: .infinity, alignment: .leading) }
        }
        .overlay { if let d = detailId { detailOverlay(d) } }
    }

    private func candidateCard(_ id: String, height: CGFloat) -> some View {
        InnCandidateCard(id: id, height: height, on: picked == id, locked: false,
                         onTap: { picked = (picked == id) ? nil : id }, onDetail: { detailId = $0 })
    }

    private var replacementRow: some View {
        HStack(spacing: 6) {
            Text("교체할 손님").font(.system(size: 13, weight: .bold)).foregroundColor(screenPaper)
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 5) {
                    ForEach(Array(journey.party.enumerated()), id: \.offset) { i, m in
                        if m.id != "innkeeper" {
                            Button { leaving = (leaving == i) ? nil : i } label: {
                                Text(displayName(m.id)).font(.system(size: 13, weight: .bold))
                                    .foregroundColor(leaving == i ? screenGold : screenPaper)
                                    .padding(.horizontal, 10).frame(minHeight: 36)
                                    .background(RoundedRectangle(cornerRadius: 6).fill(leaving == i ? Color(red: 0.29, green: 0.19, blue: 0.15) : Color.white.opacity(0.08)))
                                    .overlay(RoundedRectangle(cornerRadius: 6).stroke(leaving == i ? screenGold : Color.clear, lineWidth: 1.5))
                            }.buttonStyle(.plain)
                        }
                    }
                }
            }
        }
    }

    private func detailOverlay(_ id: String) -> some View { InnCandidateDetail(id: id) }

    @ViewBuilder private var detail: some View {
        if let id = picked {
            let d: (gain: [String], lose: [String]) = (full && leaving != nil) ? journey.previewReplace(id, leaving: leaving!)
                : (full ? ([], []) : (journey.previewGain(id), []))
            VStack(alignment: .leading, spacing: 3) {
                if full && leaving == nil { Text("떠날 손님을 고르면 변화가 보입니다.").font(.system(size: 12)).foregroundColor(.gray) }
                else if d.gain.isEmpty && d.lose.isEmpty { Text("시너지 변화 없음").font(.system(size: 12)).foregroundColor(.gray) }
                if let id = picked, let b = InnBond.table[id], !(full && leaving == nil) { Text("▲ 인연 · " + b.name).font(.system(size: 12, weight: .bold)).foregroundColor(.green) }
                if full, let l = leaving, l < journey.party.count, let b = InnBond.table[journey.party[l].id] { Text("▼ 인연 · " + b.name).font(.system(size: 12, weight: .bold)).foregroundColor(.red) }
                ForEach(d.gain, id: \.self) { Text("▲ " + $0).font(.system(size: 12, weight: .bold)).foregroundColor(.green) }
                ForEach(d.lose, id: \.self) { Text("▼ " + $0).font(.system(size: 12, weight: .bold)).foregroundColor(.red) }
            }.frame(maxWidth: .infinity, alignment: .leading)
        } else {
            Text("후보를 탭하면 합류 효과가 보입니다.").font(.system(size: 12)).foregroundColor(.gray)
        }
    }
}

/// 영입 후보 카드의 역할·대표 스킬 (docs/selection-preview/preview.js `guests` 기준; 시안에 없는 손님은 전투 스킬명으로 대체).
enum InnCandidateInfo {
    /// preview.js `guests` 16명 전원 (hunter = Guest.hunt).
    private static let table: [String: (role: String, skill: String)] = [
        "giant": ("방어 · 앞열 전용", "받는 피해 감소"),
        "hunter": ("원거리 공격", "마녀와 함께라면 화살로 점화"),
        "bathkeeper": ("회복 지원", "밤 시작 시 파티 회복"),
        "witch": ("범위 마법", "표적 주변에 마법 피해"),
        "tailor": ("방벽 지원", "동료에게 방벽 부여"),
        "swordsman": ("근접 공격", "처치 후 다음 공격 강화"),
        "clockmaker": ("가속 지원", "동료 한 명의 공격 가속"),
        "bard": ("공격 지원", "공격할 때마다 아군 공격 강화"),
        "cook": ("회복 지원", "가장 다친 동료에게 식사"),
        "librarian": ("표식 지원", "표식이 찍힌 적은 피해 증가"),
        "potter": ("방어", "적 무리마다 자신에게 방벽"),
        "courier": ("빠른 공격", "처치 후 다음 공격이 빨라짐"),
        "ferryman": ("공격 · 인연 강화", "루미에 인연으로 다음 공격 강화"),
        "guide": ("인연 회복", "루미에 인연으로 아군 회복"),
        "rabbit": ("회피", "적이 쓰러지면 회피 준비"),
        "dragon": ("범위 화염", "세 번째 공격으로 범위 화상"),
    ]
    static let role: [String: String] = table.mapValues { $0.role }
    static func skill(_ id: String) -> String {
        table[id]?.skill ?? Guest(rawValue: id == "hunter" ? "hunt" : id)?.skillName ?? ""
    }
}

// MARK: lineup
/// 2x2: back row on the left (slots 2,3), front row on the right (slots 0,1). Edits a draft; only `배치 저장` applies it.
struct InnLineupScreen: View {
    @ObservedObject var journey: JourneyState
    let leave: () -> Void
    /// 방금 영입한 손님: 해당 칸을 잠깐 강조한다.
    var highlightId: String? = nil
    var nextTitle = "다음"
    @State private var flash = false
    @State private var box = DraftBox<[PartyMember]>([])
    @State private var from: Int?
    @State private var notice: String?
    @State private var history: [[PartyMember]] = []   // 되돌리기용 (저장 전까지만 유지)
    private var draft: [PartyMember] { box.shown }

    var body: some View {
        InnScaffold(title: "배치", gold: journey.gold, barColor: Color(hex: 0x231922).opacity(0.96), background: AnyView(ZStack { Image("lobel_shop_counter").resizable().scaledToFill(); LinearGradient(colors: [Color(hex: 0x1C1515).opacity(0.78), Color(hex: 0x1C1515).opacity(0.92)], startPoint: .top, endPoint: .bottom) }.ignoresSafeArea()), content: { bodyView }, left: {
            InnButton(title: nextTitle) { if box.isDirty { save() }; leave() }
        }, mid: {
            Text(notice ?? hint).font(.system(size: 12)).foregroundColor(notice == nil ? screenPaper : screenGold).multilineTextAlignment(.center).lineLimit(2)
        }, right: {
            HStack(spacing: 8) {
                InnButton(title: "되돌리기", enabled: !history.isEmpty) { undo() }
                InnButton(title: "배치 저장", kind: .primary, enabled: box.isDirty) { save() }
            }
        })
        .onAppear {
            box = DraftBox(journey.party); history = []
            if highlightId != nil {
                flash = true
                DispatchQueue.main.asyncAfter(deadline: .now() + 1.8) { withAnimation { flash = false } }
            }
        }
    }

    private var hint: String {
        guard let f = from else { return "자리를 옮길 캐릭터를 탭하세요." }
        return "\(BattleScene.specs[draft[f].id]?.name ?? "")을(를) 옮길 칸을 탭하세요."
    }

    /// 막힌 이유를 알려 준다 (조용히 무시하지 않음).
    private func blockReason(_ a: Int, _ b: Int) -> String {
        let ida = draft[a].id, idb = b < draft.count ? draft[b].id : ""
        if b >= draft.count { return "빈 자리는 영입으로 채워집니다. 손님을 영입하면 사용할 수 있어요." }
        if ida == "innkeeper" || idb == "innkeeper" { return "루미에는 반대 열로만 옮길 수 있어요." }
        if ida == "giant" || idb == "giant" { return "거인은 뒷열에 설 수 없어요." }
        return "그 자리로는 옮길 수 없어요."
    }

    /// The innkeeper only crosses to the other row; the giant never stands in the back row.
    private func canMove(_ a: Int, to b: Int) -> Bool {
        guard a != b else { return false }
        let ida = draft[a].id, idb = b < draft.count ? draft[b].id : ""
        if ida == "innkeeper" || idb == "innkeeper" { return (a < 2) != (b < 2) }
        if ida == "giant" && b >= 2 { return false }
        if idb == "giant" && a >= 2 { return false }
        return true
    }

    private func tap(_ i: Int) {
        notice = nil
        guard let f = from else {
            if i < draft.count { from = i } else { notice = "빈 자리입니다. 옮길 캐릭터를 먼저 탭하세요." }
            return
        }
        if f == i { from = nil; return }              // 같은 칸을 다시 탭하면 선택 해제
        if i < draft.count, draft[i].id != draft[f].id, canMove(f, to: i) {
            history.append(box.shown)
            box.edit { $0.swapAt(f, i) }
        } else {
            notice = blockReason(f, i)
        }
        from = nil
    }

    private func undo() {
        guard let last = history.popLast() else { return }
        box.edit { $0 = last }
        from = nil; notice = nil
    }

    private func save() { if box.commit() { journey.party = box.committed }; history = []; from = nil; notice = nil }

    private var bodyView: some View {
        GeometryReader { g in
            let w = (g.size.width - 16) / 10
            HStack(spacing: 8) {
                column(slots: [2, 3], title: "뒷열 · 랜턴").frame(width: w * 4)
                column(slots: [0, 1], title: "앞열 · 열쇠").frame(width: w * 4)
                effectPanel.frame(width: w * 2)
            }
        }
    }

    // 시너지(황동)·인연(청록) 칩: 이름만 표시, 누르고 있는 동안만 상세 오버레이 (대표님 지시). 판정은 JourneyState.activeEffects 하나만 사용.
    // 오버레이 크기·누름 시간은 GPT 시안 확정 전 임시값.
    @State private var pressed: JourneyState.ActiveEffect?

    private var effectPanel: some View {
        let effects = JourneyState.activeEffects(for: draft.map { $0.id })
        let syn = effects.filter { $0.kind == .synergy }, bond = effects.filter { $0.kind == .bond }
        return ScrollView {
            VStack(alignment: .leading, spacing: 6) {
                chipGroup("시너지", syn, color: screenGold)
                chipGroup("인연", bond, color: Color(red: 0.3, green: 0.8, blue: 0.75))
                Text("칩을 누르고 있으면 상세가 보입니다.").font(.system(size: 11)).foregroundColor(.gray)
            }.frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(8).background(RoundedRectangle(cornerRadius: 10).fill(screenPanel))
        .overlay(alignment: .topLeading) {
            if let e = pressed {
                VStack(alignment: .leading, spacing: 3) {
                    Text(e.name).font(.system(size: 13, weight: .heavy))
                    Text(e.members.joined(separator: " · ")).font(.system(size: 12))
                    Text(e.detail).font(.system(size: 12)).foregroundColor(screenPaper)
                }
                .padding(14).frame(width: 220, alignment: .leading)
                .background(RoundedRectangle(cornerRadius: 12).fill(Color(hex: 0x282122)))
                .overlay(RoundedRectangle(cornerRadius: 12).stroke(Color(hex: 0x8D6440), lineWidth: 1))
                .offset(x: -228, y: 0)         // 칩 왼쪽(손가락 바깥)에 띄운다
                .allowsHitTesting(false)
            }
        }
    }

    @ViewBuilder private func chipGroup(_ title: String, _ list: [JourneyState.ActiveEffect], color: Color) -> some View {
        Text(title).font(.system(size: 11, weight: .bold)).foregroundColor(screenPaper)
        if list.isEmpty { Text("없음").font(.system(size: 11)).foregroundColor(.gray) }
        ForEach(list) { e in
            Text(e.name).font(.system(size: 12, weight: .bold)).foregroundColor(color).lineLimit(1).minimumScaleFactor(0.8)
                .padding(.horizontal, 8).padding(.vertical, 5)
                .background(Capsule().fill(color.opacity(0.16))).overlay(Capsule().stroke(color, lineWidth: 1))
                .gesture(DragGesture(minimumDistance: 0).onChanged { _ in pressed = e }.onEnded { _ in pressed = nil })
        }
    }

    private func column(slots: [Int], title: String) -> some View {
        VStack(spacing: 6) {
            Text(title).font(.system(size: 12, weight: .bold)).foregroundColor(screenPaper)
            ForEach(slots, id: \.self) { s in cell(s) }
        }
    }

    private func cell(_ s: Int) -> some View {
        let m: PartyMember? = s < draft.count ? draft[s] : nil
        let keeper = m?.id == "innkeeper"
        let target = from.map { canMove($0, to: s) } ?? false
        let fresh = flash && m != nil && m?.id == highlightId
        return Button { tap(s) } label: {
            HStack(spacing: 6) {
                if let m { GuestIdleSprite(id: m.id, height: 70) } else { Spacer().frame(width: 60) }
                VStack(alignment: .leading, spacing: 3) {
                    Text(m.map { BattleScene.specs[$0.id]?.name ?? $0.id } ?? "빈 자리").font(.system(size: 14, weight: .bold))
                    if let m {
                        ProgressView(value: Double(m.hpFrac)).tint(.green)
                        if keeper {
                            Text((s < 2 ? "열쇠 · 공격 ×0.7 체력 ×1.3" : "랜턴 · 공격 ×1.4 체력 ×0.8")).font(.system(size: 11)).foregroundColor(screenGold).lineLimit(1).minimumScaleFactor(0.7)
                        } else {
                            Text(s < 2 ? "앞열" : "뒷열").font(.system(size: 11)).foregroundColor(.gray)
                        }
                    }
                }
            }
            .padding(6).frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
            .background(RoundedRectangle(cornerRadius: 10).fill(from == s || fresh ? screenGold.opacity(0.2) : Color.white.opacity(0.05)))
            .overlay(RoundedRectangle(cornerRadius: 10).stroke(from == s || fresh ? screenGold : (target ? Color.green.opacity(0.8) : Color.clear), lineWidth: 2))
        }.buttonStyle(.plain)
    }
}

// MARK: shop (Lobel the rabbit + product cards) — docs/lobel-shop/HANDOFF.md
struct InnShopScreen: View {
    @ObservedObject var journey: JourneyState
    let leave: () -> Void
    @State private var line = "천천히 둘러봐요."
    @State private var shelf: [String] = []     // 진입 시 진열 순서 고정. 구매한 칸은 "품절"로 남겨 뒤 상품이 앞당겨지지 않게 한다.
    @State private var selected: String?        // 셀 탭 = 미리보기, 하단 버튼 = 확정
    @State private var result: String?
    @ScaledMetric(relativeTo: .body) private var k: CGFloat = 1   // 큰 글자 설정(Dynamic Type) 배율 — HANDOFF 160% 기준

    /// 수치+조사(예: 20%를)가 줄바꿈으로 갈라지지 않게 묶는다.
    private func glue(_ s: String) -> String {
        s.replacingOccurrences(of: "([0-9]+[%G]?)(?=[가-힣])", with: "$1\u{2060}", options: .regularExpression)
    }

    var body: some View {
        InnScaffold(title: "로벨의 가판", gold: journey.gold, subtitle: journey.relics.contains("k_ledger") ? "상점 문 할인 10%" : nil, balancePrefix: "보유", barColor: Color(hex: 0x231922).opacity(0.96), background: AnyView(Image("lobel_shop_counter").resizable().scaledToFill().ignoresSafeArea()), content: {
            GeometryReader { geo in
                let usable = geo.size.width - 8
                let panelW = usable * 0.2
                let cellW = max(115, (usable * 0.8 - 8 * 3) / 4)
                HStack(spacing: 8) {
                    VStack(spacing: 8) {
                        Spacer(minLength: 0)
                        Image("lobel_shop_portrait").resizable().scaledToFit().frame(maxWidth: min(100, panelW)).accessibilityHidden(true)
                        Text("로벨").font(.system(size: 15 * k, weight: .bold)).foregroundColor(Color(hex: 0xF6D29B))
                        Text(line).font(.system(size: 13 * k)).foregroundColor(Color(hex: 0xF0DDCA)).multilineTextAlignment(.center).fixedSize(horizontal: false, vertical: true)
                        Spacer(minLength: 0)
                    }
                    .padding(10).frame(width: panelW).frame(maxHeight: .infinity)
                    .background(RoundedRectangle(cornerRadius: 8).fill(Color(hex: 0x211824).opacity(0.95)))
                    .overlay(RoundedRectangle(cornerRadius: 8).stroke(Color(hex: 0x74513F), lineWidth: 1))
                    if shelf.isEmpty {
                        Text("오늘 가져온 물건은 다 팔렸어요.").font(.system(size: 14 * k)).foregroundColor(.gray).frame(maxWidth: .infinity)
                    } else {
                        ScrollView(.vertical, showsIndicators: false) {      // 큰 글자에서는 본문만 스크롤, 상·하단 바는 고정
                            ScrollView(.horizontal, showsIndicators: false) {
                                HStack(spacing: 8) { ForEach(shelf, id: \.self) { id in
                                    if journey.stock.contains(id) { productCell(id, width: cellW) } else { soldCell(width: cellW) }
                                } }.frame(minHeight: geo.size.height)
                            }
                        }
                    }
                }
            }
        }, left: {
            InnButton(title: "다음 밤", action: { line = "돌아가는 길 조심해요."; leave() })
        }, mid: {
            Text(result ?? previewText).font(.system(size: 13 * k)).foregroundColor(Color(hex: 0xF3DECA)).lineLimit(2).multilineTextAlignment(.center)
        }, right: {
            if let id = selected, journey.stock.contains(id) {
                InnButton(title: "\(journey.price(id))G에 구매", kind: .primary, enabled: canBuy(id)) { buy(id) }
            } else { Color.clear.frame(width: 1) }
        })
        .onAppear { if shelf.isEmpty { shelf = journey.shelfOrder.isEmpty ? journey.stock : journey.shelfOrder } }
        .onChange(of: journey.stock) { new in if !Set(new).isSubset(of: Set(shelf)) { shelf = new } }
    }

    private func isFull(_ id: String) -> Bool { id.hasPrefix("g_") && journey.party.count >= journey.partyCap }
    private func canBuy(_ id: String) -> Bool { !isFull(id) && journey.gold >= journey.price(id) }
    private func name(_ id: String) -> String {
        if id == "heal" { return "체력 회복" }; if id == "heal_big" { return "큰 체력 회복" }
        if id.hasPrefix("g_") { return BattleScene.specs[String(id.dropFirst(2))]?.name ?? id }
        return ShopData.card(id)?.name ?? ShopData.relic(id)?.name ?? id
    }
    private var previewText: String {
        guard let id = selected, journey.stock.contains(id) else { return "상품을 눌러 확인하세요." }
        return "\(name(id)) · 구매 후 \(journey.gold - journey.price(id))G"
    }
    private func buy(_ id: String) {
        guard canBuy(id) else { return }
        let n = name(id)
        journey.buy(id)
        selected = nil; result = "\(n) 구매 완료"; line = "잘 골랐어요."
    }
    private func soldCell(width: CGFloat) -> some View {
        VStack(spacing: 6) {
            Image("lobel_shop_sold").resizable().scaledToFit().frame(width: 62)
            Text("품절").font(.system(size: 13 * k, weight: .bold)).foregroundColor(Color(hex: 0xF6DFCB))
        }
        .frame(width: width).frame(maxHeight: .infinity)
        .background(productBackground(selected: false))
        .overlay(RoundedRectangle(cornerRadius: 8).stroke(Color(hex: 0x90674F), lineWidth: 1))
        .accessibilityElement(children: .combine)
    }
    private func productBackground(selected: Bool) -> some View {
        RoundedRectangle(cornerRadius: 8).fill(LinearGradient(colors: selected ? [Color(hex: 0x49312F), Color(hex: 0x2B2029)] : [Color(hex: 0x34242D), Color(hex: 0x211823)], startPoint: .topLeading, endPoint: .bottomTrailing))
    }

    private func productCell(_ id: String, width: CGFloat) -> some View {
        let c = ShopData.card(id), r = ShopData.relic(id)
        let gid = id.hasPrefix("g_") ? String(id.dropFirst(2)) : nil
        let text = id == "heal" ? "전원 체력 40% 회복" : (id == "heal_big" ? "전원 체력 80% 회복" : (gid != nil ? ("소원 · " + (JourneyState.wishText[gid!] ?? "")) : (c?.text ?? r?.text ?? "")))
        let kind = gid != nil ? "손님" : (c != nil ? (c!.rare ? "희귀 카드" : "카드") : (r != nil ? "소품" : "회복"))
        let full = isFull(id), price = journey.price(id), list = journey.listPrice(id), ok = canBuy(id), sel = selected == id
        return Button { selected = id; result = nil } label: {
            VStack(spacing: 4) {
                Text((sel ? "✓ " : "") + kind).font(.system(size: 12 * k)).foregroundColor(Color(hex: 0xE6BD96))
                ZStack {
                    if let gid { GuestIdleSprite(id: gid, height: 52) }
                    else if let img = PixelArt.cgImage("card_" + id) ?? PixelArt.cgImage("relic_" + id) {
                        Image(decorative: img, scale: 1).resizable().interpolation(.none).scaledToFit().padding(4)
                    } else if id.hasPrefix("heal") {
                        Text("✚").font(.system(size: 28 * k)).foregroundColor(Color(hex: 0xB4D69D))
                    }
                }.frame(width: k > 1.3 ? 44 : 56, height: k > 1.3 ? 44 : 56)
                .background(RoundedRectangle(cornerRadius: 9).fill(Color(hex: 0x201720)))
                .overlay(RoundedRectangle(cornerRadius: 9).stroke(Color(hex: 0x6D4F42), lineWidth: 1))
                Text(name(id)).font(.system(size: 15 * k, weight: .heavy)).multilineTextAlignment(.center).fixedSize(horizontal: false, vertical: true)
                Text(glue(text)).font(.system(size: 13 * k)).foregroundColor(Color(hex: 0xE1CDBB)).multilineTextAlignment(.center).fixedSize(horizontal: false, vertical: true)
                Spacer(minLength: 0)
                HStack(spacing: 5) {
                    if list > price { Text("\(list)G").font(.system(size: 12 * k)).strikethrough().foregroundColor(Color(hex: 0xECD1B7)) }
                    Text("\(price)G").font(.system(size: 13 * k, weight: .bold))
                }
                .foregroundColor(ok ? Color(hex: 0xFFE6B8) : Color(hex: 0xEDDBD1))
                .frame(maxWidth: .infinity, minHeight: 32)
                .background(RoundedRectangle(cornerRadius: 5).fill(ok ? Color(hex: 0x63402F) : Color(hex: 0x3D3036)))
                .overlay(RoundedRectangle(cornerRadius: 5).stroke(ok ? Color(hex: 0x9B6F49) : Color(hex: 0x735955), lineWidth: 1))
                Text(full ? "여관이 가득 찼어요" : (ok ? " " : "\(price - journey.gold)G 부족")).font(.system(size: 13 * k)).foregroundColor(Color(hex: 0xFFCC9D)).lineLimit(2).minimumScaleFactor(0.8)
            }
            .padding(.horizontal, 8).padding(.vertical, 9)
            .frame(width: width).frame(maxHeight: .infinity)
            .background(productBackground(selected: sel))
            .overlay(RoundedRectangle(cornerRadius: 8).stroke(sel ? Color(hex: 0xE7B878) : Color(hex: 0x90674F), lineWidth: sel ? 2 : 1))
        }.buttonStyle(.plain)
    }
}

// MARK: inn hub (party standing, menus around)
struct InnHubScreen: View {
    @ObservedObject var journey: JourneyState
    let openShop: () -> Void
    let openRecruit: () -> Void
    let openLineup: () -> Void

    var body: some View {
        InnScaffold(title: "여관", gold: journey.gold, content: {
            VStack(spacing: 8) {
                HStack(alignment: .bottom, spacing: 10) {
                    ForEach(Array(journey.party.enumerated()), id: \.offset) { _, m in
                        VStack(spacing: 4) {
                            GuestIdleSprite(id: m.id, height: 150)
                            Text(BattleScene.specs[m.id]?.name ?? m.id).font(.system(size: 12, weight: .bold))
                            ProgressView(value: Double(m.hpFrac)).tint(.green).frame(width: 70)
                        }
                    }
                }.frame(maxWidth: .infinity, maxHeight: .infinity)
                HStack(spacing: 10) {
                    InnButton(title: journey.shopOpen ? "상점" : "상점 (닫힘)", enabled: journey.shopOpen, action: openShop)
                    InnButton(title: journey.visitors.isEmpty ? "손님 영입 (없음)" : "손님 영입 (\(journey.visitors.count))", enabled: !journey.visitors.isEmpty, action: openRecruit)
                    InnButton(title: "배치", action: openLineup)
                }
            }
        }, left: { Color.clear.frame(width: 1) }, mid: {
            Text("전투 중에는 바꿀 수 없습니다.").font(.system(size: 12)).foregroundColor(.gray)
        }, right: {
            InnButton(title: "다음 밤", kind: .primary) { journey.openDoors() }
        })
    }
}

// MARK: 여관 인연 문구 (docs/25). 효과 코드는 BattleScene.fireBonds — 둘을 같이 고칠 것.
enum InnBond {
    static let table: [String: (name: String, text: String)] = [
        "tailor": ("바늘 방벽", "방벽 8% · 파괴 시 적 2명"),
        "giant": ("든든한 등", "방벽 8% · 적 하나 0.5초 멈춤"),
        "potter": ("두 겹 굽기", "방벽 8% · 기존 방벽에 4% 추가"),
        "swordsman": ("맞댄 칼과 열쇠", "방벽 8% · 다음 공격 피해 +20%"),
        "bathkeeper": ("온탕의 온기", "방벽 8% · 다친 아군 회복 3%"),
        "hunter": ("열쇠구멍 조준", "다음 화살 +50% · 불붙으면 +20% 추가"),
        "witch": ("등불 폭발", "다음 폭발 피해 +50%"),
        "librarian": ("불씨 색인", "불붙은 적에 다음 공격 피해 +50%"),
        "dragon": ("한 모금 불", "다음 공격 +50% · 불 1초 연장"),
        "ferryman": ("등불 따라 젓는 노", "루미에와 같은 적 · 다음 공격 +50%"),
        "cook": ("한 입 더", "전원 회복 3% · 대기 −0.3초"),
        "bard": ("문 앞 합창", "전원 회복 3% · 노래 중첩 +1"),
        "clockmaker": ("맞물린 톱니", "전원 회복 3% · 적 전체 0.3초 멈춤"),
        "guide": ("먼 등불", "전원 회복 3%"),
        "courier": ("급행 배달", "가속 +1단 · 루미에 대기 −0.2초"),
        "rabbit": ("깡총 응급처치", "체력 ≤50% 다음 피격 회피 · 그 외 회복 3%"),
    ]
}

// MARK: night 1 prepare (full screen, 2 steps)
/// Step 0: pick exactly 2 starting guests (full-body idle sprites). Step 1: pick the first relic and open the door.
struct InnPrepareScreen: View {
    @ObservedObject var journey: JourneyState
    @Binding var step: Int
    let back: () -> Void
    let start: () -> Void
    @State private var focus: String?
    @State private var detailId: String?

    private var recruitBackground: AnyView {
        AnyView(ZStack {
            Color(hex: 0x1C1515)
            RadialGradient(colors: [Color(hex: 0x62402E).opacity(0.33), .clear], center: UnitPoint(x: 0.65, y: 0), startRadius: 0, endRadius: 520)
        }.ignoresSafeArea())
    }

    var body: some View {
        if step == 0 {
            InnScaffold(title: "첫 번째 밤 · 손님 2명 고르기", gold: journey.gold, barColor: Color(hex: 0x231922).opacity(0.96), background: recruitBackground, content: {
                guestStep
            }, left: {
                InnButton(title: "타이틀로", action: back)
            }, mid: {
                Text(statusText).font(.system(size: 12)).foregroundColor(screenPaper).multilineTextAlignment(.center).lineLimit(2)
            }, right: {
                InnButton(title: journey.startGuests >= JourneyState.maxStartGuests ? "다음" : "\(journey.startGuests)/\(JourneyState.maxStartGuests) 선택", kind: .primary, enabled: journey.startGuests == JourneyState.maxStartGuests) { step = 1 }
            })
        } else {
            relicScreen
        }
    }

    private var statusText: String {
        if step == 0 {
            return "여관주인과 함께할 손님을 2명 고르세요. 나머지는 이후 밤에 영입할 수 있습니다. (\(journey.startGuests)/\(JourneyState.maxStartGuests))"
        }
        return journey.startRelics.isEmpty ? "문 너머에서 슬라임이 몰려옵니다." : "첫 소품을 하나 고르세요."
    }

    // MARK: step 0
    private var guestStep: some View {
        GeometryReader { g in
            VStack(spacing: 6) {
                HStack(alignment: .bottom, spacing: 8) {
                    ForEach(journey.visitors, id: \.self) { id in guestCard(id, height: g.size.height) }
                }.frame(maxHeight: .infinity)
                synergyInfo.frame(height: 34)
            }
            .overlay { if let d = detailId { InnCandidateDetail(id: d) } }
        }
    }

    private func guestCard(_ id: String, height: CGFloat) -> some View {
        let on = journey.ids.contains(id)
        let locked = !on && journey.startGuests >= JourneyState.maxStartGuests
        return InnCandidateCard(id: id, height: height, on: on, locked: locked,
                                onTap: { focus = id; journey.toggleStart(id) }, onDetail: { detailId = $0 })
    }

    @ViewBuilder private var synergyInfo: some View {
        let gains = focus.flatMap { journey.ids.contains($0) ? journey.previewGain($0) : nil } ?? []
        VStack(alignment: .leading, spacing: 3) {
            if gains.isEmpty { Text("손님을 탭하면 합류하고, 다시 탭하면 돌려보냅니다.").font(.system(size: 12)).foregroundColor(.gray) }
            ForEach(gains, id: \.self) { Text("▲ " + $0).font(.system(size: 12, weight: .bold)).foregroundColor(.green) }
        }.frame(maxWidth: .infinity, alignment: .leading)
    }

    // MARK: step 1 — docs/selection-preview/rewards.html 구조 (RewardScreen과 같은 배경·틀)
    private let rewardGold = Color(red: 0.96, green: 0.81, blue: 0.51)
    private var pickedRelic: String? { journey.startRelics.first { journey.relics.contains($0) } }

    private var relicScreen: some View {
        ZStack {
            Color(hex: 0x120F14).ignoresSafeArea()
            Image("lobel_shop_counter").resizable().scaledToFill().ignoresSafeArea()
            LinearGradient(stops: [.init(color: Color(hex: 0x241620).opacity(0.26), location: 0), .init(color: Color(hex: 0x191618).opacity(0.68), location: 1)], startPoint: .top, endPoint: .bottom)
                .ignoresSafeArea()
            VStack(spacing: 0) {
                HStack(spacing: 8) {
                    VStack(alignment: .leading, spacing: 1) {
                        Text("첫 번째 밤 · 출발 준비").font(.system(size: 12)).foregroundColor(Color(hex: 0xEBC6A2))
                        Text("소품 선택").font(.system(size: 18, weight: .heavy))
                    }
                    Spacer()
                    Text("보유 \(journey.gold)G").font(.system(size: 14, weight: .bold)).foregroundColor(Color(hex: 0xFFDFA3))
                }
                .padding(.horizontal, 12).frame(minHeight: 49).background(Color(hex: 0x231922).opacity(0.96))
                Rectangle().fill(rewardGold.opacity(0.35)).frame(height: 1)
                relicStrip
                    .frame(maxHeight: .infinity)
                    .clipShape(RoundedRectangle(cornerRadius: 10))
                    .background(RoundedRectangle(cornerRadius: 10).fill(Color.black.opacity(0.3)))
                    .overlay(RoundedRectangle(cornerRadius: 10).stroke(rewardGold.opacity(0.6), lineWidth: 1.5).allowsHitTesting(false))
                    .padding(.horizontal, 8).padding(.vertical, 6)
                Rectangle().fill(rewardGold.opacity(0.35)).frame(height: 1)
                HStack(spacing: 8) {
                    InnButton(title: "← 손님", action: { step = 0 })
                    if MetaProgress.load().maxLevel > 0 {
                        InnButton(title: "−") { journey.setLevel(journey.level - 1) }
                        Text(journey.level == 0 ? "보통의 밤" : "더 긴 밤 \(journey.level)단계").font(.system(size: 12, weight: .bold))
                        InnButton(title: "+") { journey.setLevel(journey.level + 1) }
                    }
                    Spacer(minLength: 4)
                    Text(relicStatus).font(.system(size: 12)).foregroundColor(screenPaper).multilineTextAlignment(.center).lineLimit(2)
                    Spacer(minLength: 4)
                    InnButton(title: pickedRelic.flatMap { ShopData.relic($0)?.name }.map { "\($0) 장착" } ?? "문을 연다", kind: .primary,
                              enabled: journey.startGuests == JourneyState.maxStartGuests && journey.startChoiceDone, action: start)
                }
                .padding(.horizontal, 10).frame(minHeight: 54).background(Color(hex: 0x231922).opacity(0.96))
            }
        }
        .foregroundColor(Color(red: 0.96, green: 0.91, blue: 0.84))
    }

    private var relicStatus: String {
        guard !journey.startRelics.isEmpty else { return "문 너머에서 슬라임이 몰려옵니다." }
        if let id = pickedRelic, let r = ShopData.relic(id) { return "\(r.name) · \(r.text)" }
        return "\(journey.startRelics.count)개 중 하나를 골라 주세요."
    }

    private var relicStrip: some View {
        GeometryReader { g in
            if journey.startRelics.isEmpty {
                Text("준비가 끝났습니다.").font(.system(size: 14)).frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                let n = journey.startRelics.count
                let gap: CGFloat = 8
                let inner = max(0, g.size.width - 20)
                let w = n > 3 ? inner * 0.31 : max(0, (inner - gap * 2) / 3)
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: gap) {
                        ForEach(journey.startRelics, id: \.self) { id in
                            RelicChoiceCard(id: id, width: w, selected: journey.relics.contains(id), anySelected: pickedRelic != nil) {
                                journey.toggleStartRelic(id)
                            }
                        }
                    }
                    .frame(height: max(0, g.size.height - 20))
                    .padding(10)
                }
            }
        }
    }
}


// MARK: 공용 후보 카드 (영입·첫밤 손님 고르기)
struct InnCandidateCard: View {
    let id: String
    let height: CGFloat
    let on: Bool
    let locked: Bool
    let onTap: () -> Void
    let onDetail: (String?) -> Void

    var body: some View {
        VStack(spacing: 4) {
            Button(action: onTap) {
                VStack(spacing: 4) {
                    GuestIdleSprite(id: id, height: min(height * 0.5, 160) * (on ? 1.075 : 1))
                        .padding(.top, 4)
                        .background(alignment: .bottom) { Ellipse().fill(Color(hex: 0xCB9A59).opacity(0.27)).frame(width: 110, height: 16).offset(y: -2) }
                        .overlay(alignment: .topTrailing) { if on { Text("✓").font(.system(size: 16, weight: .heavy)).foregroundColor(screenGold) } }
                    Text(innDisplayName(id)).font(.system(size: 14, weight: .bold))
                    if let r = InnCandidateInfo.role[id] { Text(r).font(.system(size: 12)).foregroundColor(screenGold).lineLimit(1) }
                    Text(InnCandidateInfo.skill(id)).font(.system(size: 12)).foregroundColor(screenPaper)
                        .lineLimit(2).multilineTextAlignment(.center)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottom)
            }.buttonStyle(.plain).disabled(locked)
            Text("상세").font(.system(size: 12, weight: .bold)).foregroundColor(screenGold)
                .frame(minWidth: 44, minHeight: 32)
                .overlay(RoundedRectangle(cornerRadius: 6).stroke(screenGold.opacity(0.6)))
                .gesture(DragGesture(minimumDistance: 0).onChanged { _ in onDetail(id) }.onEnded { _ in onDetail(nil) })
                .accessibilityLabel("\(innDisplayName(id)) 상세 보기")
        }
        .frame(width: 150).frame(maxHeight: .infinity).padding(6)
        .background(RoundedRectangle(cornerRadius: 10).fill(on ? screenGold.opacity(0.14) : Color.white.opacity(0.04)))
        .overlay(RoundedRectangle(cornerRadius: 10).stroke(on ? screenGold : Color.clear, lineWidth: 2))
        .opacity(locked ? 0.45 : 1)
    }
}

struct InnCandidateDetail: View {
    let id: String
    var body: some View {
        VStack(spacing: 4) {
            Text(innDisplayName(id)).font(.system(size: 14, weight: .bold)).foregroundColor(screenGold)
            if let w = JourneyState.wishText[id] { Text("소원 · " + w).font(.system(size: 12)).foregroundColor(screenPaper) }
            if let b = InnBond.table[id] {
                Text("◇ " + b.name).font(.system(size: 12, weight: .bold)).foregroundColor(screenGold)
                Text(b.text).font(.system(size: 12)).foregroundColor(screenPaper)
            }
        }
        .multilineTextAlignment(.center).padding(12).frame(maxWidth: 320)
        .background(RoundedRectangle(cornerRadius: 10).fill(screenPanel.opacity(0.97)))
        .allowsHitTesting(false)
    }
}

func innDisplayName(_ id: String) -> String { BattleScene.specs[id]?.name ?? id }
