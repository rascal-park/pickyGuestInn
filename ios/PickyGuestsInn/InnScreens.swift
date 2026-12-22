import SwiftUI

/// Full-screen night-break screens (docs/inn-flow-preview/LAYOUT.md): recruit and lineup.
/// Each is its own screen with a top bar, a body and a bottom bar. Selection is local; only the confirm button changes the run.
private let screenPaper = Color(hex: 0xDEC6AE)       // secondary text
private let screenGold = Color(hex: 0xF5CE90)
private let screenPanel = Color(hex: 0x282122)
private let screenGood = Color(hex: 0xA9D7A8)
private let screenBad = Color(hex: 0xFFC4A8)

/// Colours of the approved mockups (docs/selection-preview/preview.css, docs/formation-board, docs/lobel-shop).
enum InnInk {
    static let cream = Color(hex: 0xFAEAD6)
    static let bar = Color(hex: 0x231922).opacity(0.96)
    static let line = Color(hex: 0x805D49)
    static let wood = [Color(hex: 0x36262F), Color(hex: 0x211823)]
    static let woodPicked = [Color(hex: 0x50362E), Color(hex: 0x2B2029)]
    static let rim = Color(hex: 0x90674F)
    static let picked = Color(hex: 0xF2C573)
}

/// Full-screen background. The picture hangs on a plain colour as an overlay, so a picture wider than the screen
/// can never push the content under the camera hole.
struct InnBackdrop: View {
    enum Kind { case room, counter, board }
    var kind: Kind = .counter
    var body: some View {
        Color(hex: kind == .counter ? 0x211723 : 0x1C1515)
            .overlay {
                switch kind {
                case .counter:
                    Image("lobel_shop_counter").resizable().scaledToFill()
                        .overlay(LinearGradient(colors: [Color(hex: 0x241620).opacity(0.26), Color(hex: 0x191618).opacity(0.68)], startPoint: .top, endPoint: .bottom))
                case .room:
                    RadialGradient(colors: [Color(hex: 0x62402E).opacity(0.5), .clear], center: UnitPoint(x: 0.65, y: 0), startRadius: 0, endRadius: 520)
                case .board:
                    RadialGradient(colors: [Color(hex: 0x735032).opacity(0.65), .clear], center: UnitPoint(x: 0.75, y: 0), startRadius: 0, endRadius: 560)
                }
            }
            .clipped().ignoresSafeArea().accessibilityHidden(true)
    }
}

/// The wooden card shared by guests, cards, relics and goods: gradient, inner line, rim.
struct OfferFrame: ViewModifier {
    var selected = false
    var fill = InnInk.wood
    var rim = InnInk.rim
    func body(content: Content) -> some View {
        content
            .background(RoundedRectangle(cornerRadius: 8).fill(LinearGradient(colors: selected ? InnInk.woodPicked : fill, startPoint: .topLeading, endPoint: .bottomTrailing)))
            .overlay(RoundedRectangle(cornerRadius: 7).strokeBorder(Color(hex: 0x3C2A35), lineWidth: 2).padding(1).opacity(selected ? 0 : 1).allowsHitTesting(false))
            .overlay(RoundedRectangle(cornerRadius: 8).strokeBorder(selected ? InnInk.picked : rim, lineWidth: selected ? 2 : 1).allowsHitTesting(false))
    }
}

/// Small framed value at the right end of the top bar.
struct InnBadge: View {
    let text: String
    var body: some View {
        Text(text).font(.system(size: 14, weight: .bold)).foregroundColor(screenGold).lineLimit(1)
            .padding(.horizontal, 10).padding(.vertical, 5)
            .background(RoundedRectangle(cornerRadius: 6).fill(Color(hex: 0x37251F)))
            .overlay(RoundedRectangle(cornerRadius: 6).strokeBorder(Color(hex: 0x7F5A42), lineWidth: 1))
    }
}

/// Top bar, body, bottom bar. The bars reach the screen edges; what is on them stays inside the safe area plus 12pt.
struct InnScaffold<Main: View, Left: View, Mid: View, Right: View>: View {
    let title: String
    var kicker: String? = nil          // small line above the title
    var note: String? = nil            // beside the title (상점 할인)
    var status: String? = nil          // under the title (배치표)
    var alert = false                  // the status answers a tap that did nothing
    var badge: String? = nil
    var backdrop: InnBackdrop.Kind = .counter
    var bars = true
    @ViewBuilder var content: () -> Main
    @ViewBuilder var left: () -> Left
    @ViewBuilder var mid: () -> Mid
    @ViewBuilder var right: () -> Right

    private var barFill: Color { bars ? InnInk.bar : .clear }
    private var rule: some View { Rectangle().fill(bars ? InnInk.line : .clear).frame(height: 1).ignoresSafeArea(edges: .horizontal) }

