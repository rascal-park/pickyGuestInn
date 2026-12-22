import SwiftUI

/// Battle HUD parts (docs/battle-preview/HUD_HANDOFF.md). Art: assets/ui/battle-hud, 1 pixel = 1 pt.
private enum HudColor {
    static let text = Color(red: 0.976, green: 0.922, blue: 0.82)
    static let label = Color(red: 0.925, green: 0.83, blue: 0.714)
    static let dim = Color(red: 0.69, green: 0.604, blue: 0.537)
    static let note = Color(red: 0.89, green: 0.784, blue: 0.663)
    static let urgent = Color(red: 1, green: 0.74, blue: 0.57)
    static let bond = Color(red: 1, green: 0.886, blue: 0.647)
    static let ward = Color(red: 0.784, green: 0.957, blue: 0.882)
}

struct PixelIcon: View {
    let name: String, size: CGFloat
    var body: some View {
        if let art = InnArt.image(name) {
            Image(uiImage: art).resizable().interpolation(.none).frame(width: size, height: size).accessibilityHidden(true)
        }
    }
}

/// Nine-slice panel: corners of 4 px stay, the grain in between repeats.
private struct HudFrame: View {
    let name: String
    var body: some View {
        if let art = InnArt.image(name) {
            Image(uiImage: art).resizable(capInsets: EdgeInsets(top: 4, leading: 4, bottom: 4, trailing: 4), resizingMode: .tile).interpolation(.none)
        }
    }
}

struct HudBar: View {
    let track: String, fill: String, ratio: Double, height: CGFloat
    var marks: [Double] = []
    var body: some View {
        GeometryReader { g in
            let inner = max(0, g.size.width - 4), k = CGFloat(min(1, max(0, ratio)))
            ZStack(alignment: .leading) {
                if let art = InnArt.image(track) {
                    Image(uiImage: art).resizable(capInsets: EdgeInsets(top: 1, leading: 2, bottom: 1, trailing: 2), resizingMode: .stretch).interpolation(.none)
                }
                if let art = InnArt.image(fill) {
                    Image(uiImage: art).resizable(resizingMode: fill == "hud_ward_fill" ? .tile : .stretch).interpolation(.none)
                        .frame(width: inner * k, height: height - 2).offset(x: 2)
                }
                ForEach(marks, id: \.self) { m in
                    Rectangle().fill(Color(red: 1, green: 0.886, blue: 0.64)).frame(width: 2, height: height + 2).offset(x: 1 + inner * CGFloat(m))
                }
            }
        }
        .frame(height: height)
        .accessibilityHidden(true)
    }
}

/// Mana row bar: one 0.3 s flash when it fills up, then a diamond at the end for as long as it is full.
private struct ManaBar: View {
    let ratio: Double, ready: Bool
    var dim = false             // 거인 waits on purpose: the full bar blinks
    @State private var glow = false
    @Environment(\.accessibilityReduceMotion) private var still
    var body: some View {
        HudBar(track: "hud_mana_track", fill: ready ? "hud_mana_ready_fill" : "hud_mana_fill", ratio: ratio, height: 5)
            .brightness(glow && ready ? 0.35 : (dim ? -0.3 : 0))
            .overlay(alignment: .trailing) {
                if ready {
                    Rectangle().fill(Color(red: 1, green: 0.957, blue: 0.784)).frame(width: 5, height: 5)
                        .border(Color(red: 0.11, green: 0.106, blue: 0.19), width: 0.5).rotationEffect(.degrees(45))
                }
            }
            .onChange(of: ready) { now in
                guard now, !still else { return }
                withAnimation(.linear(duration: 0.09)) { glow = true }
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.09) { withAnimation(.linear(duration: 0.21)) { glow = false } }
            }
    }
}

