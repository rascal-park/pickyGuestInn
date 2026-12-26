import SwiftUI

/// Full-screen night-break screens (docs/inn-flow-preview/LAYOUT.md(옛 시안, git cc11251)): recruit and lineup.
/// Each is its own screen with a top bar, a body and a bottom bar. Selection is local; only the confirm button changes the run.

/// Master palette inks matching UI 시트 1~4 (night navy #1A1426/#2B2136 + oak #8E6444 + cream gold #F2CC99).
enum InnInk {
    static let cream = InfoInk.paper
    static let rim = InfoInk.line
    static let picked = InfoInk.gold
}

/// Full-screen background: the inn at night, the rooms of art-src/monster-75/maps, dimmed so that the words in front stay readable. It hangs on a plain colour as an overlay,
/// so a picture wider than the screen can never push the content under the camera hole.
struct InnBackdrop: View {
    enum Kind: String { case room = "bg_room", counter = "bg_shop", board = "bg_board", attic = "bg_attic" }
    var kind: Kind = .counter
    var body: some View {
        Color(hex: 0x120A12)
            .overlay {
                if let art = PixelArt.cgImage(kind.rawValue) { Image(decorative: art, scale: 1).interpolation(.none).resizable().scaledToFill() }
            }
            .overlay { Color(hex: 0x120A12).opacity(kind == .board ? 0.62 : 0.5) }
            .clipped().ignoresSafeArea().accessibilityHidden(true)
    }
}

/// The wooden card shared by guests, cards, relics and goods. `skin` is the rim: wood, green, blue, epic, pink, violet, curse, relic.
struct OfferFrame: ViewModifier {
    var selected = false
    var skin = "wood"
    func body(content: Content) -> some View { content.padding(.top, 5).background(Skin("ui_card_" + (selected ? "on" : skin))) }      // the UI 시트 3 rim is 12 pt: the kind label sits under it
}

/// Top and bottom bars: UI 시트 1 framed night-oak plank running under the screen edges.
struct SkinBar: View {
    var body: some View {
        Skin("ui_panel", inset: 18).ignoresSafeArea(edges: .horizontal).accessibilityHidden(true)
    }
}

/// Small framed value at the right end of the top bar.
struct InnBadge: View {
    let text: String
    var body: some View {
        HStack(spacing: 4) {
            if text.contains("G") { KitGlyph(name: "kit_icon_gold") }
            Text(text).font(InnFont.ui(14, bold: true)).foregroundColor(InfoInk.gold).lineLimit(1)
        }
        .padding(.horizontal, 17).padding(.vertical, 8)
        .background(Skin("ui_tag", inset: 12, mode: .stretch))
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

    private var rule: some View { Rectangle().fill(bars ? InnInk.rim : .clear).frame(height: 1).ignoresSafeArea(edges: .horizontal) }

    var body: some View {
        ZStack {
            InnBackdrop(kind: backdrop)
            VStack(spacing: 0) {
                HStack(spacing: 10) {
                    VStack(alignment: .leading, spacing: 1) {
                        HStack(alignment: .firstTextBaseline, spacing: 8) {      // side by side: two lines ran into the rim of the bar
                            Text(title).font(InnFont.ui(19, bold: true))
                            if let kicker { Text(kicker).font(InnFont.ui(12)).foregroundColor(InfoInk.soft) }
                        }.lineLimit(1).fixedSize()
                        if let status { Text(status).font(InnFont.ui(13, bold: alert)).foregroundColor(alert ? InfoInk.gold : InfoInk.soft).lineLimit(1).minimumScaleFactor(0.8) }
                    }
                    if let note { Text(note).font(InnFont.ui(13)).foregroundColor(Color(hex: 0xF0C381)).lineLimit(2).minimumScaleFactor(0.8) }
                    Spacer(minLength: 8)
                    if let badge { InnBadge(text: badge) }
                }
                .padding(.horizontal, bars ? 24 : 14).frame(height: 48)
                .background { if bars { SkinBar() } }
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
                .background { if bars { SkinBar() } }
            }
            .foregroundColor(InnInk.cream)
        }
    }
}

struct InnButton: View {
    let title: String
    var kind: SkinButtonStyle.Kind = .normal
    var enabled = true
    /// nil when the action itself makes the sound.
    var sound: String? = "tap"
    var wide = false
    let action: () -> Void
    var body: some View {
        Button { if let sound { InnSound.play(sound, volume: 0.6) }; action() } label: {
            Text(title).font(InnFont.ui(14, bold: true)).lineLimit(wide ? 2 : 1).minimumScaleFactor(0.75).multilineTextAlignment(.center)
            .padding(.horizontal, 14)
            .frame(minWidth: 72, maxWidth: wide ? .infinity : nil, minHeight: 44)
        }
        .buttonStyle(SkinButtonStyle(kind: kind)).disabled(!enabled)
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
    @State private var detailId: String?

    private var full: Bool { journey.party.count >= journey.partyCap }
    private var cands: [String] { journey.visitors }

    var body: some View {
        InnScaffold(title: "손님 영입", kicker: "여관 방명록", badge: "손님 \(max(0, journey.party.count - 1))/\(journey.partyCap - 1)", backdrop: .room, content: { bodyView }, left: {
            InnButton(title: leaveTitle, action: leave)
        }, mid: {
            Text(statusText).font(InnFont.ui(13)).foregroundColor(InfoInk.soft).multilineTextAlignment(.center).lineLimit(2).minimumScaleFactor(0.8)
        }, right: {
            InnButton(title: confirmTitle, kind: .primary, enabled: canConfirm, sound: nil, action: confirm)
        })
        .onChange(of: picked) { p in leaving = nil; if p != nil { InnSound.play("card", volume: 0.6) } }
        .overlay { if let d = detailId { InnCandidateDetail(id: d, since: journey.night + 1, party: journey.party.map { $0.id }) { detailId = nil } } }
        .onAppear {                    // screen captures only
            if TestMode.shotPanel == "detail" { detailId = journey.visitors.first }
            if TestMode.shotPanel == "picked" { picked = journey.visitors.first; DispatchQueue.main.async { if full { leaving = 1 } } }
        }
    }

    private var canConfirm: Bool { picked != nil && (!full || leaving != nil) }
    private func displayName(_ id: String) -> String { innDisplayName(id) }
    private var leavingName: String? {
        guard let i = leaving, i < journey.party.count else { return nil }
        return displayName(journey.party[i].id)
    }
    /// 만석이면 버튼에 나갈 손님 이름을 보여 줘서 잘못된 교체를 막는다 (옛 docs/30 C-25(git cc11251)).
    private var confirmTitle: String {
        guard full else { return "영입하기" }
        return sendsOff ? "배웅하기" : "교체하기"
    }
    /// The chosen guest's 소원 came true: they leave a gift behind (docs/game/04 §4).
    private var sendsOff: Bool { leaving.map { $0 < journey.party.count && journey.party[$0].grown } ?? false }
    private var statusText: String {
        guard let p = picked else { return cands.isEmpty ? "더 찾아온 손님이 없습니다." : "함께할 손님을 골라 주세요." }
        if full && leaving == nil { return "떠날 손님을 골라 주세요." }
        if sendsOff, let n = leavingName { return "\(josa(n, "을", "를")) 배웅하고 \(josa(displayName(p), "을", "를")) 맞이합니다." }
        if full, let n = leavingName { return "\(n) 대신 \(josa(displayName(p), "이", "가")) 합류합니다." }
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
            let strip: CGFloat = picked == nil ? 0 : (full ? 94 : 44)
            VStack(spacing: 8) {
                if cands.isEmpty {
                    Text("더 찾아온 손님이 없습니다.").font(InnFont.ui(14)).foregroundColor(InfoInk.soft).frame(maxWidth: .infinity, maxHeight: .infinity)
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
                        changeRow(id).frame(maxWidth: .infinity, maxHeight: .infinity)
                    }.frame(height: strip)
                }
            }
        }
    }

