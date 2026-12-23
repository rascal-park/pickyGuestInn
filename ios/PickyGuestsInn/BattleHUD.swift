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
    var ward = 0.0              // goes on behind the fill, in mint
    var body: some View {
        GeometryReader { g in
            let inner = max(0, g.size.width - 4), k = CGFloat(min(1, max(0, ratio))), more = CGFloat(min(1, max(0, ward)))
            ZStack(alignment: .leading) {
                if let art = InnArt.image(track) {
                    Image(uiImage: art).resizable(capInsets: EdgeInsets(top: 1, leading: 2, bottom: 1, trailing: 2), resizingMode: .stretch).interpolation(.none)
                }
                if let art = InnArt.image(fill) {
                    Image(uiImage: art).resizable(resizingMode: fill == "hud_ward_fill" ? .tile : .stretch).interpolation(.none)
                        .frame(width: inner * k, height: height - 2).offset(x: 2)
                }
                if more > 0, let art = InnArt.image("hud_ward_fill") {      // on full HP it lies over the end of the bar
                    Image(uiImage: art).resizable(resizingMode: .tile).interpolation(.none)
                        .frame(width: inner * more, height: height - 2).offset(x: 2 + inner * min(k, 1 - more))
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
                Text(boss.name).font(InnFont.ui(12, bold: true)).lineLimit(1).minimumScaleFactor(0.8)
                Spacer(minLength: 0)
                if boss.shield > 0 {
                    PixelIcon(name: "hud_ward", size: 12)
                    Text("\(boss.shield)").font(InnFont.ui(10, bold: true).monospacedDigit()).foregroundColor(HudColor.ward)
                }
                Text("\(boss.hp) / \(boss.maxHp)").font(InnFont.ui(10).monospacedDigit()).foregroundColor(Color(red: 0.965, green: 0.824, blue: 0.73))
            }
            HudBar(track: "hud_boss_track", fill: "hud_boss_fill", ratio: Double(boss.hp) / Double(max(1, boss.maxHp)), height: 8, marks: boss.marks)
            if boss.shield > 0 {
                HudBar(track: "hud_ward_track", fill: "hud_ward_fill", ratio: Double(boss.shield) / max(1, Double(boss.maxHp) * 0.4), height: 6)
            }
            Text(phase).font(InnFont.ui(9.5, bold: true)).foregroundColor(Color(red: 1, green: 0.875, blue: 0.667)).lineLimit(1).minimumScaleFactor(0.8).frame(height: 13)
        }
        .padding(.horizontal, 10).padding(.top, 5).padding(.bottom, 6)
        .background(HudFrame(name: "hud_boss_frame"))
        .frame(width: min(264, max(220, UIScreen.main.bounds.width * 0.38)))
        .foregroundColor(HudColor.text)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("보스 \(boss.name), 체력 \(boss.hp) / \(boss.maxHp)" + (boss.shield > 0 ? ", 방벽 \(boss.shield)" : "") + ", " + phase)
    }
}

/// Four fixed places (docs/42 §3): portrait, name, ward and HP / HP bar with the ward behind it / mana / 소망, 소원, 인연.
struct PartyBar: View {
    let party: [BattleScene.PartySlot]
    static let stateNames = ["stun": "기절", "seal": "봉인", "taunt": "도발", "evade": "회피", "venom": "중독", "blind": "연막", "melt": "녹음"]

    var body: some View {
        HStack(spacing: 5) {
            ForEach(0..<4, id: \.self) { i in
                Group { if i < party.count { member(party[i]) } else { empty } }
                    .padding(.horizontal, 6).padding(.top, 5).padding(.bottom, 3)
                    .frame(maxWidth: .infinity, minHeight: 58, maxHeight: 58, alignment: .topLeading)
                    .background(HudFrame(name: "hud_party_frame"))
                    .overlay { if star(i) { NotchRect().strokeBorder(Color(red: 1, green: 0.83, blue: 0.35), lineWidth: 2) } }
                    .offset(y: star(i) ? -4 : 0)
            }
        }
        .foregroundColor(HudColor.text)
    }