struct BossBar: View {
    let boss: BattleScene.BossSlot
    var body: some View {
        let phase = "페이즈 \(boss.phase)/\(boss.phases)" + (boss.effect.isEmpty ? "" : " · " + boss.effect)
        VStack(alignment: .leading, spacing: 3) {
            HStack(spacing: 4) {
                Text(boss.name).font(.system(size: 12, weight: .bold)).lineLimit(1).minimumScaleFactor(0.8)
                Spacer(minLength: 0)
                if boss.shield > 0 {
                    PixelIcon(name: "hud_ward", size: 12)
                    Text("\(boss.shield)").font(.system(size: 10, weight: .bold).monospacedDigit()).foregroundColor(HudColor.ward)
                }
                Text("\(boss.hp) / \(boss.maxHp)").font(.system(size: 10).monospacedDigit()).foregroundColor(Color(red: 0.965, green: 0.824, blue: 0.73))
            }
            HudBar(track: "hud_boss_track", fill: "hud_boss_fill", ratio: Double(boss.hp) / Double(max(1, boss.maxHp)), height: 8, marks: boss.marks)
            if boss.shield > 0 {
                HudBar(track: "hud_ward_track", fill: "hud_ward_fill", ratio: Double(boss.shield) / max(1, Double(boss.maxHp) * 0.4), height: 6)
            }
            // one line of fixed height: the announced move with its filling line, otherwise the phase
            HStack(spacing: 6) {
                if boss.move.isEmpty {
                    Text(phase).font(.system(size: 9.5, weight: .bold)).foregroundColor(Color(red: 1, green: 0.875, blue: 0.667)).lineLimit(1).minimumScaleFactor(0.8)
                } else {
                    Text("▶ " + boss.move).font(.system(size: 11, weight: .heavy)).foregroundColor(HudColor.urgent).fixedSize()
                    HudBar(track: "hud_boss_track", fill: "hud_boss_fill", ratio: boss.fill, height: 5)
                }
            }
            .frame(height: 13)
        }
        .padding(.horizontal, 10).padding(.top, 5).padding(.bottom, 6)
        .background(HudFrame(name: "hud_boss_frame"))
        .frame(width: min(264, max(220, UIScreen.main.bounds.width * 0.38)))
        .foregroundColor(HudColor.text)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("보스 \(boss.name), 체력 \(boss.hp) / \(boss.maxHp)" + (boss.shield > 0 ? ", 방벽 \(boss.shield)" : "") + ", " + (boss.move.isEmpty ? phase : "준비 중인 기술 " + boss.move))
    }
}

/// Four fixed places: portrait, name and states / HP / mana / ward / note.
struct PartyBar: View {
    let party: [BattleScene.PartySlot]
    static let stateNames = ["stun": "기절", "seal": "봉인", "taunt": "도발", "evade": "회피"]

    var body: some View {
        HStack(spacing: 5) {
            ForEach(0..<4, id: \.self) { i in
                Group { if i < party.count { member(party[i]) } else { empty } }
                    .padding(.horizontal, 8).padding(.top, 4).padding(.bottom, 4)
                    .frame(maxWidth: .infinity, minHeight: 82, maxHeight: 82, alignment: .topLeading)
                    .background(HudFrame(name: "hud_party_frame"))
            }
        }
        .foregroundColor(HudColor.text)
    }

    private var empty: some View {
        HStack(spacing: 5) {
            RoundedRectangle(cornerRadius: 3).stroke(Color(red: 0.44, green: 0.31, blue: 0.23), style: StrokeStyle(lineWidth: 1, dash: [3, 2])).frame(width: 23, height: 23)
            Text("빈자리").font(.system(size: 11)).foregroundColor(HudColor.dim)
        }
    }

    private func member(_ m: BattleScene.PartySlot) -> some View {
        let ready = m.alive && m.manaMax > 0 && m.mana >= m.manaMax
        let hp = Double(m.hp) / Double(max(1, m.maxHp))
        return VStack(alignment: .leading, spacing: 1) {
            HStack(spacing: 5) {
                portrait(m)
                Text(m.name).font(.system(size: 11.5, weight: .bold)).lineLimit(1).minimumScaleFactor(0.8)
                Spacer(minLength: 0)
                HStack(spacing: 0) { ForEach(m.states.prefix(2), id: \.self) { PixelIcon(name: "hud_" + $0, size: 16) } }
            }
            .padding(.bottom, 1)
            row("체력", "\(m.hp)/\(m.maxHp)") {
                HudBar(track: "hud_hp_track", fill: hp <= 0.3 ? "hud_hp_low_fill" : "hud_hp_fill", ratio: hp, height: 6)
            }
            row("마나", ready ? "완충" : (m.manaMax > 0 ? "\(m.mana)/\(m.manaMax)" : "—"), color: ready ? Color(red: 0.88, green: 0.93, blue: 1) : HudColor.text) {
                ManaBar(ratio: Double(m.mana) / Double(max(1, m.manaMax)), ready: ready, dim: m.blink)
            }
            row("방벽", m.shield > 0 ? "\(m.shield)" : "—", color: m.shield > 0 ? HudColor.ward : HudColor.dim, icon: m.shield > 0 ? "hud_ward" : nil) {
                HudBar(track: "hud_ward_track", fill: "hud_ward_fill", ratio: Double(m.shield) / max(1, Double(m.maxHp) * 0.4), height: 6).opacity(m.shield > 0 ? 1 : 0.53)
            }
            note(m)
        }
        .saturation(m.alive ? 1 : 0.42)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(spoken(m, ready))
    }