    var body: some View {
        ZStack {
            InnBackdrop(kind: backdrop)
            VStack(spacing: 0) {
                HStack(spacing: 10) {
                    VStack(alignment: .leading, spacing: 1) {
                        if let kicker { Text(kicker).font(.system(size: 11)).foregroundColor(screenPaper) }
                        Text(title).font(.system(size: 19, weight: .heavy))
                        if let status { Text(status).font(.system(size: 13, weight: alert ? .bold : .regular)).foregroundColor(alert ? screenGold : screenPaper).lineLimit(1).minimumScaleFactor(0.8) }
                    }
                    if let note { Text(note).font(.system(size: 13)).foregroundColor(Color(hex: 0xF0C381)).lineLimit(2).minimumScaleFactor(0.8) }
                    Spacer(minLength: 8)
                    if let badge { InnBadge(text: badge) }
                }
                .padding(.horizontal, bars ? 24 : 14).frame(height: 48)
                .background(barFill, ignoresSafeAreaEdges: .all)
                rule
                content().frame(maxWidth: .infinity, maxHeight: .infinity).padding(.vertical, 8).padding(.horizontal, 12)
                rule
                HStack(spacing: 8) {
                    left()
                    Spacer(minLength: 4)
                    mid()
                    Spacer(minLength: 4)
                    right()
                }
                .padding(.horizontal, bars ? 18 : 12).frame(height: 52)
                .background(barFill, ignoresSafeAreaEdges: .all)
            }
            .foregroundColor(InnInk.cream)
        }
    }
}

struct InnButton: View {
    let title: String
    var kind: Kind = .normal
    var enabled = true
    /// nil when the action itself makes the sound.
    var sound: String? = "tap"
    let action: () -> Void
    enum Kind { case normal, primary }
    var body: some View {
        Button { if let sound { InnSound.play(sound, volume: 0.6) }; action() } label: {
            Text(title).font(.system(size: 14, weight: .bold)).lineLimit(1).minimumScaleFactor(0.75).foregroundColor(ink).padding(.horizontal, 12)
                .frame(minWidth: 72, minHeight: 44)
                .background(RoundedRectangle(cornerRadius: 6).fill(fill))
                .overlay(RoundedRectangle(cornerRadius: 6).strokeBorder(rim, lineWidth: 1))
        }
        .buttonStyle(.plain).disabled(!enabled)
    }
    private var ink: Color { !enabled ? Color(hex: 0xC4AB9A) : (kind == .primary ? Color(hex: 0x25170E) : InnInk.cream) }
    private var fill: Color { Color(hex: !enabled ? 0x302529 : (kind == .primary ? 0xE7B568 : 0x34262B)) }
    private var rim: Color { Color(hex: !enabled ? 0x6D5045 : (kind == .primary ? 0xF1C983 : 0x92684F)) }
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
    @State private var detailId: String?

    private var full: Bool { journey.party.count >= journey.partyCap }
    private var cands: [String] { journey.visitors }

    var body: some View {
        InnScaffold(title: "손님 영입", kicker: "여관 방명록", badge: "손님 \(max(0, journey.party.count - 1))/\(journey.partyCap - 1)", backdrop: .room, content: { bodyView }, left: {
            InnButton(title: leaveTitle, action: leave)
        }, mid: {
            Text(statusText).font(.system(size: 13)).foregroundColor(screenPaper).multilineTextAlignment(.center).lineLimit(2).minimumScaleFactor(0.8)
        }, right: {
            InnButton(title: confirmTitle, kind: .primary, enabled: canConfirm, sound: nil, action: confirm)
        })
        .onChange(of: picked) { p in leaving = nil; if p != nil { InnSound.play("card", volume: 0.6) } }
        .overlay { if let d = detailId { InnCandidateDetail(id: d, since: journey.night + 1) { detailId = nil } } }
        .onAppear { if TestMode.shotPanel == "detail" { detailId = journey.visitors.first } }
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
        guard let p = picked else { return cands.isEmpty ? "더 찾아온 손님이 없습니다." : "함께할 손님을 골라 주세요." }
        if full && leaving == nil { return "떠날 손님을 골라 주세요." }
        if sendsOff, let n = leavingName { return "\(n)을(를) 배웅하고 \(displayName(p))을(를) 맞이합니다." }
        if full, let n = leavingName { return "\(n) 대신 \(displayName(p))이(가) 합류합니다." }
        return "빈자리에 합류합니다."
    }

    private func confirm() {
        guard let id = picked else { return }
        InnSound.play(full && sendsOff ? "farewell" : "join", volume: 0.8)
        if full, let i = leaving { journey.accept(id); journey.replace(at: i) } else if !full { journey.accept(id) }
        // 영입은 1회에 딱 1명: 나머지 후보는 떠난다 (재방문 금지 목록에는 넣지 않음).
        journey.visitors.removeAll()
        picked = nil; leaving = nil
        onRecruited(id)
    }

    /// Candidates fill the width. What the choice changes appears in a strip below them once one is picked.
    private var bodyView: some View {
        GeometryReader { g in
            let columns = CGFloat(max(3, cands.count))
            let cardW = (g.size.width - 8 * (columns - 1)) / columns
            let strip: CGFloat = picked == nil ? 0 : (full ? 80 : 32)
            VStack(spacing: 8) {
                if cands.isEmpty {
                    Text("더 찾아온 손님이 없습니다.").font(.system(size: 14)).foregroundColor(screenPaper).frame(maxWidth: .infinity, maxHeight: .infinity)
                } else {
                    HStack(spacing: 8) {
                        ForEach(cands, id: \.self) { id in
                            InnCandidateCard(id: id, width: cardW, height: max(0, g.size.height - (strip > 0 ? strip + 8 : 0)), on: picked == id, locked: false,
                                             onTap: { picked = (picked == id) ? nil : id }, onDetail: { detailId = id })
                        }
                    }.frame(maxWidth: .infinity)
                }
                if let id = picked {
                    VStack(spacing: 4) {
                        if full { replacementRow.frame(height: 46) }
                        changeLine(id).frame(maxWidth: .infinity, maxHeight: .infinity)
                    }.frame(height: strip)
                }
            }
        }
    }