    private func star(_ i: Int) -> Bool { i < party.count && party[i].star }

    private var empty: some View {
        HStack(spacing: 5) {
            NotchRect().stroke(Color(red: 0.44, green: 0.31, blue: 0.23), style: StrokeStyle(lineWidth: 1, dash: [3, 2])).frame(width: 23, height: 23)
            Text("빈자리").font(InnFont.ui(11)).foregroundColor(HudColor.dim)
        }
    }

    private func member(_ m: BattleScene.PartySlot) -> some View {
        let ready = m.alive && m.manaMax > 0 && m.mana >= m.manaMax
        let hp = Double(m.hp) / Double(max(1, m.maxHp)), low = hp < 0.35
        return VStack(alignment: .leading, spacing: 1) {
            HStack(alignment: .top, spacing: 6) {
                portrait(m)
                VStack(spacing: 3) {
                    HStack(spacing: 3) {
                        Text(m.name).font(InnFont.ui(12, bold: true)).lineLimit(1).minimumScaleFactor(0.7).layoutPriority(1)
                        HStack(spacing: 0) { ForEach(m.states.prefix(2), id: \.self) { PixelIcon(name: "hud_" + $0, size: 14) } }
                        Spacer(minLength: 0)
                        if m.shield > 0 {
                            PixelIcon(name: "hud_ward", size: 12)
                            Text("\(m.shield)").font(InnFont.ui(10, bold: true).monospacedDigit()).foregroundColor(HudColor.ward).fixedSize()
                        }
                        Text("\(m.hp)").font(InnFont.ui(12, bold: true).monospacedDigit()).foregroundColor(low ? Color(red: 1, green: 0.6, blue: 0.49) : Color(red: 0.875, green: 0.953, blue: 0.72)).fixedSize()
                    }
                    .frame(height: 14)
                    HudBar(track: "hud_hp_track", fill: low ? "hud_hp_low_fill" : "hud_hp_fill", ratio: hp, height: 8, ward: Double(m.shield) / Double(max(1, m.maxHp)))
                    ManaBar(ratio: Double(m.mana) / Double(max(1, m.manaMax)), ready: ready, dim: m.blink)
                }
            }
            note(m)
        }
        .saturation(m.alive ? 1 : 0.42)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(spoken(m, ready))
    }

    /// The upper half of the guest: at this size the face says who it is.
    @ViewBuilder private func portrait(_ m: BattleScene.PartySlot) -> some View {
        ZStack(alignment: .top) {
            Color(red: 0.224, green: 0.145, blue: 0.114)
            if let art = InnArt.guest(m.artId) {
                Image(uiImage: art).resizable().interpolation(.medium).scaledToFit().frame(height: 62).offset(y: 1).opacity(m.alive ? 1 : 0.55)
            }
        }
        .frame(width: 34, height: 34, alignment: .top).clipped()
        .overlay(NotchRect().stroke(Color(red: 0.56, green: 0.35, blue: 0.17), lineWidth: 1))
    }

