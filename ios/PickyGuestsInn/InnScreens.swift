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
        .background {        // behind, not beside: a picture larger than the screen must not push the content under the camera
            ZStack { Color(red: 0.06, green: 0.05, blue: 0.10); if let background { background } }.ignoresSafeArea()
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
        return sendsOff ? "배웅하기" : "교체하기"
    }
    /// The chosen guest's 소원 came true: they leave a gift behind (docs/39 §4).
    private var sendsOff: Bool { leaving.map { $0 < journey.party.count && journey.party[$0].grown } ?? false }
    private var statusText: String {
        guard let p = picked else { return cands.isEmpty ? "더 찾아온 손님이 없습니다." : "합류할 손님을 고르세요." }
        if full && leaving == nil { return "오른쪽에서 떠날 손님을 고르세요." }
        if sendsOff, let n = leavingName { return "\(n)을(를) 배웅하고 \(displayName(p))을(를) 맞이합니다." }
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

    /// Candidates on the left, the effect of the choice on the right. The right side scrolls by itself, so nothing can run into the buttons below.
    private var bodyView: some View {
        GeometryReader { g in
            let side = max(190, g.size.width * 0.33)
            let n = CGFloat(max(1, cands.count))
            let cardW = min(150, max(108, (g.size.width - side - 8 - 4 - 8 * (n - 1)) / n - 12))      // 12 = padding of the card
            HStack(spacing: 8) {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(alignment: .bottom, spacing: 8) {
                        ForEach(cands, id: \.self) { id in candidateCard(id, width: cardW, height: g.size.height) }
                        if cands.isEmpty { Text("더 찾아온 손님이 없습니다.").font(.system(size: 13)).foregroundColor(.gray).frame(maxWidth: .infinity) }
                    }.padding(.horizontal, 2)
                }
                ScrollView {
                    VStack(alignment: .leading, spacing: 8) {
                        if full && picked != nil { replacementList }
                        detail
                    }.padding(8).frame(maxWidth: .infinity, alignment: .leading)
                }
                .frame(width: side).background(RoundedRectangle(cornerRadius: 10).fill(screenPanel))
            }
            .overlay { if let d = detailId { detailOverlay(d) } }
        }
        .onAppear { if TestMode.shotPanel == "detail" { detailId = journey.visitors.first } }
    }

    private func candidateCard(_ id: String, width: CGFloat, height: CGFloat) -> some View {
        InnCandidateCard(id: id, height: height, on: picked == id, locked: false,
                         onTap: { picked = (picked == id) ? nil : id }, onDetail: { detailId = $0 }, width: width)
    }

    /// Who leaves: each name with its 소망 or 소원, so that a nearly fulfilled guest is not sent away by accident.
    private var replacementList: some View {
        VStack(alignment: .leading, spacing: 5) {
            Text("떠날 손님").font(.system(size: 13, weight: .bold)).foregroundColor(screenPaper)
            Text("소원을 이룬 손님은 배웅하면 선물을 남깁니다.").font(.system(size: 11)).foregroundColor(.gray).fixedSize(horizontal: false, vertical: true)
            ForEach(Array(journey.party.enumerated()), id: \.offset) { i, m in
                if m.id != "innkeeper" {
                    Button { leaving = (leaving == i) ? nil : i } label: {
                        VStack(alignment: .leading, spacing: 1) {
                            Text(displayName(m.id)).font(.system(size: 13, weight: .bold)).foregroundColor(leaving == i ? screenGold : screenPaper)
                            Text(JourneyState.wishNote(m) ?? "").font(.system(size: 11)).foregroundColor(m.grown ? screenGold : .gray).lineLimit(1).minimumScaleFactor(0.8)
                        }
                        .padding(.horizontal, 10).frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
                        .background(RoundedRectangle(cornerRadius: 6).fill(leaving == i ? Color(red: 0.29, green: 0.19, blue: 0.15) : Color.white.opacity(0.08)))
                        .overlay(RoundedRectangle(cornerRadius: 6).stroke(leaving == i ? screenGold : Color.clear, lineWidth: 1.5))
                    }.buttonStyle(.plain)
                }
            }
        }
    }

    private func detailOverlay(_ id: String) -> some View { InnCandidateDetail(id: id, since: journey.night + 1) }

    @ViewBuilder private var detail: some View {
        if let id = picked {
            let d: (gain: [String], lose: [String]) = (full && leaving != nil) ? journey.previewReplace(id, leaving: leaving!)
                : (full ? ([], []) : (journey.previewGain(id), []))
            VStack(alignment: .leading, spacing: 3) {
                if full && leaving == nil { Text("떠날 손님을 고르면 변화가 보입니다.").font(.system(size: 12)).foregroundColor(.gray) }
                else if d.gain.isEmpty && d.lose.isEmpty { Text("시너지 변화 없음").font(.system(size: 12)).foregroundColor(.gray) }
                if !(full && leaving == nil) { BondLine(member: PartyMember(id: id, hpFrac: 1, since: journey.night + 1), showProgress: false) }
                if full, let l = leaving, l < journey.party.count { farewellNote(id, leaving: journey.party[l]) }
                ForEach(d.gain, id: \.self) { Text("▲ " + $0).font(.system(size: 12, weight: .bold)).foregroundColor(.green).fixedSize(horizontal: false, vertical: true) }
                ForEach(d.lose, id: \.self) { Text("▼ " + $0).font(.system(size: 12, weight: .bold)).foregroundColor(.red) }
            }.frame(maxWidth: .infinity, alignment: .leading)
        } else {
            Text("후보를 탭하면 합류 효과가 보입니다.").font(.system(size: 12)).foregroundColor(.gray)
        }
    }
}

