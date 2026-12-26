import SwiftUI

/// Shared parts that explain a guest: skill box, synergy box, 작은 소원 → 소원 → 인연 steps, change chips.
/// Used by the recruit cards and details, the lineup, the guest board, "가진 것" and the fight. One effect per line, numbers in gold.
enum InfoInk {
    static let paper = Color(hex: 0xF5EDE0)   // master cream
    static let soft = Color(hex: 0xD5C7E0)    // cool lavender-cream for dark night panels
    static let dim = Color(hex: 0xB4A6C9)     // master secondary muted (brighter on #2B2136)
    static let gold = Color(hex: 0xF2CC99)    // master gold
    static let good = Color(hex: 0x9CDC9C)    // master green
    static let bad = Color(hex: 0xFFA080)     // warm alert
    static let mana = Color(hex: 0x9CC4F4)    // master blue
    static let box = Color(hex: 0x241B30)     // deep night panel inside oak frames
    static let line = Color(hex: 0x8E6444)    // master oak highlight rim
}

/// The small wooden frame around a piece of information.
private struct InfoBox: ViewModifier {
    var rim: Color? = nil
    func body(content: Content) -> some View {
        content.background(KitBox(rim: rim))
    }
}

/// Keeps a number and its unit on one line ("2번" never breaks between 2 and 번).
func glued(_ s: String) -> String { s.replacing(#/(\d)([가-힣])/#) { "\($0.output.1)\u{2060}\($0.output.2)" } }

/// Text whose numbers ("340%", "+25%", "4초", "2명") stand out.
func numberedText(_ s: String, size: CGFloat = 12, color: Color = InfoInk.paper, number: Color = InfoInk.gold) -> Text {
    let s = glued(s)
    var out = Text(""), from = s.startIndex
    for m in s.matches(of: #/[×+\-]?\d+(\.\d+)?(%|\u{2060}(초|번|명|마리))?/#) {
        out = out + Text(s[from..<m.range.lowerBound]).font(InnFont.ui(size)).foregroundColor(color)
        out = out + Text(s[m.range]).font(InnFont.ui(size, bold: true)).foregroundColor(number)
        from = m.range.upperBound
    }
    return out + Text(s[from...]).font(InnFont.ui(size)).foregroundColor(color)
}

/// One effect per line with a small square in front.
struct EffectLines: View {
    let text: String
    var size: CGFloat = 12
    var color = InfoInk.paper, number = InfoInk.gold
    var body: some View {
        VStack(alignment: .leading, spacing: 3) {
            ForEach(Array(SkillBook.parts(text).enumerated()), id: \.offset) { _, part in
                HStack(alignment: .top, spacing: 5) {
                    Rectangle().fill(number).frame(width: 4, height: 4).padding(.top, size * 0.42)
                    numberedText(part, size: size, color: color, number: number).fixedSize(horizontal: false, vertical: true)
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .combine)
    }
}

/// "마나 80" beside a skill name.
private struct ManaTag: View {
    let mana: CGFloat
    var body: some View {
        HStack(spacing: 2) {
            PixelIcon(name: "hud_mana", size: 14)
            Text("\(Int(mana))").font(InnFont.ui(12, bold: true)).foregroundColor(InfoInk.mana)
        }
        .fixedSize().accessibilityElement(children: .ignore).accessibilityLabel("마나 \(Int(mana))")
    }
}

/// Skill name, mana and what it does.
struct SkillBox: View {
    let id: String, front: Bool
    var member: PartyMember? = nil      // shows the bonus already earned
    var note: String? = nil             // "뒷열에 서면"
    var body: some View {
        if let s = SkillBook.skill(id, front: front) {
            VStack(alignment: .leading, spacing: 5) {
                if let note { HStack(spacing: 5) { Text(note).font(InnFont.ui(12)).foregroundColor(InfoInk.soft); ThemeTags(id: id, front: front, names: false, size: 16) } }
                HStack(spacing: 4) {
                    Text(s.name).font(InnFont.ui(14, bold: true)).foregroundColor(InfoInk.gold).lineLimit(1).minimumScaleFactor(0.8)
                    Spacer(minLength: 2)
                    if let m = member, m.hoped { RewardTag(text: m.grown ? "+60%" : "+30%", lit: true).accessibilityLabel("스킬 위력 " + (m.grown ? "+60%" : "+30%")) }
                    ManaTag(mana: s.mana)
                }
                EffectLines(text: s.text)
            }
            .padding(8).modifier(InfoBox()).opacity(note == nil ? 1 : 0.75)
        }
    }
}

/// Small coloured value: "스킬 +30%".
struct RewardTag: View {
    let text: String, lit: Bool
    var body: some View {
        Text(text).font(InnFont.ui(11, bold: true)).foregroundColor(lit ? Color(hex: 0x2B1B12) : InfoInk.soft).lineLimit(1)
            .padding(.horizontal, 5).padding(.vertical, 1)
            .background(NotchRect().fill(lit ? InfoInk.gold : Color(hex: 0x3A2A2B))).fixedSize()
    }
}

/// Icon and name of the synergy groups a guest belongs to.
struct ThemeTags: View {
    let id: String, front: Bool
    var names = true, size: CGFloat = 18, stacked = false      // stacked: the word under its picture
    var body: some View {
        HStack(spacing: 4) {
            ForEach(SkillBook.themes(id, front: front), id: \.self) { t in
                let line = stacked ? AnyLayout(VStackLayout(alignment: .leading, spacing: 2)) : AnyLayout(HStackLayout(spacing: 4))
                line {
                    PixelIcon(name: "synergy_\(t.rawValue)_2", size: size)
                    if names { Text(t.name).font(InnFont.ui(12, bold: true)).foregroundColor(InfoInk.gold) }
                }
            }
        }
        .fixedSize().accessibilityElement(children: .ignore).accessibilityLabel("시너지 " + SkillBook.themeNames(id, front: front))
    }
}

/// Three squares: how many members a synergy has.
struct SynergyPips: View {
    let have: Int
    var body: some View {
        HStack(spacing: 2) {
            ForEach(0..<5, id: \.self) { i in
                Rectangle().fill(i < have ? (have >= 2 ? InfoInk.gold : InfoInk.soft) : Color.white.opacity(0.14)).frame(width: 7, height: 7)
            }
        }.accessibilityHidden(true)
    }
}

/// The whole synergy: what two members give and what the third, fourth and fifth add. Steps not reached yet are dim.
struct SynergyBox: View {
    let theme: InnTheme, have: Int
    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 5) {
                PixelIcon(name: "synergy_\(theme.rawValue)_\(have >= 3 ? 3 : (have == 2 ? 2 : 0))", size: 24)
                Text(theme.name).font(InnFont.ui(14, bold: true)).foregroundColor(InfoInk.gold)
                Spacer(minLength: 2)
                SynergyPips(have: have)
            }
            ForEach(2...5, id: \.self) { step($0, theme.step($0)) }
        }
        .padding(8).modifier(InfoBox())
    }
    private func step(_ n: Int, _ text: String) -> some View {
        HStack(alignment: .top, spacing: 6) {
            RewardTag(text: "\(n)명", lit: have >= n)
            EffectLines(text: text, color: have >= n ? InfoInk.paper : InfoInk.dim, number: have >= n ? InfoInk.gold : InfoInk.soft)
        }
    }
}

/// One synergy of the party in two lines: name with its count, and what it does now (or will do).
struct SynergyLine: View {
    let syn: JourneyState.SynProgress
    var twoLines = false                // the low strip under the guest cards: from three guests on, the first effect sits beside the pips
    var body: some View {
        let beside = twoLines && syn.have >= 3
        HStack(spacing: 6) {
            PixelIcon(name: syn.icon, size: 24)
            VStack(alignment: .leading, spacing: 1) {
                HStack(spacing: 5) {
                    Text(syn.name).font(InnFont.ui(12, bold: true)).foregroundColor(syn.lit ? InfoInk.gold : InfoInk.soft)
                    SynergyPips(have: syn.have)
                    if beside { numberedText(syn.theme.shortTwo, size: 12) }
                }
                if syn.lit {
                    if !beside { numberedText(syn.theme.shortTwo, size: 12) }
                    if syn.have >= 3 { ForEach(3...min(5, max(3, syn.have)), id: \.self) { numberedText(syn.theme.short($0), size: 12) } }
                } else {
                    numberedText("1명 더 · " + syn.theme.shortTwo, size: 12, color: InfoInk.dim, number: InfoInk.dim)
                }
            }
            .lineLimit(1).minimumScaleFactor(0.75)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .contentShape(Rectangle())
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("시너지 \(syn.name), \(syn.have)명. \(syn.text)")
    }
}

/// 작은 소원 → 소원 → 인연 as three steps on one line down. The step in progress is open and bright, reached ones carry a tick, later ones are dim.
struct WishSteps: View {
    let member: PartyMember
    var progress = true                 // false before the guest has joined
    var tonight: String? = nil          // fight only: the live note of the HUD

    var body: some View {
        if let w = SkillBook.wishes[member.id], let b = SkillBook.bonds[member.id] {
            VStack(alignment: .leading, spacing: 0) {
                row(1, "작은 소원", reward: "스킬 +30%", done: member.hoped, now: !member.hoped, last: false) {
                    if !member.hoped {
                        numberedText(SkillBook.hopeText(member.id, since: member.since ?? 1)).fixedSize(horizontal: false, vertical: true)
                        if progress {      // count beside the bar: beside the title it pushed the four columns of 손님 정보 apart
                            HStack(spacing: 5) {
                                WishMeter(member: member, bare: true)
                                Text("\(Int(min(member.hopeGoal, member.wish ?? 0)))/\(Int(member.hopeGoal))").font(InnFont.ui(12, bold: true)).foregroundColor(InfoInk.gold).fixedSize()
                            }
                        }
                    }
                }
                row(2, "소원", reward: "스킬 +60%", done: member.grown, now: member.hoped && !member.grown, last: false) {
                    if !member.grown {
                        let on = member.hoped
                        numberedText(w.scene, color: on ? InfoInk.paper : InfoInk.dim, number: on ? InfoInk.gold : InfoInk.soft).fixedSize(horizontal: false, vertical: true)
                        if on, let tonight, !tonight.isEmpty { numberedText("오늘 밤 · " + tonight, color: InfoInk.good, number: InfoInk.good).fixedSize(horizontal: false, vertical: true) }
                    }
                }
                row(3, "인연", reward: b.name, done: member.grown, now: false, last: true) {
                    numberedText(b.text, color: member.grown ? InfoInk.paper : InfoInk.dim, number: member.grown ? InfoInk.gold : InfoInk.soft).fixedSize(horizontal: false, vertical: true)
                }
            }
        }
    }

    private func row<C: View>(_ n: Int, _ title: String, reward: String, done: Bool, now: Bool, last: Bool, @ViewBuilder _ content: () -> C) -> some View {
        HStack(alignment: .top, spacing: 6) {
            // UI 시트 4 check box: kit_box_on once the step is done; until then kit_box with the sign of the step (UI 시트 2: spark, lantern, heart star).
            ZStack {
                PixelImage(name: done ? "kit_box_on" : "kit_box", unit: 2.0 / 3)
                if !done { PixelImage(name: ["kit_icon_drop", "kit_icon_lantern", "kit_icon_bond"][n - 1], unit: n == 1 ? 2.0 / 3 : 1.0 / 3).saturation(now ? 1 : 0.4) }
            }
            .frame(width: 18, height: 18).brightness(now || done ? 0 : -0.15)
            .accessibilityLabel(done ? "\(n)단계 완료" : "\(n)단계")
            VStack(alignment: .leading, spacing: 3) {
                HStack(spacing: 4) {
                    Text(title).font(InnFont.ui(13, bold: true)).foregroundColor(done || now ? InfoInk.paper : InfoInk.dim).fixedSize()
                    RewardTag(text: reward, lit: done)
                }
                .frame(minHeight: 18)
                content()
            }
            .padding(.bottom, last ? 0 : 8)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(alignment: .topLeading) {       // the thread between the steps
            if !last { Rectangle().fill(done ? InfoInk.gold : InfoInk.line).frame(width: 2).padding(.top, 18).padding(.leading, 8) }
        }
        .accessibilityElement(children: .combine)
        .accessibilityHint(done ? "이룸" : (now ? "진행 중" : "잠김"))
    }
}

/// What the 작은 소원 counts, as a filled line with the number.
struct WishMeter: View {
    let member: PartyMember
    var bare = false            // the line only
    var body: some View {
        let goal = member.hopeGoal, now = min(goal, member.wish ?? 0)
        VStack(alignment: .leading, spacing: 2) {
            if !bare { HStack {
                Text(SkillBook.wishes[member.id]?.count ?? "").font(InnFont.ui(12)).foregroundColor(InfoInk.soft)
                Spacer(minLength: 4)
                Text("\(Int(now)) / \(Int(goal))").font(InnFont.ui(12, bold: true)).foregroundColor(InfoInk.gold)
            }.lineLimit(1).minimumScaleFactor(0.8) }
            GeometryReader { g in
                ZStack(alignment: .leading) {
                    Rectangle().fill(Color.white.opacity(0.14))
                    Rectangle().fill(InfoInk.gold).frame(width: g.size.width * (goal > 0 ? now / goal : 0))
                }
            }.frame(height: 5)
        }
    }
}

/// The step in progress only, in one line: for lists where the whole story would be too long.
struct WishNext: View {
    let member: PartyMember
    var body: some View {
        if let w = SkillBook.wishes[member.id], let b = SkillBook.bonds[member.id] {
            HStack(alignment: .top, spacing: 6) {
                RewardTag(text: member.grown ? "3단계 인연" : (member.hoped ? "2단계 소원" : "1단계 작은 소원"), lit: member.grown)
                if member.grown { numberedText(b.name + " · " + b.text).fixedSize(horizontal: false, vertical: true) }
                else if member.hoped { numberedText(w.scene).fixedSize(horizontal: false, vertical: true) }
                else { WishMeter(member: member) }
            }
            .accessibilityElement(children: .combine)
        }
    }
}

/// What a choice changes: one box per change, coloured by good and bad, with an icon.
struct ChangeChip: View {
    enum Tone { case good, bad, gift, plain }
    let tone: Tone, title: String
    var detail = "", icon: String? = nil
    private var ink: Color { tone == .good ? InfoInk.good : (tone == .bad ? InfoInk.bad : (tone == .gift ? InfoInk.gold : InfoInk.soft)) }
    var body: some View {
        HStack(spacing: 6) {
            if let icon { if icon.hasPrefix("kit_") { PixelImage(name: icon, unit: 2.0 / 3) } else { PixelIcon(name: icon, size: 24) } }
            VStack(alignment: .leading, spacing: 1) {
                Text((tone == .good ? "▲ " : (tone == .bad ? "▼ " : "")) + title).font(InnFont.ui(12, bold: true)).foregroundColor(ink).lineLimit(1).minimumScaleFactor(0.75)
                if !detail.isEmpty { numberedText(detail, size: 12, color: InfoInk.paper, number: ink).lineLimit(1).minimumScaleFactor(0.7) }
            }
        }
        .padding(.horizontal, 8).frame(maxWidth: .infinity, maxHeight: .infinity)
        .modifier(InfoBox(rim: ink.opacity(0.6)))
        .accessibilityElement(children: .combine)
    }
}