    /// Who leaves: each name with its 소망 or 소원, so that a nearly fulfilled guest is not sent away by accident.
    private var replacementRow: some View {
        HStack(spacing: 6) {
            Text("떠날 손님").font(.system(size: 13, weight: .bold)).foregroundColor(Color(hex: 0xF1D6B8)).fixedSize()
            ForEach(Array(journey.party.enumerated()), id: \.offset) { i, m in
                if m.id != "innkeeper" {
                    let on = leaving == i
                    Button { leaving = on ? nil : i; InnSound.play("tap", volume: 0.6) } label: {
                        VStack(spacing: 1) {
                            Text((on ? "✓ " : "") + displayName(m.id)).font(.system(size: 13, weight: .bold)).foregroundColor(on ? screenGold : InnInk.cream)
                            Text(JourneyState.wishNote(m) ?? "").font(.system(size: 11)).foregroundColor(m.grown ? screenGold : screenPaper).lineLimit(1).minimumScaleFactor(0.7)
                        }
                        .padding(.horizontal, 6).frame(maxWidth: .infinity, minHeight: 46)
                        .background(RoundedRectangle(cornerRadius: 6).fill(Color(hex: on ? 0x4B3125 : 0x34262B)))
                        .overlay(RoundedRectangle(cornerRadius: 6).strokeBorder(on ? screenGold : Color(hex: 0x92684F), lineWidth: on ? 2 : 1))
                    }.buttonStyle(.plain)
                }
            }
        }
    }

    /// One paragraph: what joins, what is lost, what the leaving guest gives.
    private func changeLine(_ id: String) -> some View {
        joined(changes(id)).font(.system(size: 12, weight: .semibold)).multilineTextAlignment(.center).lineLimit(2).minimumScaleFactor(0.75)
    }

    private func joined(_ parts: [(text: String, color: Color)]) -> Text {
        var out = Text("")
        for (i, p) in parts.enumerated() { out = out + Text((i > 0 ? "   " : "") + p.text).foregroundColor(p.color) }
        return out
    }

    private func changes(_ id: String) -> [(text: String, color: Color)] {
        if full && leaving == nil { return [("떠날 손님을 고르면 변화가 보입니다. 소원을 이룬 손님은 배웅하면 선물을 남깁니다.", screenPaper)] }
        var out: [(text: String, color: Color)] = []
        var gain = journey.previewGain(id), lose: [String] = []
        if full, let l = leaving, l < journey.party.count {
            let d = journey.previewReplace(id, leaving: l)
            gain = d.gain; lose = d.lose
            out += farewell(id, leaving: journey.party[l])
        }
        for t in gain { out.append((text: "▲ " + t, color: screenGood)) }
        for t in lose { out.append((text: "▼ " + t, color: screenBad)) }
        return out.isEmpty ? [("시너지 변화 없음", screenPaper)] : out
    }