    /// Trouble (or 거인 waiting for the boss) first, then the open bond, the wish, or the row.
    private func note(_ m: BattleScene.PartySlot) -> some View {
        let trouble = !m.alive ? "전투 불능" : (m.sealLeft > 0 ? "봉인 \(m.sealLeft)초" : (m.broke ? "방벽 파괴" : (m.holding ? "쿵! 아끼는 중" : "")))
        let place = m.artId.hasPrefix("innkeeper") ? (m.row == 0 ? "앞열 · 열쇠" : "뒷열 · 랜턴") : (m.row == 0 ? "앞열" : "뒷열")
        let text = !trouble.isEmpty ? trouble : (m.grown ? "인연 열림" : (m.wish.isEmpty ? place : m.wish))
        let icon = !trouble.isEmpty || m.wish.isEmpty && !m.grown ? nil : ["hud_mark", "hud_focus", "hud_bond"][m.wishStep]
        return HStack(spacing: 3) {
            if let icon { PixelIcon(name: icon, size: 13) }
            Text(text).font(InnFont.ui(10, bold: !trouble.isEmpty || m.wishStep > 0).monospacedDigit()).lineLimit(1).minimumScaleFactor(0.7).layoutPriority(1)
                .foregroundColor(!trouble.isEmpty ? HudColor.urgent : (m.wishStep > 0 ? HudColor.bond : HudColor.label))
            Spacer(minLength: 0)
            if trouble.isEmpty, icon != nil, m.wishFill > 0 {
                GeometryReader { g in
                    ZStack(alignment: .leading) {
                        Rectangle().fill(Color(red: 0.09, green: 0.043, blue: 0.063))
                        Rectangle().fill(Color(red: 0.88, green: 0.65, blue: 0.25)).frame(width: (g.size.width - 2) * CGFloat(m.wishFill), height: 3).offset(x: 1)
                    }
                }.frame(minWidth: 16, maxWidth: 64).frame(height: 5)
            }
        }
        .frame(height: 13)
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

/// The one place for words in a fight: our skills on a wooden tag, moves of the enemy on a red band that fills up.
struct CaptionView: View {
    let caption: BattleScene.Caption
    var body: some View {
        Group {
            if caption.kind == .move {
                VStack(spacing: 3) {
                    (Text(caption.text).font(InnFont.ui(14, bold: true)) + Text(caption.note.isEmpty ? "" : "  ·  " + caption.note).font(InnFont.ui(12, bold: true)))
                        .foregroundColor(Color(red: 1, green: 0.85, blue: 0.77)).lineLimit(1).minimumScaleFactor(0.8)
                    HudBar(track: "hud_boss_track", fill: "hud_boss_fill", ratio: caption.fill, height: 6)
                }
                .padding(.horizontal, 8).padding(.top, 4).padding(.bottom, 5).frame(width: 240)
                .background(NotchRect().fill(Color(red: 0.235, green: 0.04, blue: 0.055).opacity(0.94))).overlay(NotchRect().strokeBorder(Color(red: 0.79, green: 0.33, blue: 0.27), lineWidth: 1))
            } else {
                Text(caption.text).font(InnFont.ui(15, bold: true)).foregroundColor(caption.kind == .skill ? Color(red: 1, green: 0.914, blue: 0.66) : HudColor.text).lineLimit(1)
                    .padding(.horizontal, 16).frame(height: 28).background(Skin("ui_tag", inset: 5, mode: .stretch))
            }
        }
        .fixedSize().allowsHitTesting(false)
        .accessibilityElement(children: .ignore).accessibilityLabel((caption.kind == .move ? "적이 준비 중인 기술 " : "") + caption.text + (caption.note.isEmpty ? "" : ", " + caption.note))
    }
}

/// Red rim of the screen while a guest is about to fall. It breathes; with 동작 줄이기 it stays still.
struct DangerEdge: View {
    @AppStorage("inn.reduceMotion") private var reduceMotion = false
    @Environment(\.accessibilityReduceMotion) private var still
    @State private var deep = false
    private func side(_ from: UnitPoint, _ to: UnitPoint) -> some View {
        LinearGradient(colors: [Color(red: 0.85, green: 0.08, blue: 0.08), Color(red: 0.85, green: 0.08, blue: 0.08).opacity(0)], startPoint: from, endPoint: to)
    }
    var body: some View {
        ZStack {
            side(.leading, .trailing).frame(width: 46).frame(maxWidth: .infinity, alignment: .leading)
            side(.trailing, .leading).frame(width: 46).frame(maxWidth: .infinity, alignment: .trailing)
            side(.top, .bottom).frame(height: 26).frame(maxHeight: .infinity, alignment: .top)
        }
        .opacity(deep ? 0.6 : 0.25).ignoresSafeArea().allowsHitTesting(false).accessibilityHidden(true)
        .onAppear {
            guard !reduceMotion, !still else { return }
            withAnimation(.easeInOut(duration: 0.55).repeatForever(autoreverses: true)) { deep = true }
        }
    }
}