extension InnRecruitScreen {
    /// What a 배웅 or a plain change does besides the synergies.
    @ViewBuilder func farewellNote(_ id: String, leaving m: PartyMember) -> some View {
        let next = JourneyState.newcomer(id, after: m, since: journey.night + 1)
        if m.grown, let t = SkillBook.theme(m.id, front: true) {
            Text("선물 · \(t.giftName)").font(.system(size: 13, weight: .heavy)).foregroundColor(screenGold)
            Text("남은 여정 동안 " + t.giftText(journey.relics.contains("k_guestbook") ? 1.5 : 1)).font(.system(size: 12)).foregroundColor(screenPaper).fixedSize(horizontal: false, vertical: true)
            Text("▲ \(innDisplayName(id))은(는) 소망을 이룬 채로 옵니다. 다음 밤부터 소원에 도전합니다.").font(.system(size: 12, weight: .bold)).foregroundColor(.green).fixedSize(horizontal: false, vertical: true)
            if let b = SkillBook.bonds[m.id] { Text("▼ 인연 · " + b.name).font(.system(size: 12, weight: .bold)).foregroundColor(.red) }
        } else if let w = next.wish, w > 0 {
            Text("▲ 소망 절반을 이어받음 · \(Int(w))/\(Int(next.hopeGoal))에서 시작").font(.system(size: 12, weight: .bold)).foregroundColor(.green).fixedSize(horizontal: false, vertical: true)
        }
    }
}

/// 영입 후보 카드의 시너지·역할·스킬 이름. 스킬 설명은 상세에서 SkillBook 표를 그대로 보여 준다.
enum InnCandidateInfo {
    private static let roles: [String: String] = [
        "giant": "방어 · 큰 몸집",
        "hunter": "원거리 공격",
        "bathkeeper": "회복 지원",
        "witch": "범위 마법",
        "tailor": "방벽 지원",
        "swordsman": "근접 공격",
        "clockmaker": "마나 지원",
        "bard": "공격 지원",
        "cook": "회복 지원",
        "librarian": "표식 마법",
        "potter": "방어",
        "courier": "연속 공격",
        "ferryman": "공격 · 회복",
        "guide": "지휘 · 회복",
        "rabbit": "암살 · 회피",
        "dragon": "범위 화염",
    ]
    static let role: [String: String] = Dictionary(uniqueKeysWithValues: roles.map { id, text in
        (id, (SkillBook.theme(id, front: true)?.name ?? "") + " · " + text)
    })
    static func skill(_ id: String) -> String { SkillBook.skill(id, front: true)?.name ?? "" }
}