    /// What a 배웅 or a plain change does besides the synergies.
    private func farewell(_ id: String, leaving m: PartyMember) -> [(text: String, color: Color)] {
        let next = JourneyState.newcomer(id, after: m, since: journey.night + 1)
        if m.grown, let t = SkillBook.theme(m.id, front: true) {
            var out: [(text: String, color: Color)] = [
                ("선물 · \(t.giftName): 남은 여정 동안 " + t.giftText(journey.relics.contains("k_guestbook") ? 1.5 : 1), screenGold),
                ("▲ 소망을 이룬 채로 합류", screenGood)
            ]
            if let b = SkillBook.bonds[m.id] { out.append(("▼ 인연 · " + b.name, screenBad)) }
            return out
        }
        if let w = next.wish, w > 0 { return [("▲ 소망 절반을 이어받음 · \(Int(w))/\(Int(next.hopeGoal))에서 시작", screenGood)] }
        return []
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
    @State private var greeting: String?        // the newcomer's first words, beside the title
    @State private var box = DraftBox<[PartyMember]>([])
    @State private var from: Int?
    @State private var notice: String?
    @State private var history: [[PartyMember]] = []   // 되돌리기용 (저장 전까지만 유지)
    private var draft: [PartyMember] { box.shown }

    var body: some View {
        InnScaffold(title: "배치표", note: greeting, status: notice ?? hint, alert: notice != nil, backdrop: .board, bars: false, content: { bodyView }, left: {
            if let goBack { InnButton(title: backTitle) { if box.isDirty { save() }; goBack() } }
            else { InnButton(title: nextTitle) { if box.isDirty { save() }; leave() } }
        }, mid: {
            EmptyView()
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
            let newcomer = highlightId ?? (goBack == nil ? nil : journey.ids.filter { $0 != "innkeeper" }.randomElement())
            if greeting == nil, let l = newcomer.flatMap({ InnTalk.greeting($0) }) { greeting = innDisplayName(l.who) + "  “" + l.text + "”" }
            if highlightId != nil {
                flash = true
                DispatchQueue.main.asyncAfter(deadline: .now() + 1.8) { withAnimation { flash = false } }
            }
        }
    }

    private var hint: String {
        guard let f = from else { return "자리를 옮길 손님이나 루미에를 선택하세요." }
        return "\(BattleScene.specs[draft[f].id]?.name ?? "") · 교대할 칸을 선택하세요."
    }

    /// 막힌 이유를 알려 준다 (조용히 무시하지 않음).
    private func blockReason(_ a: Int, _ b: Int) -> String {
        if b >= draft.count { return "손님을 영입하면 빈 자리가 채워져요." }
        return "그 자리로는 옮길 수 없어요."
    }

    /// Everyone may stand anywhere (docs/31): the row only changes who is hit first and which side of Lumière fights.
    private func canMove(_ a: Int, to b: Int) -> Bool { a != b && a < draft.count && b < draft.count }

    private func tap(_ i: Int) {
        notice = nil
        guard let f = from else {
            if i < draft.count { from = i } else { notice = "손님을 영입하면 빈 자리가 채워져요." }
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
            let side = (g.size.width - 8) * 0.3
            HStack(spacing: 8) {
                column(slots: [2, 3], title: "뒷열", front: false)
                column(slots: [0, 1], title: "앞열", front: true)
                effectPanel.frame(width: side)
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
        return VStack(spacing: 6) {
            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 6) {
                    chipGroup("시너지", syn, bond: false)
                    Rectangle().fill(Color(hex: 0x684D43)).frame(height: 1)
                    chipGroup("인연", bond, bond: true)
                    if !effects.isEmpty { Text("누르고 있으면 효과가 보입니다.").font(.system(size: 11)).foregroundColor(screenPaper.opacity(0.8)) }
                }.frame(maxWidth: .infinity, alignment: .leading)
            }
            HStack(spacing: 6) {
                panelButton("손님 정보") { showGuests = true }
                panelButton("가진 것") { showOwned = true }
            }
        }
        .padding(8).background(RoundedRectangle(cornerRadius: 10).fill(screenPanel))
        .overlay(RoundedRectangle(cornerRadius: 10).strokeBorder(Color(hex: 0x684D43), lineWidth: 1).allowsHitTesting(false))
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
        Button { InnSound.play("tap", volume: 0.6); run() } label: {
            Text(title).font(.system(size: 12, weight: .bold)).lineLimit(1).minimumScaleFactor(0.8).frame(maxWidth: .infinity, minHeight: 44)
                .background(RoundedRectangle(cornerRadius: 7).fill(Color(hex: 0x392B24)))
                .overlay(RoundedRectangle(cornerRadius: 7).strokeBorder(Color(hex: 0x8F7056), lineWidth: 1))
        }.buttonStyle(.plain)
    }

    /// Synergies are brass rounded squares, bonds teal pills: told apart by shape and heading, not by colour alone.
    @ViewBuilder private func chipGroup(_ title: String, _ list: [JourneyState.ActiveEffect], bond: Bool) -> some View {
        let radius: CGFloat = bond ? 22 : 8
        Text(title).font(.system(size: 13, weight: .bold))
        if list.isEmpty { Text("적용되는 \(title)\(bond ? "이" : "가") 없어요.").font(.system(size: 12)).foregroundColor(screenPaper) }
        LazyVGrid(columns: [GridItem(.flexible(), spacing: 6), GridItem(.flexible())], spacing: 6) {
            ForEach(list) { e in
                Text(e.name).font(.system(size: 12, weight: .bold)).foregroundColor(Color(hex: bond ? 0xE1F1E7 : 0xF6DFBF))
                    .lineLimit(2).minimumScaleFactor(0.8).multilineTextAlignment(.center)
                    .padding(.horizontal, 5).frame(maxWidth: .infinity, minHeight: 44)
                    .background(RoundedRectangle(cornerRadius: radius).fill(Color(hex: bond ? 0x263831 : 0x392B24)))
                    .overlay(RoundedRectangle(cornerRadius: radius).strokeBorder(Color(hex: bond ? 0x7E9B91 : 0xAC8254), lineWidth: 1))
                    .gesture(DragGesture(minimumDistance: 0).onChanged { _ in pressed = e }.onEnded { _ in pressed = nil })
            }
        }
    }

    private func column(slots: [Int], title: String, front: Bool) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title).font(.system(size: 14, weight: .bold)).foregroundColor(Color(hex: 0xF2D5AE)).padding(.horizontal, 3)
            ForEach(slots, id: \.self) { s in cell(s) }
        }
        .padding(7).frame(maxWidth: .infinity)
        .background(RoundedRectangle(cornerRadius: 10).fill(Color(hex: front ? 0x33241B : 0x282122)))
        .overlay(RoundedRectangle(cornerRadius: 10).strokeBorder(Color(hex: front ? 0x8D6440 : 0x684D43), lineWidth: 1).allowsHitTesting(false))
    }

    /// Second line of a slot: the synergy, and for Lumière what this row makes her do.
    private func cellNote(_ m: PartyMember, front: Bool) -> String {
        let theme = SkillBook.themeNames(m.id, front: front)
        return m.id == "innkeeper" ? (front ? "열쇠 · " : "랜턴 · ") + theme : (InnCandidateInfo.role[m.id] ?? theme)
    }

    private func cell(_ s: Int) -> some View {
        let m: PartyMember? = s < draft.count ? draft[s] : nil
        let target = from.map { canMove($0, to: s) } ?? false
        let on = from == s, fresh = flash && m != nil && m?.id == highlightId
        let rim: UInt32 = on || fresh ? 0xF2C573 : (target ? 0xA9D7A8 : 0x705547)
        let shut = s >= journey.partyCap
        return Button { InnSound.play("tap", volume: 0.6); tap(s) } label: {
            HStack(spacing: 8) {
                if let m {
                    GuestIdleSprite(id: m.id, height: 62)
                        .background(EllipticalGradient(colors: [Color(hex: 0x624634), .clear], center: UnitPoint(x: 0.5, y: 0.88), startRadiusFraction: 0, endRadiusFraction: 0.68))
                } else { Text("◇").font(.system(size: 20)).foregroundColor(screenPaper).frame(width: 56) }
                VStack(alignment: .leading, spacing: 3) {
                    Text(m.map { BattleScene.specs[$0.id]?.name ?? $0.id } ?? (shut ? "닫힌 자리" : "빈 자리")).font(.system(size: 15, weight: .bold)).lineLimit(1)
                    if let m {
                        if on { Text("✓ 선택됨").font(.system(size: 12, weight: .bold)).foregroundColor(InnInk.picked) }
                        else if target { Text("↔ 교대 가능").font(.system(size: 12, weight: .bold)).foregroundColor(screenGood) }
                        else { Text(cellNote(m, front: s < 2)).font(.system(size: 12)).foregroundColor(screenPaper).lineLimit(1).minimumScaleFactor(0.7) }
                        hpBar(m.hpFrac)
                        if let wish = JourneyState.wishNote(m) {
                            WishBar(member: m).frame(maxWidth: 98)
                            Text(wish).font(.system(size: 11, weight: m.grown ? .bold : .regular)).foregroundColor(m.grown ? screenGold : screenPaper).lineLimit(1).minimumScaleFactor(0.7)
                        }
                    } else if !shut {
                        Text("손님 영입 시 채워짐").font(.system(size: 12)).foregroundColor(screenPaper)
                    }
                }
            }
            .padding(6).frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
            .background(RoundedRectangle(cornerRadius: 7).fill(Color(hex: on || fresh ? 0x3B2919 : (target ? 0x212B22 : 0x191515))))
            .overlay(RoundedRectangle(cornerRadius: 7).strokeBorder(Color(hex: rim), style: StrokeStyle(lineWidth: on || fresh || target ? 2 : 1, dash: m == nil ? [4, 3] : [])))
            .contentShape(Rectangle())
        }.buttonStyle(.plain)
    }

    private func hpBar(_ share: CGFloat) -> some View {
        ZStack(alignment: .leading) {
            Capsule().fill(Color(hex: 0x57443A))
            Capsule().fill(Color(hex: 0xA6C69A)).frame(width: 98 * min(1, max(0, share)))
        }
        .frame(width: 98, height: 4).accessibilityLabel("체력 \(Int((share * 100).rounded()))%")
    }
}