    /// Who leaves: each name with its 작은 소원 or 소원, so that a nearly fulfilled guest is not sent away by accident.
    private var replacementRow: some View {
        HStack(spacing: 6) {
            Text("떠날 손님").font(InnFont.ui(13, bold: true)).foregroundColor(Color(hex: 0xF1D6B8)).fixedSize()
            ForEach(Array(journey.party.enumerated()), id: \.offset) { i, m in
                if m.id != "innkeeper" {
                    let on = leaving == i
                    Button { leaving = on ? nil : i; InnSound.play("tap", volume: 0.6) } label: {
                        VStack(spacing: 1) {
                            Text((on ? "✓ " : "") + displayName(m.id)).font(InnFont.ui(13, bold: true)).foregroundColor(on ? InfoInk.gold : InnInk.cream)
                            Text(JourneyState.wishNote(m) ?? "").font(InnFont.ui(11)).foregroundColor(m.grown ? InfoInk.gold : InfoInk.soft).lineLimit(1).minimumScaleFactor(0.7)
                        }
                        .padding(.horizontal, 6).frame(maxWidth: .infinity, minHeight: 46)
                        .background(KitBox(rim: on ? InfoInk.gold : nil, fill: on ? Color(hex: 0x5A3B22) : nil)).contentShape(Rectangle())
                    }.buttonStyle(.plain)
                }
            }
        }
    }

    /// What joins, what is lost, what the leaving guest gives: one box per change.
    @ViewBuilder private func changeRow(_ id: String) -> some View {
        if full && leaving == nil {
            Text("떠날 손님을 고르면 변화가 보입니다. 소원을 이룬 손님은 배웅하면 선물을 남깁니다.").font(InnFont.ui(12)).foregroundColor(InfoInk.soft).lineLimit(2)
        } else {
            let out = leaving.flatMap { full && $0 < journey.party.count ? $0 : nil }
            HStack(spacing: 6) {
                if let out { farewell(id, leaving: journey.party[out]) }
                ForEach(journey.synergyChanges(id, leaving: out), id: \.theme) { synergyChip($0.theme, $0.from, $0.to) }
            }
        }
    }

    /// From the second member on each one switches something on; a first member only starts the group.
    private func synergyChip(_ t: InnTheme, _ from: Int, _ to: Int) -> some View {
        let icon = "synergy_\(t.rawValue)_\(to >= 3 ? 3 : (to == 2 ? 2 : 0))"
        if to > from {
            return ChangeChip(tone: to >= 2 ? .good : .plain, title: "\(t.name) \(to)명", detail: to >= 2 ? t.short(to) : "1명 더 모이면 켜짐", icon: icon)
        }
        return ChangeChip(tone: from >= 2 ? .bad : .plain, title: "\(t.name) \(from) → \(to)명", detail: from >= 2 ? t.short(from) : "", icon: icon)
    }