// MARK: lineup
/// 2x2: back row on the left (slots 2,3), front row on the right (slots 0,1). Edits a draft; only `배치 저장` applies it.
struct InnLineupScreen: View {
    @ObservedObject var journey: JourneyState
    let leave: () -> Void
    /// 방금 영입한 손님: 해당 칸을 잠깐 강조한다.
    var highlightId: String? = nil
    var nextTitle = "다음"
    /// Set only before the first night: a way back to the choices. The next button then stands on the right.
    var goBack: (() -> Void)? = nil
    var backTitle = "← 뒤로"
    @State private var flash = false
    @State private var box = DraftBox<[PartyMember]>([])
    @State private var from: Int?
    @State private var notice: String?
    @State private var history: [[PartyMember]] = []   // 되돌리기용 (저장 전까지만 유지)
    private var draft: [PartyMember] { box.shown }

    var body: some View {
        InnScaffold(title: "배치", gold: journey.gold, barColor: Color(hex: 0x231922).opacity(0.96), background: AnyView(ZStack { Image("lobel_shop_counter").resizable().scaledToFill(); LinearGradient(colors: [Color(hex: 0x1C1515).opacity(0.78), Color(hex: 0x1C1515).opacity(0.92)], startPoint: .top, endPoint: .bottom) }.ignoresSafeArea()), content: { bodyView }, left: {
            if let goBack { InnButton(title: backTitle) { if box.isDirty { save() }; goBack() } }
            else { InnButton(title: nextTitle) { if box.isDirty { save() }; leave() } }
        }, mid: {
            Text(notice ?? hint).font(.system(size: 12)).foregroundColor(notice == nil ? screenPaper : screenGold).multilineTextAlignment(.center).lineLimit(2)
        }, right: {
            HStack(spacing: 8) {
                InnButton(title: "되돌리기", enabled: !history.isEmpty) { undo() }
                if goBack == nil { InnButton(title: "배치 저장", kind: .primary, enabled: box.isDirty) { save() } }
                else { InnButton(title: nextTitle, kind: .primary) { if box.isDirty { save() }; leave() } }
            }
        })
        .overlay { if showOwned { OwnedItemsPanel(journey: journey) { showOwned = false } } }
        .overlay { if showGuests { GuestBoard(party: draft, close: { showGuests = false }) } }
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
        if b >= draft.count { return "빈 자리는 영입으로 채워집니다. 손님을 영입하면 사용할 수 있어요." }
        return "그 자리로는 옮길 수 없어요."
    }

    /// Everyone may stand anywhere (docs/31): the row only changes who is hit first and which side of Lumière fights.
    private func canMove(_ a: Int, to b: Int) -> Bool { a != b && a < draft.count && b < draft.count }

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
    @State private var showOwned = false
    @State private var showGuests = false