/// Lobel's portrait window: round on top, straight below.
private struct ArchShape: Shape {
    func path(in r: CGRect) -> Path {
        let bend = r.width * 0.5
        var p = Path()
        p.move(to: CGPoint(x: r.minX, y: r.maxY))
        p.addLine(to: CGPoint(x: r.minX, y: r.minY + bend))
        p.addArc(center: CGPoint(x: r.midX, y: r.minY + bend), radius: bend, startAngle: .degrees(180), endAngle: .degrees(0), clockwise: false)
        p.addLine(to: CGPoint(x: r.maxX, y: r.maxY))
        p.closeSubpath()
        return p
    }
}

// MARK: shop (Lobel the rabbit + product cards) — docs/lobel-shop/HANDOFF.md
struct InnShopScreen: View {
    @ObservedObject var journey: JourneyState
    let leave: () -> Void
    @State private var line = InnVoice.lobelHello.randomElement()!
    @State private var shelf: [String] = []     // 진입 시 진열 순서 고정. 구매한 칸은 "품절"로 남겨 뒤 상품이 앞당겨지지 않게 한다.
    @State private var selected: String?        // 셀 탭 = 미리보기, 하단 버튼 = 확정
    @State private var result: String?
    @ScaledMetric(relativeTo: .body) private var k: CGFloat = 1   // 큰 글자 설정(Dynamic Type) 배율 — HANDOFF 160% 기준

    /// 수치+조사(예: 20%를)가 줄바꿈으로 갈라지지 않게 묶는다.
    private func glue(_ s: String) -> String {
        s.replacingOccurrences(of: "([0-9]+[%G]?)(?=[가-힣])", with: "$1\u{2060}", options: .regularExpression)
    }