    /// What a 배웅 or a plain change does besides the synergies.
    @ViewBuilder private func farewell(_ id: String, leaving m: PartyMember) -> some View {
        let next = JourneyState.newcomer(id, after: m, since: journey.night + 1)
        if m.grown, let t = SkillBook.theme(m.id, front: true) {
            ChangeChip(tone: .gift, title: "선물 · " + t.giftName, detail: t.giftText(journey.relics.contains("k_guestbook") ? 1.5 : 1), icon: "synergy_\(t.rawValue)_3")
            ChangeChip(tone: .good, title: "작은 소원 이룬 채 합류", detail: "스킬 +30%")
            if let b = SkillBook.bonds[m.id] { ChangeChip(tone: .bad, title: "인연 사라짐", detail: b.name, icon: "kit_icon_bond") }
        } else if let w = next.wish, w > 0 {
            ChangeChip(tone: .good, title: "작은 소원 절반 이어받음", detail: "\(Int(w)) / \(Int(next.hopeGoal))에서 시작")
        }
    }
}

/// 손님의 역할을 한마디로. 시너지는 ThemeTags, 스킬은 SkillBook 표를 그대로 보여 준다.
enum InnCandidateInfo {
    static let role: [String: String] = [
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
        InnScaffold(title: "배치표", note: greeting, status: notice ?? hint, alert: notice != nil, backdrop: .board, bars: false, content: { bodyView.tutorialTarget(.placement) }, left: {
            if let goBack { InnButton(title: backTitle.replacingOccurrences(of: "← ", with: "◀ ")) { if box.isDirty { save() }; goBack() } }
            else { InnButton(title: nextTitle) { if box.isDirty { save() }; leave() } }
        }, mid: {
            EmptyView()
        }, right: {
            HStack(spacing: 8) {
                InnButton(title: "되돌리기", enabled: !history.isEmpty) { undo() }
                if goBack == nil { InnButton(title: "배치 저장", kind: .primary, enabled: box.isDirty) { save() } }
                else { InnButton(title: nextTitle, kind: .primary) { if box.isDirty { save() }; leave() } }
            }
            .tutorialTarget(.placement)       // 되돌리기 and 문을 연다 (the 2x2 board is lit as well)
        })
        .overlay { if showOwned { OwnedItemsPanel(journey: journey) { showOwned = false } } }
        .overlay { if showGuests { GuestBoard(party: draft, close: { showGuests = false }) } }
        .onAppear {
            if TestMode.shotPanel == "guests" { showGuests = true }
            box = DraftBox(journey.party); history = []
            let newcomer = highlightId ?? (goBack == nil ? nil : journey.ids.filter { $0 != "innkeeper" }.randomElement())
            if let f = journey.farewellLine { greeting = innDisplayName(f.who) + "  “" + f.text + "”"; journey.farewellLine = nil }      // 배웅: the one who left speaks first
                        if greeting == nil, let l = newcomer.flatMap({ InnTalk.greeting($0) }) { greeting = innDisplayName(l.who) + "  “" + l.text + "”" }
            if highlightId != nil {
                flash = true
                DispatchQueue.main.asyncAfter(deadline: .now() + 1.8) { withAnimation { flash = false } }
            }
        }
    }

    private var hint: String {
        guard let f = from, let m = draft.index(seat: f) else { return "자리를 옮길 손님이나 루미에를 선택하세요." }
        return "\(BattleScene.specs[draft[m].id]?.name ?? "") · 옮길 칸을 선택하세요."
    }

    /// Everyone may stand anywhere (docs/game/03): the row only changes who is hit first and which side of Lumière fights.
    /// Seats 0, 1 are the front row, 2, 3 the back row. An empty seat can be taken, and the front row may stay empty.
    private func canMove(_ a: Int, to b: Int) -> Bool { a != b }