    private var effectPanel: some View {
        let effects = JourneyState.activeEffects(for: draft, cards: journey.ruleCards)
        let syn = effects.filter { $0.kind == .synergy }, bond = effects.filter { $0.kind == .bond }
        return ScrollView {
            VStack(alignment: .leading, spacing: 6) {
                chipGroup("시너지", syn, color: screenGold)
                chipGroup("인연", bond, color: Color(red: 0.3, green: 0.8, blue: 0.75))
                Text("칩을 누르고 있으면 상세가 보입니다.").font(.system(size: 11)).foregroundColor(.gray)
                panelButton("손님 정보") { showGuests = true }
                panelButton("가진 것") { showOwned = true }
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

    private func panelButton(_ title: String, _ run: @escaping () -> Void) -> some View {
        Button(action: run) {
            Text(title).font(.system(size: 12, weight: .bold)).frame(maxWidth: .infinity, minHeight: 40)
                .background(RoundedRectangle(cornerRadius: 8).fill(Color.white.opacity(0.14)))
        }.buttonStyle(.plain)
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

    /// Second line of a slot: the synergy, and for Lumière what this row makes her do.
    private func cellNote(_ m: PartyMember, front: Bool) -> String {
        let theme = SkillBook.themeNames(m.id, front: front)
        return m.id == "innkeeper" ? theme + " · " + (front ? "열쇠" : "랜턴") : "시너지 " + theme
    }

    private func cell(_ s: Int) -> some View {
        let m: PartyMember? = s < draft.count ? draft[s] : nil
        let target = from.map { canMove($0, to: s) } ?? false
        let fresh = flash && m != nil && m?.id == highlightId
        return Button { tap(s) } label: {
            HStack(spacing: 6) {
                if let m { GuestIdleSprite(id: m.id, height: 62) } else { Spacer().frame(width: 60) }
                VStack(alignment: .leading, spacing: 3) {
                    Text(m.map { BattleScene.specs[$0.id]?.name ?? $0.id } ?? "빈 자리").font(.system(size: 14, weight: .bold))
                    if let m {
                        ProgressView(value: Double(m.hpFrac)).tint(.green)
                        Text(cellNote(m, front: s < 2)).font(.system(size: 11)).foregroundColor(m.id == "innkeeper" ? screenGold : .gray).lineLimit(1).minimumScaleFactor(0.7)
                        if let wish = JourneyState.wishNote(m) {
                            WishBar(member: m)
                            Text(wish).font(.system(size: 11, weight: m.grown ? .bold : .regular)).foregroundColor(m.grown ? screenGold : screenPaper).lineLimit(1).minimumScaleFactor(0.7)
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
        InnScaffold(title: "로벨의 가판", gold: journey.gold, subtitle: journey.relics.contains("k_ledger") ? "두꺼운 장부 할인 15%" : nil, balancePrefix: "보유", barColor: Color(hex: 0x231922).opacity(0.96), background: AnyView(Image("lobel_shop_counter").resizable().scaledToFill().ignoresSafeArea()), content: {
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
        let text = id == "heal" ? "전원 체력 40% 회복" : (id == "heal_big" ? "전원 체력 80% 회복" : (gid != nil ? ((InnCandidateInfo.role[gid!] ?? "") + "\n" + InnCandidateInfo.skill(gid!)) : (c?.text ?? r?.text ?? "")))
        let kind = gid != nil ? "손님" : (c != nil ? (c!.grade.name + " 카드") : (r != nil ? "소품" : "회복"))
        let full = isFull(id), price = journey.price(id), list = journey.listPrice(id), ok = canBuy(id), sel = selected == id
        return Button { selected = id; result = nil } label: {
            VStack(spacing: 4) {
                Text((sel ? "✓ " : "") + kind).font(.system(size: 12 * k)).foregroundColor(Color(hex: 0xE6BD96))
                ZStack {
                    if let gid { GuestIdleSprite(id: gid, height: 52) }
                    else if let img = PixelArt.cgImage("card_" + id) ?? PixelArt.cgImage("relic_" + id) {
                        Image(decorative: img, scale: 1).interpolation(.high).resizable().scaledToFit().padding(4)
                    } else {
                        ItemGlyph(id: id, size: 48)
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

// MARK: night 1 prepare (full screen, 2 steps)
/// Step 0: pick exactly 2 starting guests (full-body idle sprites). Step 1: the first relic (from the 2nd journey on). Step 2: lineup, then the door.
struct InnPrepareScreen: View {
    @ObservedObject var journey: JourneyState
    @Binding var step: Int
    let back: () -> Void
    let start: () -> Void
    @State private var askLevel = false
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
                InnButton(title: journey.startGuests >= JourneyState.maxStartGuests ? "다음" : "\(journey.startGuests)/\(JourneyState.maxStartGuests) 선택", kind: .primary, enabled: journey.startGuests == JourneyState.maxStartGuests) { step = journey.startRelics.isEmpty ? 2 : 1 }
            })
        } else if step == 2 {
            InnLineupScreen(journey: journey, leave: start, nextTitle: "문을 연다",
                            goBack: { step = journey.startRelics.isEmpty ? 0 : 1 }, backTitle: journey.startRelics.isEmpty ? "← 손님" : "← 소품")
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
            let n = CGFloat(max(1, journey.visitors.count))
            let cardW = min(150, (g.size.width - 8 * (n - 1)) / n - 12)          // four guests fit on the narrowest screen too
            VStack(spacing: 6) {
                HStack(alignment: .bottom, spacing: 8) {
                    ForEach(journey.visitors, id: \.self) { id in guestCard(id, width: cardW, height: g.size.height - 46) }
                }.frame(maxHeight: .infinity)
                synergyInfo.frame(height: 40)
            }
            .overlay { if let d = detailId { InnCandidateDetail(id: d) } }
        }
    }

    private func guestCard(_ id: String, width: CGFloat, height: CGFloat) -> some View {
        let on = journey.ids.contains(id)
        let locked = !on && journey.startGuests >= JourneyState.maxStartGuests
        return InnCandidateCard(id: id, height: height, on: on, locked: locked,
                                onTap: { journey.toggleStart(id) }, onDetail: { detailId = $0 }, width: width)
    }

    /// Synergies of the party chosen so far. Lumière starts in the front row (방벽, 온기); in the back row she counts as 불씨 and 발걸음.
    private var synergyInfo: some View {
        let list = JourneyState.synergyProgress(for: journey.ids)
        let lit = list.first { $0.lit }
        return VStack(alignment: .leading, spacing: 3) {
            Text("시너지  " + list.map { $0.label }.joined(separator: "   ") + "   (루미에: 앞열 방벽·온기, 뒷열 불씨·발걸음)")
                .font(.system(size: 12, weight: .bold)).foregroundColor(screenPaper).lineLimit(1).minimumScaleFactor(0.8)
            if let lit { Text("▲ \(lit.name) 켜짐 · \(lit.theme.text(count: lit.have))").font(.system(size: 12)).foregroundColor(.green).lineLimit(1).minimumScaleFactor(0.7) }
            else { Text("같은 시너지 손님이 2명이면 켜지고, 3명이면 더 강해집니다.").font(.system(size: 12)).foregroundColor(.gray) }
        }.frame(maxWidth: .infinity, alignment: .leading)
    }

    // MARK: step 1 — docs/selection-preview/rewards.html 구조 (RewardScreen과 같은 배경·틀)
    private let rewardGold = Color(red: 0.96, green: 0.81, blue: 0.51)
    private var pickedRelic: String? { journey.startRelics.first { journey.relics.contains($0) } }

    private var relicScreen: some View {
        ZStack {
            Color(hex: 0x120F14).ignoresSafeArea()
            Color.clear.overlay { Image("lobel_shop_counter").resizable().scaledToFill() }.clipped().ignoresSafeArea()      // must not widen the content under the camera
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
                        levelUpButton
                    }
                    Spacer(minLength: 4)
                    Text(relicStatus).font(.system(size: 12)).foregroundColor(screenPaper).multilineTextAlignment(.center).lineLimit(2)
                    Spacer(minLength: 4)
                    InnButton(title: pickedRelic.flatMap { ShopData.relic($0)?.name }.map { "\($0) 장착" } ?? "배치하기", kind: .primary,
                              enabled: journey.startGuests == JourneyState.maxStartGuests && journey.startChoiceDone) { step = 2 }
                }
                .padding(.horizontal, 10).frame(minHeight: 54).background(Color(hex: 0x231922).opacity(0.96))
            }
        }
        .foregroundColor(Color(red: 0.96, green: 0.91, blue: 0.84))
    }

    /// "+" up to the highest open stage, then the price of the next one in 등불.
    @ViewBuilder private var levelUpButton: some View {
        let meta = MetaProgress.load()
        if journey.level < meta.maxLevel { InnButton(title: "+") { journey.setLevel(journey.level + 1) } }
        else if let price = meta.nextLevelPrice {
            InnButton(title: "\(meta.maxLevel + 1)단계 열기 · 등불 \(price)", enabled: meta.lanterns >= price) { askLevel = true }
                .alert("더 긴 밤 \(meta.maxLevel + 1)단계", isPresented: $askLevel) {
                    Button("등불 \(price)개로 열기") { journey.openLevel() }
                    Button("취소", role: .cancel) {}
                } message: { Text("가진 등불 \(meta.lanterns)개. \(meta.maxLevel)단계를 완주하면 등불 없이 열립니다.") }
        }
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
    var width: CGFloat = 150

    var body: some View {
        VStack(spacing: 4) {
            Button(action: onTap) {
                VStack(spacing: 4) {
                    GuestIdleSprite(id: id, height: min(max(56, height - 128), 150))          // 128 = the texts, the button and the padding
                        .scaleEffect(on ? 1.06 : 1, anchor: .bottom)
                        .padding(.top, 4)
                        .background(alignment: .bottom) { Ellipse().fill(Color(hex: 0xCB9A59).opacity(0.27)).frame(width: 110, height: 16).offset(y: -2) }
                        .overlay(alignment: .topTrailing) { if on { Text("✓").font(.system(size: 16, weight: .heavy)).foregroundColor(screenGold) } }
                    Text(innDisplayName(id)).font(.system(size: 14, weight: .bold))
                    if let r = InnCandidateInfo.role[id] { Text(r).font(.system(size: 12)).foregroundColor(screenGold).lineLimit(1).minimumScaleFactor(0.8) }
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
        .frame(width: width).frame(maxHeight: .infinity).padding(6)
        .background(RoundedRectangle(cornerRadius: 10).fill(on ? screenGold.opacity(0.14) : Color.white.opacity(0.04)))
        .overlay(RoundedRectangle(cornerRadius: 10).stroke(on ? screenGold : Color.clear, lineWidth: 2))
        .opacity(locked ? 0.45 : 1)
    }
}

struct InnCandidateDetail: View {
    let id: String
    var since = 1        // first night the guest would fight in
    var body: some View {
        VStack(spacing: 4) {
            Text(innDisplayName(id)).font(.system(size: 14, weight: .bold)).foregroundColor(screenGold)
            if let r = InnCandidateInfo.role[id] { Text(r).font(.system(size: 12)).foregroundColor(screenPaper) }
            if let s = SkillBook.skill(id, front: true) {
                Text("스킬 · \(s.name) (마나 \(Int(s.mana)))").font(.system(size: 13, weight: .bold)).foregroundColor(screenGold)
                Text(s.text).font(.system(size: 12)).foregroundColor(screenPaper).fixedSize(horizontal: false, vertical: true)
            }
            BondLine(member: PartyMember(id: id, hpFrac: 1, since: since), showProgress: false)
            if let t = SkillBook.theme(id, front: true) {
                Text("시너지 " + t.name + " · 2명: " + t.textTwo).font(.system(size: 12)).foregroundColor(screenPaper).fixedSize(horizontal: false, vertical: true)
            }
        }
        .multilineTextAlignment(.center).padding(12).frame(maxWidth: 320)
        .background(RoundedRectangle(cornerRadius: 10).fill(screenPanel.opacity(0.97)))
        .allowsHitTesting(false)
    }
}

func innDisplayName(_ id: String) -> String { BattleScene.specs[id]?.name ?? id }