    var body: some View {
        InnScaffold(title: "로벨의 가판", note: journey.relics.contains("k_ledger") ? "두꺼운 장부 할인 15%" : nil, badge: "보유 \(journey.gold)G", content: {
            GeometryReader { geo in
                let usable = geo.size.width - 8
                let panelW = usable * 0.2
                let room = usable - panelW
                let many = shelf.count > 4
                let cellW = max(115, many ? (room - 8 * 4) / 4.35 : (room - 8 * 3) / 4)      // more than four: the next one peeks in at the edge
                HStack(spacing: 8) {
                    VStack(spacing: 8) {
                        Spacer(minLength: 0)
                        Image("lobel_shop_portrait").resizable().scaledToFit()
                            .clipShape(ArchShape()).overlay(ArchShape().stroke(Color(hex: 0x9B6F49), lineWidth: 1.5))
                            .frame(maxWidth: k > 1.3 ? 74 : 100).accessibilityHidden(true)
                        Text("로벨").font(.system(size: 15 * k, weight: .bold)).foregroundColor(Color(hex: 0xF6D29B))
                        Text(line).font(.system(size: 13 * k)).foregroundColor(Color(hex: 0xF0DDCA)).multilineTextAlignment(.center).fixedSize(horizontal: false, vertical: true)
                        Spacer(minLength: 0)
                    }
                    .padding(10).frame(width: panelW).frame(maxHeight: .infinity)
                    .background(RoundedRectangle(cornerRadius: 8).fill(Color(hex: 0x211824).opacity(0.95)))
                    .overlay(RoundedRectangle(cornerRadius: 8).strokeBorder(Color(hex: 0x74513F), lineWidth: 1))
                    if shelf.isEmpty {
                        Text("다 팔렸어요. 이제 귀밖에 안 남았는데, 귀는 안 팔아요.").font(.system(size: 14 * k)).foregroundColor(screenPaper).frame(maxWidth: .infinity)
                    } else {
                        ScrollView(.vertical, showsIndicators: false) {      // 큰 글자에서는 본문만 스크롤, 상·하단 바는 고정
                            ScrollView(.horizontal, showsIndicators: false) {
                                HStack(spacing: 8) { ForEach(shelf, id: \.self) { id in
                                    if journey.stock.contains(id) { productCell(id, width: cellW) } else { soldCell(width: cellW) }
                                } }.frame(minHeight: geo.size.height)
                            }
                        }
                        .overlay(alignment: .trailing) {
                            if many { LinearGradient(colors: [.clear, Color(hex: 0x1E151D).opacity(0.75)], startPoint: .leading, endPoint: .trailing).frame(width: 18).allowsHitTesting(false) }
                        }
                    }
                }
            }
        }, left: {
            InnButton(title: "다음 밤", action: { line = "문 조심해요. 닫을 때 말고 열 때요."; leave() })
        }, mid: {
            Text(result ?? previewText).font(.system(size: 13 * k)).foregroundColor(Color(hex: 0xF3DECA)).lineLimit(2).multilineTextAlignment(.center)
        }, right: {
            if let id = selected, journey.stock.contains(id) {
                InnButton(title: "\(journey.price(id))G에 구매", kind: .primary, enabled: canBuy(id), sound: nil) { buy(id) }
            } else { InnButton(title: "구매", kind: .primary, enabled: false) {} }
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
        guard let id = selected, journey.stock.contains(id) else { return shelf.count > 4 ? "상품 \(shelf.count)개 · 옆으로 넘겨 볼 수 있어요." : "상품을 눌러 확인하세요." }
        return "\(name(id)) · 구매 후 \(journey.gold - journey.price(id))G"
    }
    private func buy(_ id: String) {
        guard canBuy(id) else { return }
        let n = name(id)
        journey.buy(id); InnSound.play("buy", volume: 0.8)
        selected = nil; result = "\(n) 구매 완료"; line = InnVoice.lobelThanks.randomElement()!
    }
    private func soldCell(width: CGFloat) -> some View {
        VStack(spacing: 6) {
            Image("lobel_shop_sold").resizable().scaledToFit().frame(width: 62)
            Text("품절").font(.system(size: 13 * k, weight: .bold)).foregroundColor(Color(hex: 0xF6DFCB))
        }
        .frame(width: width).frame(maxHeight: .infinity)
        .modifier(OfferFrame(fill: goods))
        .accessibilityElement(children: .combine)
    }
    private let goods = [Color(hex: 0x34242D), Color(hex: 0x211823)]

    private func productCell(_ id: String, width: CGFloat) -> some View {
        let c = ShopData.card(id), r = ShopData.relic(id)
        let gid = id.hasPrefix("g_") ? String(id.dropFirst(2)) : nil
        let text = id == "heal" ? "전원 체력 40% 회복" : (id == "heal_big" ? "전원 체력 80% 회복" : (gid != nil ? ((InnCandidateInfo.role[gid!] ?? "") + "\n" + InnCandidateInfo.skill(gid!)) : (c?.text ?? r?.text ?? "")))
        let kind = gid != nil ? "손님" : (c != nil ? (c!.grade.name + " 카드") : (r != nil ? "소품" : "회복"))
        let full = isFull(id), price = journey.price(id), list = journey.listPrice(id), ok = canBuy(id), sel = selected == id
        return Button { selected = id; result = nil; InnSound.play(ok ? "card" : "nope", volume: 0.6) } label: {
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
            .padding(.horizontal, 8).padding(.vertical, 6)
            .frame(width: width).frame(maxHeight: .infinity)
            .modifier(OfferFrame(selected: sel, fill: goods))
            .contentShape(Rectangle())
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
    @State private var relicDetail: String?
    @State private var detailId: String?

    var body: some View {
        if step == 0 {
            InnScaffold(title: "함께할 손님", kicker: "첫 번째 밤", badge: "\(journey.startGuests)/\(JourneyState.maxStartGuests)명", backdrop: .room, content: {
                guestStep
            }, left: {
                InnButton(title: "타이틀로", action: back)
            }, mid: {
                Text(guestStatus).font(.system(size: 13)).foregroundColor(screenPaper).multilineTextAlignment(.center).lineLimit(2).minimumScaleFactor(0.8)
            }, right: {
                InnButton(title: "다음", kind: .primary, enabled: journey.startGuests == JourneyState.maxStartGuests) { step = journey.startRelics.isEmpty ? 2 : 1 }
            })
            .overlay { if let d = detailId { InnCandidateDetail(id: d) { detailId = nil } } }
        } else if step == 2 {
            InnLineupScreen(journey: journey, leave: start, nextTitle: "문을 연다",
                            goBack: { step = journey.startRelics.isEmpty ? 0 : 1 }, backTitle: journey.startRelics.isEmpty ? "← 손님" : "← 소품")
        } else {
            relicScreen
        }
    }

    private var guestStatus: String {
        let left = JourneyState.maxStartGuests - journey.startGuests
        return left > 0 ? "루미에와 함께할 손님을 \(left)명 \(journey.startGuests == 0 ? "" : "더 ")골라 주세요." : "이대로 첫 밤을 준비할까요?"
    }

    // MARK: step 0
    private var guestStep: some View {
        GeometryReader { g in
            let n = CGFloat(max(3, journey.visitors.count))
            let cardW = (g.size.width - 8 * (n - 1)) / n
            VStack(spacing: 8) {
                HStack(spacing: 8) {
                    ForEach(journey.visitors, id: \.self) { id in guestCard(id, width: cardW, height: max(0, g.size.height - 50)) }
                }.frame(maxWidth: .infinity)
                synergyInfo.frame(height: 42)
            }
        }
    }

    private func guestCard(_ id: String, width: CGFloat, height: CGFloat) -> some View {
        let on = journey.ids.contains(id)
        let locked = !on && journey.startGuests >= JourneyState.maxStartGuests
        return InnCandidateCard(id: id, width: width, height: height, on: on, locked: locked,
                                onTap: { InnSound.play("card", volume: 0.6); journey.toggleStart(id) }, onDetail: { detailId = id })
    }

    /// Synergies of the party chosen so far. Lumière starts in the front row (방벽, 온기); in the back row she counts as 불씨 and 발걸음.
    private var synergyInfo: some View {
        let list = JourneyState.synergyProgress(for: journey.ids)
        let lit = list.first { $0.lit }
        return VStack(spacing: 3) {
            Text("시너지  " + list.map { $0.label }.joined(separator: "   ") + "   (루미에: 앞열 방벽·온기, 뒷열 불씨·발걸음)")
                .font(.system(size: 12, weight: .bold)).foregroundColor(screenPaper).lineLimit(1).minimumScaleFactor(0.8)
            if let lit { Text("▲ \(lit.name) 켜짐 · \(lit.theme.text(count: lit.have))").font(.system(size: 12)).foregroundColor(screenGood).lineLimit(1).minimumScaleFactor(0.7) }
            else { Text("같은 시너지 손님이 2명이면 켜지고, 3명이면 더 강해집니다.").font(.system(size: 12)).foregroundColor(screenPaper) }
        }
        .padding(.horizontal, 10).frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(RoundedRectangle(cornerRadius: 7).fill(screenPanel.opacity(0.85)))
        .overlay(RoundedRectangle(cornerRadius: 7).strokeBorder(Color(hex: 0x684D43), lineWidth: 1))
    }

    // MARK: step 1 — docs/selection-preview/rewards.html 구조 (RewardScreen과 같은 배경·틀)
    private var pickedRelic: String? { journey.startRelics.first { journey.relics.contains($0) } }

    private var relicScreen: some View {
        InnScaffold(title: "소품 선택", kicker: "첫 번째 밤 · 출발 준비", badge: "보유 \(journey.gold)G", content: {
            relicStrip
        }, left: {
            InnButton(title: "← 손님", action: { step = 0 })
            if MetaProgress.load().maxLevel > 0 {
                InnButton(title: "−") { journey.setLevel(journey.level - 1) }
                Text(journey.level == 0 ? "보통의 밤" : "더 긴 밤 \(journey.level)단계").font(.system(size: 12, weight: .bold)).lineLimit(1).minimumScaleFactor(0.8)
                levelUpButton
            }
        }, mid: {
            Text(relicStatus).font(.system(size: 13)).foregroundColor(screenPaper).multilineTextAlignment(.center).lineLimit(2).minimumScaleFactor(0.8)
        }, right: {
            InnButton(title: pickedRelic.flatMap { ShopData.relic($0)?.name }.map { "\($0) 장착" } ?? "배치하기", kind: .primary,
                      enabled: journey.startGuests == JourneyState.maxStartGuests && journey.startChoiceDone) { step = 2 }
        })
        .overlay { if let id = relicDetail { OfferDetail(id: id) { relicDetail = nil } } }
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
                let w = n > 3 ? g.size.width * 0.29 : (g.size.width - 16) / 3
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(journey.startRelics, id: \.self) { id in
                            OfferCard(id: id, height: g.size.height, selected: journey.relics.contains(id), dimmed: pickedRelic != nil && !journey.relics.contains(id),
                                      onTap: { InnSound.play("card", volume: 0.6); journey.toggleStartRelic(id) }, onDetail: { relicDetail = id })
                                .frame(width: max(0, w), height: g.size.height)
                        }
                    }
                }
            }
        }
    }
}