    @ViewBuilder private func portrait(_ m: BattleScene.PartySlot) -> some View {
        ZStack {
            RoundedRectangle(cornerRadius: 3).fill(Color(red: 0.224, green: 0.145, blue: 0.114))
            if let art = InnArt.image("b_\(m.artId)_idle_0") {
                Image(uiImage: art).resizable().interpolation(.medium).scaledToFit().padding(1).opacity(m.alive ? 1 : 0.55)
            }
        }
        .frame(width: 23, height: 23)
        .overlay(RoundedRectangle(cornerRadius: 3).stroke(Color(red: 0.44, green: 0.31, blue: 0.23), lineWidth: 1))
    }

    private func row<B: View>(_ title: String, _ value: String, color: Color = HudColor.text, icon: String? = nil, @ViewBuilder bar: () -> B) -> some View {
        HStack(spacing: 3) {
            Text(title).font(.system(size: 9.5, weight: .bold)).foregroundColor(HudColor.label).frame(width: 20, alignment: .leading).fixedSize()
            bar()
            HStack(spacing: 1) {
                if let icon { PixelIcon(name: icon, size: 10) }
                Text(value).font(.system(size: 9.5, weight: .semibold).monospacedDigit()).foregroundColor(color).lineLimit(1).minimumScaleFactor(0.8)
            }
            .frame(width: 46, alignment: .trailing)
        }
        .frame(height: 11.5)
    }

    /// Trouble (or 거인 waiting for the boss) first, then the open bond, the wish, or the row.
    private func note(_ m: BattleScene.PartySlot) -> some View {
        let trouble = !m.alive ? "전투 불능" : (m.sealLeft > 0 ? "봉인 \(m.sealLeft)초" : (m.broke ? "방벽 파괴" : (m.holding ? "쿵! 아끼는 중" : "")))
        let place = m.row == 0 ? "앞열" : "뒷열"
        let text = !trouble.isEmpty ? trouble : (m.grown ? "인연 열림" : (m.wish.isEmpty ? place : m.wish))
        return HStack(spacing: 2) {
            if trouble.isEmpty, m.grown { PixelIcon(name: "hud_bond", size: 11) }
            Text(text).font(.system(size: 9.5, weight: trouble.isEmpty ? .regular : .bold).monospacedDigit()).lineLimit(1).minimumScaleFactor(0.75)
                .padding(.horizontal, 3)
                .background(alignment: .leading) {      // 소망 progress fills the line behind the text
                    if trouble.isEmpty, m.wishFill > 0 {
                        GeometryReader { g in RoundedRectangle(cornerRadius: 2).fill(Color(red: 0.8, green: 0.55, blue: 0.2).opacity(0.5)).frame(width: g.size.width * CGFloat(m.wishFill)) }
                    }
                }
                .foregroundColor(!trouble.isEmpty ? HudColor.urgent : (m.grown ? HudColor.bond : HudColor.note))
        }
        .frame(height: 11)
    }

    private func spoken(_ m: BattleScene.PartySlot, _ ready: Bool) -> String {
        var s = ["\(m.name), \(m.row == 0 ? "앞열" : "뒷열"), 체력 \(m.hp) / \(m.maxHp)"]
        s.append(ready ? "마나 완충" : "마나 \(m.mana) / \(m.manaMax)")
        if m.shield > 0 { s.append("방벽 \(m.shield)") }
        s += m.states.compactMap { Self.stateNames[$0] }
        if !m.alive { s.append("전투 불능") } else if m.broke { s.append("방벽 파괴") }
        if m.holding { s.append("보스 기술을 끊으려고 쿵을 아끼는 중") }
        if m.grown { s.append("인연 열림") } else if !m.wish.isEmpty { s.append(m.wish) }
        return s.joined(separator: ", ")
    }
}
