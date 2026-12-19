import SpriteKit
import SwiftUI

/// Stage 1 flow: party check (ready) -> automatic battle -> result with 2-pick-1 reward -> next step.
struct BattleScreen: View {
    let back: () -> Void
    @StateObject private var battle = BattleScene(size: CGSize(width: 667, height: 375))
    @State private var picked: String?

    var body: some View {
        ZStack {
            SpriteView(scene: battle).ignoresSafeArea()
            if battle.phase == .fight { hud }
            if battle.phase == .ready { ready }
            if battle.phase == .won || battle.phase == .lost { result }
        }
        .background(Color.black)
        .onAppear { if ProcessInfo.processInfo.arguments.contains("-autostart") { battle.start() } }
    }

    private var hud: some View {
        VStack {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(battle.waveText).font(.system(size: 13, weight: .bold))
                    ForEach(battle.synergyText, id: \.self) { line in
                        Text("◆ " + (line.components(separatedBy: " · ").first ?? line))
                            .font(.system(size: 11)).foregroundColor(Color(red: 0.95, green: 0.8, blue: 0.6))
                    }
                    if !battle.chainText.isEmpty {
                        Text(battle.chainText).font(.system(size: 16, weight: .heavy)).foregroundColor(.orange)
                    }
                }
                Spacer()
                HStack(spacing: 8) {
                    Button(battle.halted ? "▶" : "Ⅱ") { battle.togglePause() }
                    Button(battle.speedMultiplier == 1 ? "1x" : "2x") { battle.toggleSpeed() }
                }
                .buttonStyle(.bordered).tint(.gray)
            }
            Spacer()
        }
        .padding(10).foregroundColor(.white)
    }

    private var ready: some View {
        card {
            Text("첫 번째 밤").font(.system(size: 22, weight: .heavy))
            Text("문 너머에서 슬라임이 몰려옵니다. 전투는 자동으로 진행됩니다.").font(.system(size: 13))
            ForEach(battle.synergyTextPreview, id: \.self) { Text("◆ " + $0).font(.system(size: 12)) }
            Button("문을 연다") { battle.start(bonus: picked) }.buttonStyle(.borderedProminent).tint(.brown)
            Button("타이틀로") { back() }.font(.system(size: 12))
        }
    }

    private var result: some View {
        card {
            Text(battle.phase == .won ? "첫 번째 밤을 넘겼다" : "여관의 불이 꺼졌다").font(.system(size: 22, weight: .heavy))
            if battle.phase == .won {
                Text("사냥꾼의 소원이 이루어졌습니다. 하나를 고르세요.").font(.system(size: 13))
                HStack {
                    Button("화살이 더 날카로워진다\n(공격 +20%)") { picked = "attack"; battle.start(bonus: picked) }
                    Button("든든한 밤참을 먹는다\n(체력 +20%)") { picked = "hp"; battle.start(bonus: picked) }
                }.buttonStyle(.borderedProminent).tint(.brown).multilineTextAlignment(.center)
                Text("선택한 보너스로 같은 밤을 다시 해볼 수 있습니다. 두 번째 문 선택(분기)은 다음 단계에서 붙습니다.")
                    .font(.system(size: 11)).foregroundColor(.gray)
            } else {
                Button("다시 도전") { battle.start(bonus: picked) }.buttonStyle(.borderedProminent).tint(.brown)
            }
            Button("타이틀로") { back() }.font(.system(size: 12))
        }
    }

    private func card<C: View>(@ViewBuilder _ content: () -> C) -> some View {
        ZStack {
            Color.black.opacity(0.7).ignoresSafeArea()
            VStack(spacing: 10) { content() }
                .padding(20).frame(maxWidth: 480).foregroundColor(.white)
                .background(RoundedRectangle(cornerRadius: 10).fill(Color(red: 0.10, green: 0.08, blue: 0.15)))
        }
    }
}

extension BattleScene {
    var synergyTextPreview: [String] {
        ["불꽃 사냥 (사냥꾼+마녀): 3번째 화살이 불붙이고, 불붙은 적에게 마법이 닿으면 폭발 → 연쇄",
         "바늘 방벽 (재단사+여관주인): 방벽이 깨지면 바늘이 튀어 적을 찌름"]
    }
}