// MARK: 공용 후보 카드 (영입·첫밤 손님 고르기)
struct InnCandidateCard: View {
    let id: String
    let width: CGFloat
    let height: CGFloat
    let on: Bool
    let locked: Bool
    let onTap: () -> Void
    let onDetail: () -> Void

    var body: some View {
        let stage = max(50, height - 106)          // 106 = three lines of text, the detail row and the gaps
        VStack(spacing: 0) {
            Button(action: onTap) {
                VStack(spacing: 3) {
                    GuestIdleSprite(id: id, height: min(stage - 6, 150)).padding(.bottom, 4)
                        .frame(maxWidth: .infinity).frame(height: stage, alignment: .bottom)
                        .background(EllipticalGradient(colors: [Color(hex: 0xCB9A59).opacity(0.4), .clear], center: UnitPoint(x: 0.5, y: 0.94), startRadiusFraction: 0, endRadiusFraction: 0.4))
                        .background(RoundedRectangle(cornerRadius: 5).fill(EllipticalGradient(colors: [Color(hex: 0x614637), Color(hex: 0x231C25)], center: UnitPoint(x: 0.5, y: 0.65), startRadiusFraction: 0, endRadiusFraction: 0.62)))
                    Text((on ? "✓ " : "") + innDisplayName(id)).font(.system(size: 16, weight: .bold)).foregroundColor(on ? screenGold : InnInk.cream).lineLimit(1)
                    Text(InnCandidateInfo.role[id] ?? "").font(.system(size: 12)).foregroundColor(Color(hex: 0xEBC6A2)).lineLimit(1).minimumScaleFactor(0.8)
                    Text("스킬 · " + InnCandidateInfo.skill(id)).font(.system(size: 12)).foregroundColor(Color(hex: 0xF0DBC2)).lineLimit(1).minimumScaleFactor(0.8)
                }
                .padding([.horizontal, .top], 5)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
                .contentShape(Rectangle())
            }.buttonStyle(.plain).disabled(locked)
            Rectangle().fill(Color(hex: 0x6B4B44)).frame(height: 1).padding(.horizontal, 7)
            Button(action: onDetail) {
                Text("상세 ↗").font(.system(size: 13)).foregroundColor(screenPaper).frame(maxWidth: .infinity, minHeight: 40).contentShape(Rectangle())
            }.buttonStyle(.plain).accessibilityLabel("\(innDisplayName(id)) 상세 보기")
        }
        .frame(width: max(0, width), height: max(0, height))
        .modifier(OfferFrame(selected: on))
        .opacity(locked ? 0.55 : 1)
    }
}

