import SwiftUI

private let boardPaper = Color(red: 0.96, green: 0.91, blue: 0.84)
private let boardGold = Color(red: 0.96, green: 0.81, blue: 0.51)
private let boardDim = Color(white: 0.62)

/// Two steps on one line: the 작은 소망 fills the first half, the 소원 lights the second one.
struct WishBar: View {
    let member: PartyMember
    private var hope: CGFloat {
        if member.hoped { return 1 }
        let goal = member.hopeGoal
        return goal > 0 ? min(1, (member.wish ?? 0) / goal) : 0
    }
    var body: some View {
        HStack(spacing: 3) { half(hope); half(member.grown ? 1 : 0) }.frame(height: 5).accessibilityHidden(true)
    }
    private func half(_ share: CGFloat) -> some View {
        GeometryReader { g in
            ZStack(alignment: .leading) {
                Capsule().fill(Color.white.opacity(0.16))
                Capsule().fill(boardGold).frame(width: g.size.width * share)
            }
        }
    }
}

/// Every guest of the party side by side: skill, 소망, 소원, 인연. Opened from the lineup, the pause menu and the party cards of the fight.
struct GuestBoard: View {
    let party: [PartyMember]                              // party order: the first two stand in front
    var tonight: ((String) -> String?)? = nil             // fight only: the live HUD note of a guest ("소원 6번 맞고 서서 승리 2/6")
    let close: () -> Void

    var body: some View {
        ZStack {
            Color.black.opacity(0.75).ignoresSafeArea().onTapGesture(perform: close)
            VStack(spacing: 6) {
                HStack(spacing: 10) {
                    Text("손님 정보").font(.system(size: 18, weight: .heavy))
                    Text("소망을 이루면 다음 밤부터 소원에 도전합니다. 이긴 밤에만 인정됩니다.").font(.system(size: 12)).lineLimit(1).minimumScaleFactor(0.7)
                    Spacer(minLength: 0)
                    Button(action: close) {
                        Text("닫기").font(.system(size: 14, weight: .bold)).padding(.horizontal, 14).frame(minHeight: 44)
                            .background(RoundedRectangle(cornerRadius: 8).fill(Color(hex: 0x30262A)))
                    }.buttonStyle(.plain)
                }
                HStack(alignment: .top, spacing: 8) {
                    ForEach(Array(party.enumerated()), id: \.offset) { i, m in
                        ScrollView { column(m, front: i < 2).frame(maxWidth: .infinity, alignment: .leading).padding(8) }
                            .background(RoundedRectangle(cornerRadius: 8).fill(Color.white.opacity(0.06)))
                    }
                }
            }
            .padding(.horizontal, 12).padding(.vertical, 8).foregroundColor(boardPaper)
            .background(RoundedRectangle(cornerRadius: 10).fill(Color(hex: 0x231922)))
            .overlay(RoundedRectangle(cornerRadius: 10).stroke(boardGold.opacity(0.7), lineWidth: 1))
            .padding(8)
        }
    }

    private func column(_ m: PartyMember, front: Bool) -> some View {
        let theme = SkillBook.themeNames(m.id, front: front)
        return VStack(alignment: .leading, spacing: 5) {
            HStack(spacing: 6) {
                GuestIdleSprite(id: m.id, height: 44)
                VStack(alignment: .leading, spacing: 1) {
                    Text(innDisplayName(m.id)).font(.system(size: 14, weight: .heavy)).lineLimit(1).minimumScaleFactor(0.8)
                    Text(theme + " · " + (front ? "앞열" : "뒷열")).font(.system(size: 11)).foregroundColor(boardGold)
                }
            }
            if let s = SkillBook.skill(m.id, front: front) {
                Text("\(s.name) · 마나 \(Int(s.mana))").font(.system(size: 12, weight: .bold)).foregroundColor(boardGold)
                small(s.text)
                if m.hoped { small(m.grown ? "지금 스킬 위력 +60%" : "지금 스킬 위력 +30%", boardGold) }
            }
            if m.id == "innkeeper" {
                small(front ? "뒷열에 서면 랜턴을 들고 적 전체를 공격합니다. 시너지는 불씨·발걸음으로 바뀝니다." : "앞열에 서면 열쇠를 들고 동료를 지킵니다. 시너지는 방벽·온기로 바뀝니다.", boardDim)
            } else if let w = SkillBook.wishes[m.id], let b = SkillBook.bonds[m.id] {
                steps(m, w, b)
            }
        }
    }

    @ViewBuilder private func steps(_ m: PartyMember, _ w: WishInfo, _ b: BondInfo) -> some View {
        Rectangle().fill(boardGold.opacity(0.35)).frame(height: 1)
        WishBar(member: m)
        step("1 소망", done: m.hoped, now: !m.hoped)
        small(SkillBook.hopeText(m.id, since: m.since ?? 1), m.hoped ? boardDim : nil)
        if !m.hoped {
            small("\(w.count) \(Int(min(m.hopeGoal, m.wish ?? 0))) / \(Int(m.hopeGoal))", boardGold)
            small("이루면 스킬 +30%", boardDim)
        }
        step("2 소원", done: m.grown, now: m.hoped && !m.grown)
        small(w.scene, m.hoped && !m.grown ? nil : boardDim)
        if m.hoped, !m.grown {
            if let note = tonight?(m.id), !note.isEmpty { small("오늘 밤 · " + note, boardGold) }
            small("이루면 스킬 +60%, 인연", boardDim)
        }
        step("3 인연 · " + b.name, done: m.grown, now: false)
        small(b.text, m.grown ? boardGold : boardDim)
    }

    private func step(_ title: String, done: Bool, now: Bool) -> some View {
        Text((done ? "✓ " : (now ? "▶ " : "")) + title).font(.system(size: 12, weight: .heavy)).foregroundColor(done || now ? boardPaper : boardDim)
            .fixedSize(horizontal: false, vertical: true)
            .accessibilityLabel(title + (done ? ", 이룸" : (now ? ", 진행 중" : ", 잠김")))
    }

    private func small(_ text: String, _ color: Color? = nil) -> some View {
        Text(text).font(.system(size: 12)).foregroundColor(color ?? boardPaper).fixedSize(horizontal: false, vertical: true)
    }
}
