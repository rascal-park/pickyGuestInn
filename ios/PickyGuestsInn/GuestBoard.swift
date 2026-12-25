import SwiftUI

private let boardPaper = Color(red: 0.96, green: 0.91, blue: 0.84)
private let boardGold = Color(red: 0.96, green: 0.81, blue: 0.51)

/// Two steps on one line: the 작은 소원 fills the first half, the 소원 lights the second one.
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

/// Every guest of the party side by side: skill, then 작은 소원 → 소원 → 인연 as steps. Opened from the lineup, the pause menu and the party cards of the fight.
struct GuestBoard: View {
    let party: [PartyMember]                              // party order: the first two stand in front
    var tonight: ((String) -> String?)? = nil             // fight only: the live HUD note of a guest ("소원 6번 맞고 서서 승리 2/6")
    let close: () -> Void

    var body: some View {
        InnModal(title: "손님 정보", note: "1단계 작은 소원 → 2단계 소원 → 3단계 인연. 작은 소원을 이루면 다음 밤부터 소원에 도전합니다. 이긴 밤에만 인정됩니다.", width: .infinity, fills: true, close: close) {
            HStack(alignment: .top, spacing: 6) {
                ForEach(Array(party.enumerated()), id: \.offset) { i, m in
                    ScrollView(showsIndicators: false) { column(m, front: i < 2).frame(maxWidth: .infinity, alignment: .leading).padding(.horizontal, 6).padding(.vertical, 6) }
                        .frame(minWidth: 0, maxWidth: .infinity)        // equal columns
                        .background(NotchRect().fill(Color.black.opacity(0.28)))
                }
            }
        }
    }

    private func column(_ m: PartyMember, front: Bool) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 6) {
                GuestIdleSprite(id: m.id, height: 40)
                VStack(alignment: .leading, spacing: 3) {
                    Text(innDisplayName(m.id)).font(InnFont.ui(14, bold: true)).lineLimit(1).minimumScaleFactor(0.8)
                    HStack(spacing: 5) {
                        Text(front ? "앞열" : "뒷열").font(InnFont.ui(12)).foregroundColor(InfoInk.soft)
                        ThemeTags(id: m.id, front: front, names: m.id != "innkeeper", size: 16)
                    }
                }
            }
            SkillBox(id: m.id, front: front, member: m)
            if m.id == "innkeeper" {
                SkillBox(id: m.id, front: !front, note: (front ? "뒷열" : "앞열") + "에 서면")
            } else {
                WishSteps(member: m, tonight: tonight?(m.id))
            }
        }
    }
}