/// Framed note over a dimmed screen. Closes with the button or a tap outside.
struct InnNote<Lines: View>: View {
    let title: String
    let close: () -> Void
    @ViewBuilder var lines: () -> Lines
    var body: some View {
        ZStack {
            Color.black.opacity(0.6).ignoresSafeArea().onTapGesture(perform: close)
            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    Text(title).font(.system(size: 18, weight: .heavy))
                    Spacer()
                    InnButton(title: "닫기", action: close)
                }
                ViewThatFits(in: .vertical) {
                    VStack(alignment: .leading, spacing: 6) { lines() }
                    ScrollView { VStack(alignment: .leading, spacing: 6) { lines() } }
                }
            }
            .foregroundColor(InnInk.cream)
            .padding(14).frame(maxWidth: 440)
            .background(RoundedRectangle(cornerRadius: 10).fill(Color(hex: 0x2B2026)))
            .overlay(RoundedRectangle(cornerRadius: 10).strokeBorder(Color(hex: 0xA77D57), lineWidth: 1).allowsHitTesting(false))
            .padding(16)
        }
    }
}

struct InnCandidateDetail: View {
    let id: String
    var since = 1        // first night the guest would fight in
    let close: () -> Void
    var body: some View {
        InnNote(title: innDisplayName(id), close: close) {
            if let r = InnCandidateInfo.role[id] { Text(r).font(.system(size: 13)).foregroundColor(screenPaper) }
            if let s = SkillBook.skill(id, front: true) {
                Text("스킬 · \(s.name) (마나 \(Int(s.mana)))").font(.system(size: 14, weight: .bold)).foregroundColor(screenGold)
                Text(s.text).font(.system(size: 13)).fixedSize(horizontal: false, vertical: true)
            }
            if let t = SkillBook.theme(id, front: true) {
                Text("시너지 " + t.name + " · 2명: " + t.textTwo).font(.system(size: 13)).fixedSize(horizontal: false, vertical: true)
            }
            BondLine(member: PartyMember(id: id, hpFrac: 1, since: since), showProgress: false)
        }
    }
}

func innDisplayName(_ id: String) -> String { BattleScene.specs[id]?.name ?? id }