    private func tap(_ i: Int) {
        notice = nil
        guard let f = from else {
            if draft.index(seat: i) != nil { from = i } else { notice = "옮길 손님을 먼저 고른 뒤 빈 자리를 누르세요." }
            return
        }
        if f == i { from = nil; return }              // 같은 칸을 다시 탭하면 선택 해제
        history.append(box.shown)
        box.edit { $0.move(from: f, to: i) }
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

    // 시너지와 인연을 한 줄 효과와 함께 항상 보여 준다. 시너지를 누르면 2명부터 5명까지 효과 전체가 뜨고, 다시 누르면 닫힌다.
    @State private var pressed: InnTheme?
    @State private var showOwned = false
    @State private var showGuests = false

    private var effectPanel: some View {
        let syn = JourneyState.synergyProgress(for: draft.map { $0.id }, cards: journey.ruleCards), bonds = draft.filter { $0.grown }
        return VStack(spacing: 6) {
            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 6) {
                    keeperPicker
                    heading("시너지", syn.isEmpty ? "" : "누르면 자세히")
                    ForEach(syn) { s in
                        SynergyLine(syn: s).contentShape(Rectangle()).onTapGesture { InnSound.play("tap", volume: 0.6); pressed = pressed == s.theme ? nil : s.theme }.accessibilityAddTraits(.isButton)
                    }
                    Rectangle().fill(Color(hex: 0x684D43)).frame(height: 1)
                    heading("인연", "")
                    if bonds.isEmpty { Text("소원을 이룬 손님의 인연이 여기에 켜집니다.").font(InnFont.ui(12)).foregroundColor(InfoInk.dim).fixedSize(horizontal: false, vertical: true) }
                    ForEach(Array(bonds.enumerated()), id: \.offset) { _, m in bondLine(m) }
                }.padding(.bottom, 12).frame(maxWidth: .infinity, alignment: .leading)
            }.fadesBelow()
            HStack(spacing: 6) {
                panelButton("손님 정보") { showGuests = true }
                panelButton("가진 것") { showOwned = true }
            }
        }
        .padding(12).modifier(OfferFrame())
        .overlay(alignment: .topLeading) {
            if let s = syn.first(where: { $0.theme == pressed }) {
                SynergyBox(theme: s.theme, have: s.have).frame(width: 230).shadow(color: .black, radius: 6)
                .contentShape(Rectangle()).onTapGesture { pressed = nil }
                .offset(x: -238, y: 0)         // 줄 왼쪽(손가락 바깥)에 띄운다
            }
        }
    }

    /// Lumière's two synergies for the coming night. A tap on the button turns one of them at random, once a night.
    private var keeperPicker: some View {
        let front = draft.firstIndex { $0.id == "innkeeper" }.map { draft.seats[$0] < 2 } ?? true, on = SkillBook.themes("innkeeper", front: front)
        return VStack(alignment: .leading, spacing: 5) {
            heading("루미에의 시너지", journey.keeperNote)
            HStack(spacing: 4) {
                ForEach(InnTheme.allCases, id: \.self) { t in
                    let lit = on.contains(t)
                    VStack(spacing: 1) {
                        PixelIcon(name: "synergy_\(t.rawValue)_\(lit ? 2 : 0)", size: 22)
                        Text(t.name).font(InnFont.ui(11, bold: lit)).foregroundColor(lit ? InfoInk.gold : InfoInk.dim).lineLimit(1).minimumScaleFactor(0.8)
                    }
                    .frame(maxWidth: .infinity, minHeight: 40)
                    .background(KitBox(rim: lit ? InfoInk.gold : nil, fill: lit ? Color(hex: 0x5A3B22) : nil))
                    .accessibilityElement(children: .ignore).accessibilityLabel(t.name + (lit ? ", 루미에가 맡음" : ""))
                }
            }
            if journey.canTurnKeeper {
                Button { InnSound.play("card", volume: 0.6); withAnimation(.easeOut(duration: 0.2)) { journey.turnKeeper() } } label: {
                    Text("하나를 무작위로 바꾸기").font(InnFont.ui(12, bold: true)).lineLimit(1).minimumScaleFactor(0.8).frame(maxWidth: .infinity, minHeight: 32).contentShape(Rectangle().inset(by: -6))
                }.buttonStyle(SkinButtonStyle(small: true)).accessibilityHint("밤마다 한 번. 어떤 시너지가 될지는 고를 수 없습니다.")
            }
            Rectangle().fill(Color(hex: 0x684D43)).frame(height: 1)
        }
    }

    private func panelButton(_ title: String, _ run: @escaping () -> Void) -> some View {
        Button { InnSound.play("tap", volume: 0.6); run() } label: {
            Text(title).font(InnFont.ui(12, bold: true)).lineLimit(1).minimumScaleFactor(0.8).frame(maxWidth: .infinity, minHeight: 44)
        }.buttonStyle(SkinButtonStyle())
    }

    private func heading(_ title: String, _ hint: String) -> some View {
        HStack(spacing: 6) {
            Text(title).font(InnFont.ui(13, bold: true))
            Text(hint).font(InnFont.ui(11)).foregroundColor(InfoInk.dim).lineLimit(1).minimumScaleFactor(0.8)
        }
    }

    @ViewBuilder private func bondLine(_ m: PartyMember) -> some View {
        if let b = SkillBook.bonds[m.id] {
            HStack(alignment: .top, spacing: 6) {
                PixelImage(name: "kit_icon_bond", unit: 2.0 / 3)
                VStack(alignment: .leading, spacing: 1) {
                    Text(b.name + " · " + innDisplayName(m.id)).font(InnFont.ui(12, bold: true)).foregroundColor(InfoInk.gold).lineLimit(1).minimumScaleFactor(0.75)
                    numberedText(b.text).fixedSize(horizontal: false, vertical: true)
                }
            }.accessibilityElement(children: .combine)
        }
    }

    private func column(slots: [Int], title: String, front: Bool) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title).font(InnFont.ui(14, bold: true)).foregroundColor(Color(hex: 0xF2D5AE)).padding(.horizontal, 3)
            ForEach(slots, id: \.self) { s in cell(s) }
        }
        .padding(8).frame(maxWidth: .infinity)
        .background(Skin("ui_tile", inset: 10, mode: .stretch).opacity(front ? 0.95 : 0.75))
    }

    /// Second line of a slot: what the guest does, and for Lumière what this row makes her hold.
    private func cellNote(_ m: PartyMember, front: Bool) -> String {
        m.id == "innkeeper" ? (front ? "열쇠 · 지킴" : "랜턴 · 공격") : (InnCandidateInfo.role[m.id] ?? "")
    }

    private func cell(_ s: Int) -> some View {
        let m: PartyMember? = draft.index(seat: s).map { draft[$0] }
        let target = from.map { canMove($0, to: s) } ?? false
        let on = from == s, fresh = flash && m != nil && m?.id == highlightId
        let shut = m == nil && draft.count >= journey.partyCap      // nobody more will come (작은 여관), but a guest may still move here
        return Button { InnSound.play("tap", volume: 0.6); tap(s) } label: {
            HStack(spacing: 8) {
                if let m {
                    GuestIdleSprite(id: m.id, height: 62)
                        .background(EllipticalGradient(colors: [Color(hex: 0x624634), .clear], center: UnitPoint(x: 0.5, y: 0.88), startRadiusFraction: 0, endRadiusFraction: 0.68))
                } else { PixelImage(name: target ? "kit_slot_on" : (shut ? "kit_slot_off" : "kit_slot"), unit: 1.5).frame(width: 56).accessibilityHidden(true) }
                VStack(alignment: .leading, spacing: 3) {
                    Text(m.map { BattleScene.specs[$0.id]?.name ?? $0.id } ?? "빈 자리").font(InnFont.ui(15, bold: true)).lineLimit(1)
                    if let m {
                        if on { Text("✓ 선택됨").font(InnFont.ui(12, bold: true)).foregroundColor(InnInk.picked) }
                        else if target { Text("↔ 교대 가능").font(InnFont.ui(12, bold: true)).foregroundColor(InfoInk.good) }
                        else {
                            HStack(spacing: 4) {
                                ThemeTags(id: m.id, front: s < 2, names: false, size: 16)
                                Text(cellNote(m, front: s < 2)).font(InnFont.ui(12)).foregroundColor(InfoInk.soft).lineLimit(1).minimumScaleFactor(0.7)
                            }
                        }
                        hpBar(m.hpFrac)
                        if let wish = JourneyState.wishNote(m) {
                            WishBar(member: m).frame(maxWidth: 98)
                            Text(wish).font(InnFont.ui(11, bold: m.grown)).foregroundColor(m.grown ? InfoInk.gold : InfoInk.soft).lineLimit(1).minimumScaleFactor(0.7)
                        }
                    } else if target {
                        Text("이동 가능").font(InnFont.ui(12, bold: true)).foregroundColor(InfoInk.good)
                    } else if !shut {
                        Text("손님 영입 시 채워짐").font(InnFont.ui(12)).foregroundColor(InfoInk.soft)
                    }
                }
            }
            .padding(.leading, 10).padding(.trailing, 15).padding(.vertical, 7).frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
            .background(Skin("ui_card_" + (on || fresh ? "on" : target ? "green" : "wood")).opacity(m == nil && !target ? 0.55 : 1))
            .contentShape(Rectangle())
        }.buttonStyle(.plain)
    }

    private func hpBar(_ share: CGFloat) -> some View {
        ZStack(alignment: .leading) {
            Rectangle().fill(Color(hex: 0x1B0E1C))
            VStack(spacing: 0) { Rectangle().fill(Color(hex: 0xBCECB4)).frame(height: 1); Rectangle().fill(Color(hex: 0x4C9058)) }.padding(1).frame(width: 98 * min(1, max(0, share)))
        }
        .frame(width: 98, height: 6).accessibilityLabel("체력 \(Int((share * 100).rounded()))%")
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
    @ScaledMetric(relativeTo: .body) private var asked: CGFloat = 1
    private var k: CGFloat { min(asked, 1.25) }   // 큰 글자 설정(Dynamic Type) 배율. 1.25 = one step of the pixel font; above it the cards were cut off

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
                        if let face = PixelArt.cgImage("ui_lobel") {       // 120 x 140 dots
                            Image(decorative: face, scale: 1).interpolation(.none).resizable().scaledToFit().frame(maxWidth: k > 1.2 ? 80 : 120).padding(5)
                                .overlay(Rectangle().strokeBorder(Color(hex: 0x1B0E1C), lineWidth: 5)).overlay(Rectangle().strokeBorder(Color(hex: 0xC89058), lineWidth: 2).padding(1.5))
                        }
                        Text("로벨").font(InnFont.ui(15 * k, bold: true)).foregroundColor(Color(hex: 0xF6D29B))
                        Text(line).font(InnFont.ui(13 * k)).foregroundColor(Color(hex: 0xF0DDCA)).multilineTextAlignment(.center).fixedSize(horizontal: false, vertical: true)
                        Spacer(minLength: 0)
                    }
                    .padding(10).frame(width: panelW).frame(maxHeight: .infinity).modifier(OfferFrame())
                    if shelf.isEmpty {
                        Text("다 팔렸어요. 이제 귀밖에 안 남았는데, 귀는 안 팔아요.").font(InnFont.ui(14 * k)).foregroundColor(InfoInk.soft).frame(maxWidth: .infinity)
                    } else {
                        ScrollView(.vertical, showsIndicators: false) {      // 큰 글자에서는 본문만 스크롤, 상·하단 바는 고정
                            ScrollView(.horizontal, showsIndicators: false) {
                                HStack(spacing: 8) { ForEach(shelf, id: \.self) { id in
                                    if journey.stock.contains(id) { productCell(id, width: cellW) } else { soldCell(width: cellW) }
                                } }.frame(minHeight: geo.size.height)
                            }
                        }
                        .tutorialTarget(.shop)      // the window of the shelf, not its whole length: the gold frame ran off the screen
                        .overlay(alignment: .trailing) {
                            if many { LinearGradient(colors: [.clear, Color(hex: 0x1E151D).opacity(0.75)], startPoint: .leading, endPoint: .trailing).frame(width: 18).allowsHitTesting(false) }
                        }
                    }
                }
            }
        }, left: {
            HStack(spacing: 8) {
                InnButton(title: "다음 밤", action: { line = "문 조심해요. 닫을 때 말고 열 때요."; leave() }).tutorialTarget(.shop)
                if journey.canRestock { InnButton(title: "바꿔 진열 · 무료") { selected = nil; journey.restock(); shelf = journey.shelfOrder } }
            }
        }, mid: {
            Text(result ?? previewText).font(InnFont.ui(13 * k)).foregroundColor(Color(hex: 0xF3DECA)).lineLimit(2).multilineTextAlignment(.center)
        }, right: {
            if let id = selected, journey.stock.contains(id) {
                InnButton(title: "\(journey.price(id))G에 구매", kind: .primary, enabled: canBuy(id), sound: nil) { buy(id) }.tutorialTarget(.shop)
            } else { InnButton(title: "구매", kind: .primary, enabled: false) {} }
        })
        .onAppear {
            guard shelf.isEmpty else { return }
            shelf = journey.shelfOrder.isEmpty ? journey.stock : journey.shelfOrder
        }
        .onChange(of: journey.stock) { new in if !Set(new).isSubset(of: Set(shelf)) { shelf = new } }
    }

    private func isFull(_ id: String) -> Bool { id.hasPrefix("g_") && journey.party.count >= journey.partyCap }
    /// 회복약 with nobody hurt: the gold would be gone for nothing.
    private func isWasted(_ id: String) -> Bool { id.hasPrefix("heal") && !journey.anyoneHurt }
    private func canBuy(_ id: String) -> Bool { !isFull(id) && !isWasted(id) && journey.gold >= journey.price(id) }
    private func name(_ id: String) -> String {
        if id == "heal" { return "체력 회복" }; if id == "heal_big" { return "큰 체력 회복" }
        if id.hasPrefix("g_") { return BattleScene.specs[String(id.dropFirst(2))]?.name ?? id }
        return ShopData.card(id)?.name ?? ShopData.relic(id)?.name ?? id
    }
    private var previewText: String {
        guard let id = selected, journey.stock.contains(id) else { return shelf.count > 4 ? "상품 \(shelf.count)개 · 옆으로 넘겨 볼 수 있어요." : "상품을 눌러 확인하세요." }
        if isWasted(id) { return "모두 체력이 가득해요. 지금은 살 필요가 없어요." }
        if id.hasPrefix("heal") { return "가장 지친 손님 체력 \(Int((journey.lowestHp * 100).rounded()))% · 구매 후 \(journey.gold - journey.price(id))G" }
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
            PixelImage(name: "kit_close", unit: 0.9)
            Text("품절").font(InnFont.ui(15, bold: true)).foregroundColor(Color(hex: 0xF6DFCB))
                .padding(.horizontal, 14).padding(.vertical, 5)
                .background(Skin("ui_tag", inset: 12, mode: .stretch).saturation(0.25))
        }
        .frame(width: width).frame(maxHeight: .infinity)
        .modifier(OfferFrame()).opacity(0.75)
        .accessibilityElement(children: .combine)
    }

    private func productCell(_ id: String, width: CGFloat) -> some View {
        let c = ShopData.card(id), r = ShopData.relic(id)
        let gid = id.hasPrefix("g_") ? String(id.dropFirst(2)) : nil
        let text = id == "heal" ? "전원 체력 40% 회복" : (id == "heal_big" ? "전원 체력 80% 회복" : (gid != nil ? (SkillBook.themeNames(gid!, front: true) + " · " + (InnCandidateInfo.role[gid!] ?? "") + "\n" + (SkillBook.skill(gid!, front: true)?.name ?? "")) : (c?.text ?? r?.text ?? "")))
        // Same name plate as the reward and card-pick screens (OfferLook): grade word, shape sign and grade colour, so the grade is never lost.
        let look = OfferLook.of(id)
        let kind = gid != nil ? "손님" : (c != nil || r != nil ? look.label.replacingOccurrences(of: " 전용", with: "") : "회복")
        let kindInk = c != nil || r != nil ? look.ink : Color(hex: 0xE6BD96)
        let full = isFull(id), price = journey.price(id), list = journey.listPrice(id), ok = canBuy(id), sel = selected == id
        return Button { selected = id; result = nil; InnSound.play(ok ? "card" : "nope", volume: 0.6) } label: {
            VStack(spacing: 2) {
                Text((sel ? "✓ " : "") + kind).font(InnFont.ui(13 * k, bold: true)).foregroundColor(sel ? Color(hex: 0xFFDDA0) : kindInk)
                    .lineLimit(1).minimumScaleFactor(0.75).padding(.horizontal, 5)
                Group {
                    if let gid { GuestIdleSprite(id: gid, height: 66) }
                    else { ItemIcon(id: id, size: k > 1.2 ? 44 : 66) }      // 66/44 keep whole pixels (ItemIcon): room around it comes from the tile
                }.frame(width: k > 1.2 ? 62 : 94, height: k > 1.2 ? 60 : 82)
                .background(Skin("ui_tile", inset: 10, mode: .stretch))
                Text(name(id)).font(InnFont.ui(15 * k, bold: true)).multilineTextAlignment(.center).fixedSize(horizontal: false, vertical: true)
                Text(glue(text)).font(InnFont.ui(13 * k)).foregroundColor(Color(hex: 0xE1CDBB)).multilineTextAlignment(.center).fixedSize(horizontal: false, vertical: true).padding(.horizontal, 3)
                Spacer(minLength: 0)
                // Only when there is something to say: an empty line here pushed cards with long words out of the screen.
                if full || !ok { Text(full ? "여관이 가득 찼어요" : isWasted(id) ? "모두 체력 가득" : "\(price - journey.gold)G 부족").font(InnFont.ui(13 * k)).foregroundColor(Color(hex: 0xFFCC9D)).lineLimit(1).minimumScaleFactor(0.8) }
                HStack(spacing: 5) {
                    PixelImage(name: ok ? "kit_price_on" : "kit_price", unit: 1).accessibilityHidden(true)
                    if list > price { Text("\(list)G").font(InnFont.ui(12 * k)).strikethrough().foregroundColor(Color(hex: 0xECD1B7)) }
                    Text("\(price)G").font(InnFont.ui(13 * k, bold: true))
                }
                .foregroundColor(ok ? Color(hex: 0xFFE6B8) : Color(hex: 0xEDDBD1))
                .frame(maxWidth: .infinity, minHeight: 28)
                .background(Skin("ui_tag", inset: 12, mode: .stretch).saturation(ok ? 1 : 0.2))
            }
            .padding(.horizontal, 12).padding(.vertical, 9)
            .frame(width: width).frame(maxHeight: .infinity)
            .modifier(OfferFrame(selected: sel, skin: OfferLook.skin(id)))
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
    @State private var relicDetail: String?
    @State private var detailId: String?

    var body: some View {
        if step == 0 {
            InnScaffold(title: "함께할 손님", kicker: "첫 번째 밤", badge: "\(journey.startGuests)/\(JourneyState.maxStartGuests)명", backdrop: .room, content: {
                guestStep.tutorialTarget(.pickGuests)
            }, left: {
                InnButton(title: "◀ 타이틀로", action: back)
            }, mid: {
                Text(guestStatus).font(InnFont.ui(13)).foregroundColor(InfoInk.soft).multilineTextAlignment(.center).lineLimit(2).minimumScaleFactor(0.8)
            }, right: {
                InnButton(title: "다음", kind: .primary, enabled: journey.startGuests == JourneyState.maxStartGuests) { step = journey.startRelics.isEmpty ? 2 : 1 }
                    .tutorialTarget(.pickGuests)
            })
            .overlay { if let d = detailId { InnCandidateDetail(id: d, party: journey.ids.filter { $0 != d }) { detailId = nil } } }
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

    /// Synergies of the party chosen so far. Lumière's two are dealt at random when the journey starts.
    private var synergyInfo: some View {
        let list = JourneyState.synergyProgress(for: journey.ids)
        return HStack(spacing: 10) {
            ForEach(list) { SynergyLine(syn: $0, twoLines: true) }
            if list.count < 3 { Text(glued("같은 시너지는 2명부터 켜지고 5명까지 강해집니다.")).font(InnFont.ui(12)).foregroundColor(InfoInk.dim).lineLimit(2).frame(maxWidth: .infinity, alignment: .leading) }
        }
        .padding(.horizontal, 12).frame(maxWidth: .infinity, maxHeight: .infinity).background(KitBox())
    }

    // MARK: step 1 — docs/selection-preview/rewards.html(옛 시안, git cc11251) 구조 (RewardScreen과 같은 배경·틀)
    private var pickedRelic: String? { journey.startRelics.first { journey.relics.contains($0) } }

    private var relicScreen: some View {
        InnScaffold(title: "소품 선택", kicker: "첫 번째 밤 · 출발 준비", badge: "보유 \(journey.gold)G", content: {
            relicStrip
        }, left: {
            InnButton(title: "◀ 손님", action: { step = 0 })
            if journey.level > 0 { Text(NightLevel.title(journey.level)).font(InnFont.ui(12, bold: true)).lineLimit(1) }
        }, mid: {
            Text(relicStatus).font(InnFont.ui(13)).foregroundColor(InfoInk.soft).multilineTextAlignment(.center).lineLimit(2).minimumScaleFactor(0.8)
        }, right: {
            InnButton(title: pickedRelic.flatMap { ShopData.relic($0)?.name }.map { "\($0) 장착" } ?? "배치하기", kind: .primary,
                      enabled: journey.startGuests == JourneyState.maxStartGuests && journey.startChoiceDone) { step = 2 }
        })
        .overlay { if let id = relicDetail { OfferDetail(id: id) { relicDetail = nil } } }
    }

    private var relicStatus: String {
        guard !journey.startRelics.isEmpty else { return "문 너머에서 슬라임이 몰려옵니다." }
        if let id = pickedRelic, let r = ShopData.relic(id) { return "\(r.name) · \(r.text)" }
        return "\(journey.startRelics.count)개 중 하나를 골라 주세요."
    }

    private var relicStrip: some View {
        GeometryReader { g in
            if journey.startRelics.isEmpty {
                Text("준비가 끝났습니다.").font(InnFont.ui(14)).frame(maxWidth: .infinity, maxHeight: .infinity)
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
        let roomy = height > 190                     // enough height for the skill's effects under its name
        let stage = max(50, height - (roomy ? 118 : 72))
        let skill = SkillBook.skill(id, front: true)
        let tight = width < 200                      // four cards in a row: 안내인 needs four lines, and the last one lay on the rim
        ZStack(alignment: .topTrailing) {
            Button(action: onTap) {
                VStack(spacing: tight ? 2 : 4) {
                    GuestIdleSprite(id: id, height: min(stage - 6, 150)).padding(.bottom, 4)
                        .frame(maxWidth: .infinity).frame(height: stage, alignment: .bottom)
                        .background(alignment: .bottom) { PixelImage(name: "bg_stage", unit: 1) }       // every guest stands on the inn's rug
                        .clipped()
                        .overlay(alignment: .bottom) { Rectangle().fill(Color(hex: 0x1B0E1C)).frame(height: 1) }
                        .overlay(alignment: .topLeading) { ThemeTags(id: id, front: true, size: 22, stacked: true).padding(4) }
                        .padding(.horizontal, 7).padding(.top, 2)       // with the 5 pt around everything: the picture ends where the 12 pt rim begins
                    HStack(alignment: .firstTextBaseline, spacing: 6) {
                        Text((on ? "✓ " : "") + innDisplayName(id)).font(InnFont.ui(16, bold: true)).foregroundColor(on ? InfoInk.gold : InnInk.cream)
                        Text(InnCandidateInfo.role[id] ?? "").font(InnFont.ui(12)).foregroundColor(Color(hex: 0xEBC6A2))
                    }.lineLimit(1).minimumScaleFactor(0.7).padding(.horizontal, 8)
                    if let skill {
                        Text(skill.name).font(InnFont.ui(12, bold: true)).foregroundColor(InfoInk.gold).lineLimit(1)
                        if roomy {
                            numberedText(SkillBook.parts(skill.text).joined(separator: "\n"), color: InfoInk.soft).multilineTextAlignment(.center).lineSpacing(tight ? 0 : 2).lineLimit(4).minimumScaleFactor(0.75).padding(.horizontal, 7)
                                .padding(.horizontal, 6).frame(maxHeight: .infinity, alignment: .top)
                        }
                    }
                }
                .padding([.horizontal, .top], 5).padding(.bottom, 7)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
                .contentShape(Rectangle())
            }.buttonStyle(.plain).disabled(locked)
            Button(action: onDetail) {
                Text("상세").font(InnFont.ui(12, bold: true)).foregroundColor(InnInk.cream).padding(.horizontal, 9).padding(.vertical, 6)
                    .background(KitBox())
                    .padding(.top, 11).padding(.trailing, 16).frame(minWidth: 44, minHeight: 44, alignment: .topTrailing).contentShape(Rectangle())
            }.buttonStyle(.plain).accessibilityLabel("\(innDisplayName(id)) 상세 보기")
        }
        .frame(width: max(0, width), height: max(0, height))
        .modifier(OfferFrame(selected: on))
        .opacity(locked ? 0.55 : 1)
    }
}

/// One guest on a page: who, what the skill and the synergy do, and the way 작은 소원 → 소원 → 인연.
struct InnCandidateDetail: View {
    let id: String
    var since = 1                   // first night the guest would fight in
    var party: [String] = []        // guests already there: the synergy shows how many it would have
    let close: () -> Void
    var body: some View {
        InnModal(title: innDisplayName(id), width: 740, close: close) {
            HStack(alignment: .top, spacing: 12) {
                VStack(spacing: 6) {
                    GuestIdleSprite(id: id, height: 104)
                    ThemeTags(id: id, front: true)
                    Text(InnCandidateInfo.role[id] ?? "").font(InnFont.ui(12)).foregroundColor(InfoInk.soft).lineLimit(1).minimumScaleFactor(0.8)
                }.frame(width: 104)
                VStack(alignment: .leading, spacing: 8) {
                    SkillBox(id: id, front: true)
                    if let t = SkillBook.theme(id, front: true) { SynergyBox(theme: t, have: min(5, SkillBook.themeCounts(party + [id])[t] ?? 1)) }
                }.frame(maxWidth: .infinity)
                WishSteps(member: PartyMember(id: id, hpFrac: 1, since: since), progress: false).frame(maxWidth: .infinity)
            }
        }
    }
}

/// "사서" + 이/가 -> "사서가", "음유시인" -> "음유시인이": looks at the last letter's final consonant.
func josa(_ word: String, _ closed: String, _ open: String) -> String {
    guard let u = word.unicodeScalars.last?.value, (0xAC00...0xD7A3).contains(u) else { return word + open }
    return word + ((u - 0xAC00) % 28 == 0 ? open : closed)
}

func innDisplayName(_ id: String) -> String { BattleScene.specs[id]?.name ?? id }
