import SpriteKit
import SwiftUI

/// One journey: night 1 (fixed slimes) -> reward -> maintenance -> doors -> night 2 -> ... -> night 3 with the Slime King.
/// Party is shaped only in the maintenance screen (guests join or are turned away, rows are swapped). No editing during a fight.
struct BattleScreen: View {
    let back: () -> Void
    var resume = false
    var test: TestStage? = nil          // opened from the test menu (TestMenu.swift)
    @State private var skipWaves = false // test menu: only the last wave of the first fight
    @StateObject private var battle = BattleScene(size: CGSize(width: 667, height: 375))
    @StateObject private var journey = JourneyState()
    @State private var showPause = false
    @State private var showOwned = false
    @State private var confirmQuit = false
    @State private var showSettings = false
    @AppStorage(InnSound.musicKey) private var musicOn = true
    @AppStorage(InnSound.effectsKey) private var effectsOn = true
    @AppStorage(InnHaptic.key) private var hapticOn = true
    @AppStorage(InnSound.sfxVolumeKey) private var sfxVol = 0.55
    @State private var openSynergy: String?
    @State private var doorLocked = false
    @State private var showJournal = false
    @State private var dive: DoorDiveRequest?
    @State private var showFirstRoom = false   // 첫 밤: 출발 전에 슬라임방 카드를 한 번 보여 준다
    @State private var prepareStep = 0   // 0 = 시작 손님 고르기, 1 = 첫 소품·출발
    private enum Hub { case home, shop, recruit, lineup }   // home = 아직 시작 전(허브 화면 없음)
    @State private var hub: Hub = .home
    @State private var newGuest: String?

    /// HUD 패널 배경 투명도(0=완전 투명). 글자·체력바는 불투명 유지, 캐릭터가 비쳐 보이게 낮춘다.
    private static let hudAlpha: Double = 0.38
    private let paper = Color(red: 0.95, green: 0.8, blue: 0.6)

    var body: some View {
        ZStack {
            SpriteView(scene: battle).ignoresSafeArea()
            if journey.step == .fight && battle.phase == .fight { hud }
            switch journey.step {
            case .prepare: prepare
            case .reward: reward
            case .maintenance: maintenance
            case .doors: doors
            case .event: eventView
            case .ended: ended
            case .fight: EmptyView()
            }
            if showFirstRoom { firstRoom }
            if showPause { pauseMenu }
            if let dive {
                DoorDive(request: dive) { self.dive = nil }.id(dive.id)
            }
            #if DEBUG
            if !journey.statDelta.isEmpty && journey.step != .fight {
                VStack { Spacer()
                    Text(journey.statDelta).font(.system(size: 13, weight: .bold)).foregroundColor(.white)
                        .padding(.horizontal, 12).padding(.vertical, 6).background(Color.black.opacity(0.75)).cornerRadius(8).padding(.bottom, 12)
                }.allowsHitTesting(false)
            }
            #endif
        }
        .background(Color.black)
        .onAppear {
            InnSound.music(.camp)
            battle.onFinish = { win, hp, hopes, wishes, progress in
                let curfew = battle.curfewWon
                DispatchQueue.main.asyncAfter(deadline: .now() + 1.6) { if curfew { journey.gold += 25 }; journey.fightEnded(win: win, hp: hp, hopes: hopes, wishes: wishes, progress: progress) }
            }
            if resume { journey.resume() }
            if let test { openTest(test) }
            if ProcessInfo.processInfo.arguments.contains("-autostart") { journey.startFight() }
        }
        .onChange(of: journey.step) { step in
            if step != .maintenance { hub = .home; newGuest = nil }
            if step == .fight {
                var encounter = JourneyState.encounter(night: journey.night, door: journey.door, level: journey.level)
                if skipWaves { skipWaves = false; encounter.waves = Array(encounter.waves.suffix(1)) }
                battle.start(party: journey.party, buffs: journey.effectiveBuffs, encounter: encounter, rules: Set(journey.ruleCards + journey.relics))
                InnSound.music(.battle)
            } else {
                InnSound.music(.camp)
            }
        }
        .onChange(of: battle.waveText) { text in
            if journey.step == .fight && battle.phase == .fight { InnSound.music(text.contains("보스") ? .boss : .battle) }
        }
    }

    private func openTest(_ stage: TestStage) {
        skipWaves = stage.lastWaveOnly
        switch stage {
        case .firstRelic: prepareStep = 1
        case .firstRoom: prepareStep = 1; showFirstRoom = true
        case .recruitFree, .recruitFull: hub = .recruit
        case .lineup: hub = .lineup
        case .shop, .shopPoor: hub = .shop
        default: break
        }
        journey.loadTest(stage)
        if TestMode.shotPanel == "pause" { DispatchQueue.main.asyncAfter(deadline: .now() + 2) { battle.togglePause(); showPause = true } }
    }

    // MARK: HUD
    private var hud: some View {
        VStack(spacing: 6) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("\(journey.night)/\(JourneyState.totalNights)번째 밤 · " + battle.waveText).font(.system(size: 13, weight: .bold))
                    if !battle.keeperText.isEmpty {
                        Text(battle.keeperText).font(.system(size: 11, weight: .semibold))
                            .foregroundColor(Color(red: 0.95, green: 0.8, blue: 0.6))
                    }
                    if !battle.chainText.isEmpty {
                        Text(battle.chainText).font(.system(size: 16, weight: .heavy)).foregroundColor(.orange)
                    }
                }
                Spacer()
                HStack(spacing: 8) {
                    Button { openPause() } label: {
                        Text("Ⅱ").font(.system(size: 14, weight: .heavy)).frame(width: 28, height: 28)
                            .frame(minWidth: 44, minHeight: 44).contentShape(Rectangle())
                    }.accessibilityLabel("일시정지")
                    Button { battle.toggleSpeed() } label: {
                        Text(battle.speedMultiplier == 1 ? "1x" : "2x").font(.system(size: 13, weight: .heavy)).frame(width: 36, height: 28)
                            .frame(minWidth: 44, minHeight: 44).contentShape(Rectangle())
                    }.accessibilityLabel("전투 속도 \(battle.speedMultiplier == 1 ? "1배" : "2배")")
                }
                .buttonStyle(.plain)
            }
            .overlay(alignment: .top) { bossBar }
            Spacer()
            // 하단: 칩 줄(인연 + 시너지) 바로 아래에 파티 4칸. 칩 상세는 칩 위로 뜬다.
            chipRow
            partyBar
        }
        .padding(.horizontal, 10).padding(.top, 10).padding(.bottom, 0).foregroundColor(.white)
    }

    /// 보스 HUD: 전장 상단 중앙, 폭 = 화면 48%(최대 245pt), 이름·현재/최대·방벽 + 6pt 체력바.
    @ViewBuilder private var bossBar: some View {
        if let b = battle.bossHUD {
            GeometryReader { g in
                let w = min(245, g.size.width * 0.48)
                VStack(spacing: 2) {
                    HStack(spacing: 4) {
                        Text(b.name).font(.system(size: 11, weight: .bold)).lineLimit(1)
                        Spacer(minLength: 0)
                        if b.shield > 0 {
                            Text("◈ \(b.shield)").font(.system(size: 11, weight: .bold).monospacedDigit())
                                .foregroundColor(Color(red: 0.35, green: 0.85, blue: 0.8))
                        }
                        Text("\(b.hp)/\(b.maxHp)").font(.system(size: 11).monospacedDigit())
                    }
                    ZStack(alignment: .leading) {
                        Capsule().fill(Color.white.opacity(0.15))
                        Capsule().fill(Color(red: 0.85, green: 0.3, blue: 0.25))
                            .frame(width: w * CGFloat(b.maxHp > 0 ? min(1, max(0, Double(b.hp) / Double(b.maxHp))) : 0))
                    }.frame(height: 6)
                }
                .frame(width: w)
                .frame(maxWidth: .infinity)
            }
            .frame(height: 34)
            .allowsHitTesting(false)
            .accessibilityElement(children: .combine)
            .accessibilityLabel("보스 \(b.name), 체력 \(b.hp) / \(b.maxHp)" + (b.shield > 0 ? ", 방벽 \(b.shield)" : ""))
        }
    }

    private var chipRow: some View {
        HStack(spacing: 6) {
            synergyChips(JourneyState.synergyProgress(for: journey.ids), lit: battle.litSynergies, compact: true)
            Spacer(minLength: 0)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    /// 하단 4칸: 이름·상태 / 체력·방벽 수치 / 4pt 체력 바. 바의 위치·크기는 상태와 무관하게 고정, 채움 비율만 바뀐다.
    private var partyBar: some View {
        HStack(spacing: 6) {
            ForEach(0..<4, id: \.self) { i in
                if i < battle.partyHUD.count {
                    let m = battle.partyHUD[i]
                    VStack(alignment: .leading, spacing: 2) {
                        HStack(spacing: 4) {
                            Text(m.name + " · " + (m.row == 0 ? "앞열" : "뒷열")).font(.system(size: 11, weight: .bold)).lineLimit(1)
                            Spacer(minLength: 0)
                            slotState(m)
                        }
                        HStack(spacing: 4) {
                            Text("\(m.hp)/\(m.maxHp)").font(.system(size: 11).monospacedDigit())
                            Spacer(minLength: 0)
                            if m.shield > 0 {
                                Text("◈ \(m.shield)").font(.system(size: 11, weight: .bold).monospacedDigit())
                                    .foregroundColor(Color(red: 0.35, green: 0.85, blue: 0.8))
                            }
                        }
                        GeometryReader { g in
                            ZStack(alignment: .leading) {
                                Capsule().fill(Color.white.opacity(0.15))
                                Capsule().fill(m.alive ? Color(red: 0.45, green: 0.8, blue: 0.4) : Color.gray)
                                    .frame(width: g.size.width * CGFloat(m.maxHp > 0 ? min(1, max(0, Double(m.hp) / Double(m.maxHp))) : 0))
                            }
                        }.frame(height: 4)
                        manaBar(m)
                    }
                    .opacity(m.alive ? 1 : 0.6)
                    .accessibilityElement(children: .combine)
                    .accessibilityLabel("\(m.name), \(m.row == 0 ? "앞열" : "뒷열"), 체력 \(m.hp) / \(m.maxHp), 마나 \(m.mana) / \(m.manaMax)" + (m.shield > 0 ? ", 방벽 \(m.shield)" : "") + (m.alive ? "" : ", 전투 불능"))
                } else {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("빈자리").font(.system(size: 11)).foregroundColor(.gray)
                        Text(" ").font(.system(size: 11))
                        Capsule().fill(Color.white.opacity(0.08)).frame(height: 4)
                        Capsule().fill(Color.white.opacity(0.08)).frame(height: 3)
                    }
                }
            }
        }
        .padding(.horizontal, 8).padding(.vertical, 5)
        .shadow(color: .black.opacity(0.8), radius: 1.5)
        .background(RoundedRectangle(cornerRadius: 8).fill(Color(red: 0.12, green: 0.08, blue: 0.05).opacity(Self.hudAlpha)))
        .overlay(RoundedRectangle(cornerRadius: 8).stroke(Color(red: 0.80, green: 0.62, blue: 0.28).opacity(0.45), lineWidth: 1))
        .frame(maxWidth: .infinity)
    }

    /// Right end of a slot: trouble first, otherwise the open bond or the wish progress.
    @ViewBuilder private func slotState(_ m: BattleScene.PartySlot) -> some View {
        if !m.alive || m.sealed || m.broke {
            Text(!m.alive ? "전투 불능" : (m.sealed ? "봉인" : "방벽 파괴")).font(.system(size: 10, weight: .bold)).foregroundColor(.orange)
        } else if m.grown {
            Text("인연").font(.system(size: 10, weight: .bold)).foregroundColor(Color(red: 0.96, green: 0.81, blue: 0.51))
        } else if !m.wish.isEmpty {
            Text(m.wish).font(.system(size: 10).monospacedDigit()).foregroundColor(paper.opacity(0.75)).lineLimit(1).minimumScaleFactor(0.8)
        }
    }

    private func manaBar(_ m: BattleScene.PartySlot) -> some View {
        let ratio = m.manaMax > 0 ? min(1, Double(m.mana) / Double(m.manaMax)) : 0
        return GeometryReader { g in
            ZStack(alignment: .leading) {
                Capsule().fill(Color.white.opacity(0.15))
                Capsule().fill(Color(red: 0.38, green: 0.62, blue: 0.98)).frame(width: g.size.width * CGFloat(ratio))
            }
        }.frame(height: 3)
    }

    // MARK: night 1 prepare (full screen: InnPrepareScreen in InnScreens.swift)
    private var prepare: some View {
        InnPrepareScreen(journey: journey, step: $prepareStep, back: back) {
            journey.visitors = []; showFirstRoom = true
        }
    }

    /// 첫 방 진입: 슬라임방 카드 1장. 누르면 열쇠구멍 전환 후 첫 밤 전투가 시작된다.
    private var firstRoom: some View {
        ZStack {
            Color.black.opacity(0.78).ignoresSafeArea()
            VStack(spacing: 10) {
                Text("첫 번째 방").font(.system(size: 22, weight: .heavy)).foregroundColor(paper)
                roomCard(name: "슬라임방", reward: "첫 밤 · 슬라임이 몰려온다", asset: "door_slime",
                         border: Color(red: 0.80, green: 0.62, blue: 0.28), badge: nil, label: "슬라임방. 첫 번째 방. 누르면 입장합니다") { rect in
                    guard dive == nil else { return }
                    dive = DoorDiveRequest(asset: "door_slime", rect: rect) { showFirstRoom = false; journey.startFight() }
                }
            }
        }
    }

    // MARK: reward (wish)
    private var reward: some View { RewardScreen(journey: journey) }

    // MARK: maintenance
    /// 밤 사이 강제 흐름: 영입(손님이 있을 때) → 배치 → 상점(열렸을 때) → 다음 밤. 허브 화면은 없다.
    @ViewBuilder private var maintenance: some View {
        switch hub {
        case .recruit: InnRecruitScreen(journey: journey, leave: { hub = .lineup }, onRecruited: { id in newGuest = id; hub = .lineup })
        case .lineup: InnLineupScreen(journey: journey, leave: { newGuest = nil; afterLineup() }, highlightId: newGuest,
                                      nextTitle: journey.shopOpen ? "상점으로" : "다음 밤")
        case .shop: InnShopScreen(journey: journey) { journey.openDoors() }
        default:
            Color.clear.onAppear { hub = journey.visitors.isEmpty ? .lineup : .recruit }
        }
    }

    private func afterLineup() {
        if journey.shopOpen { hub = .shop } else { journey.openDoors() }
    }

    // MARK: 수상한 문 event
    private var eventView: some View {
        card {
            if let e = journey.eventId.flatMap({ EventData.event($0) }) {
                Text("\(e.kind) · \(e.name)").font(.system(size: 20, weight: .heavy))
                Text(e.text).font(.system(size: 13)).multilineTextAlignment(.center)
                if let r = journey.eventResult {
                    Text(r).font(.system(size: 13, weight: .bold)).foregroundColor(paper).multilineTextAlignment(.center)
                    Button("다음 문으로") { journey.finishEvent() }.buttonStyle(.borderedProminent).tint(.brown)
                } else {
                    ForEach(e.options) { o in
                        Button(o.text) { journey.chooseEvent(o) }
                            .buttonStyle(.borderedProminent).tint(.brown).disabled(!journey.eventEnabled(o))
                    }
                }
                Text("보유 \(journey.gold)G").font(.system(size: 13, weight: .bold)).foregroundColor(.gray)
            } else {
                Button("다음 문으로") { journey.finishEvent() }.buttonStyle(.borderedProminent).tint(.brown)
            }
        }
    }

    /// Party is full: choose who makes room. The innkeeper is mandatory and is not offered.
    // MARK: doors
    private var doors: some View {
        card {
            Text(journey.night == 1 ? "첫 번째 분기" : "문을 고르세요").font(.system(size: 22, weight: .heavy))
            Text("\(journey.night + 1)번째 밤으로 이어지는 문입니다. 무엇이 기다리는지 보고 고르세요.").font(.system(size: 12))
            HStack(spacing: 10) {
                ForEach(journey.doors) { d in doorCard(d) }
            }
        }
    }

    /// 방 카드 (docs/room-card-preview/HANDOFF.md): 문 원화 전체(문틀~문턱) + 방 이름 16pt + 보상 12pt.
    /// 일반 = 황동, 정예 = 붉은 테두리, 문지기 = 밝은 황동. 첫 탭만 받고 다음 화면까지 추가 입력을 막는다.
    private func doorCard(_ d: JourneyDoor) -> some View {
        let art = d.bossOf ?? d.kind
        // 촛불방은 원화 제작 전까지 슬라임방 원화를 임시로 쓴다 (배지로 명시). 원화가 오면 이 한 줄만 바꾼다.
        let isRestTemp = d.kind == .rest
        let asset = isRestTemp ? "door_slime" : "door_\(art.rawValue)"
        let border: Color = d.elite != nil ? Color(red: 0.75, green: 0.2, blue: 0.18)
            : d.kind == .guardian ? Color(red: 0.95, green: 0.8, blue: 0.45) : Color(red: 0.80, green: 0.62, blue: 0.28)
        return roomCard(name: d.name, reward: d.reward, asset: asset, border: border,
                        badge: isRestTemp ? "촛불방 · 임시 이미지" : nil, extra: journey.foePreview(d),
                        label: "\(d.name). \(d.reward). \(d.hint)") { rect in
            guard !doorLocked, dive == nil else { return }
            doorLocked = true
            dive = DoorDiveRequest(asset: asset, rect: rect) { journey.choose(d); doorLocked = false }
        }
    }

    /// 방 카드 공통 틀. 탭하면 문 그림의 화면 위치(카드 안쪽 6pt, 정사각형)를 넘겨 준다. 그 문의 열쇠구멍으로 들어간다.
    private func roomCard(name: String, reward: String, asset: String, border: Color, badge: String?, extra: String? = nil,
                          label: String, tap: @escaping (CGRect) -> Void) -> some View {
        let hasArt = UIImage(named: asset) != nil
        return GeometryReader { g in
            let f = g.frame(in: .global)
            Button { tap(CGRect(x: f.minX + 6, y: f.minY + 6, width: f.width - 12, height: f.width - 12)) } label: { cardBody(name, reward, asset, hasArt, border, badge, extra) }
                .buttonStyle(.plain)
        }
        .frame(width: 160, height: extra == nil ? 214 : 230)
        .accessibilityLabel(label)
    }

    private func cardBody(_ name: String, _ reward: String, _ asset: String, _ hasArt: Bool, _ border: Color, _ badge: String?, _ extra: String?) -> some View {
        VStack(spacing: 4) {
            Group {
                if hasArt { Image(asset).resizable().aspectRatio(1, contentMode: .fit) }
                else { Color.black.opacity(0.3).aspectRatio(1, contentMode: .fit) }
            }
            .overlay(alignment: .top) {
                if let badge {
                    Text(badge).font(.system(size: 11, weight: .bold)).foregroundColor(paper)
                        .padding(.horizontal, 6).padding(.vertical, 2).background(Capsule().fill(Color.black.opacity(0.7))).padding(.top, 4)
                }
            }
            .clipShape(RoundedRectangle(cornerRadius: 8))
            Text(name).font(.system(size: 16, weight: .bold)).foregroundColor(paper).lineLimit(1).minimumScaleFactor(0.7)
            Text(reward).font(.system(size: 12)).foregroundColor(paper.opacity(0.85)).multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
            if let extra { Text(extra).font(.system(size: 11)).foregroundColor(.cyan) }
        }
        .padding(6).frame(width: 160)
        .background(RoundedRectangle(cornerRadius: 8).fill(Color.black.opacity(0.35)))
        .overlay(RoundedRectangle(cornerRadius: 8).stroke(border, lineWidth: 1.5))
    }

    // MARK: end of run (docs/journey-summary-preview)
    private var ended: some View {
        let kind = journey.endKind
        let meta = MetaProgress.load()
        let accent: Color = kind == .cleared ? Color(red: 0.95, green: 0.80, blue: 0.53) : kind == .defeated ? Color(red: 0.91, green: 0.68, blue: 0.63) : Color(red: 0.77, green: 0.80, blue: 0.75)
        let label = kind == .cleared ? "클리어" : kind == .defeated ? "패배" : "포기"
        let title = kind == .cleared ? "새벽이 밝았습니다" : kind == .defeated ? "등불이 꺼졌습니다" : "등불을 거두었습니다"
        let sub = kind == .cleared ? "새벽 문 수호자를 쓰러뜨렸습니다. (\(JourneyState.clearCount)번째 아침)"
            : kind == .defeated ? "\(journey.endNight)번째 밤 · 파티가 쓰러졌습니다." : "\(journey.endNight)번째 밤 · 여정을 포기했습니다."
        let beaten = journey.nightsBeaten
        let brass = Color(red: 0.62, green: 0.47, blue: 0.29)
        let cream = Color(red: 0.96, green: 0.90, blue: 0.82)
        return GeometryReader { g in
            ZStack {
                LinearGradient(colors: [Color(red: 0.08, green: 0.05, blue: 0.04), Color(red: 0.08, green: 0.05, blue: 0.04).opacity(0.94)], startPoint: .leading, endPoint: .trailing).ignoresSafeArea()
                VStack(spacing: 9) {
                    Text("여정 결산").font(.system(size: 15, weight: .bold)).foregroundColor(Color(red: 0.89, green: 0.78, blue: 0.62))
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .overlay(Rectangle().fill(brass.opacity(0.4)).frame(height: 1), alignment: .bottom).accessibilityAddTraits(.isHeader)
                    HStack(spacing: 12) {
                        endScene(kind: kind, label: label, title: title, sub: sub, accent: accent)
                            .frame(maxWidth: .infinity, maxHeight: .infinity)
                        ScrollView {
                            VStack(alignment: .leading, spacing: 8) {
                                HStack(alignment: .firstTextBaseline) {
                                    Text("넘긴 밤").font(.system(size: 14, weight: .bold)).foregroundColor(cream)
                                    Spacer()
                                    (Text("\(beaten)").font(.system(size: 25, weight: .bold)) + Text(" / 12").font(.system(size: 14)).foregroundColor(Color(red: 0.87, green: 0.78, blue: 0.64)))
                                        .foregroundColor(Color(red: 0.96, green: 0.84, blue: 0.60)).monospacedDigit()
                                }
                                HStack(spacing: 8) {
                                    ForEach(0..<3, id: \.self) { zone in
                                        HStack(spacing: 3) {
                                            ForEach(1...4, id: \.self) { i in
                                                RoundedRectangle(cornerRadius: 2).fill(zone * 4 + i <= beaten ? Color(red: 0.88, green: 0.68, blue: 0.40) : Color(red: 0.12, green: 0.08, blue: 0.06))
                                                    .frame(height: 7).overlay(RoundedRectangle(cornerRadius: 2).stroke(Color(red: 0.58, green: 0.45, blue: 0.30), lineWidth: 1))
                                            }
                                        }
                                    }
                                }.accessibilityHidden(true)
                                Rectangle().fill(Color(red: 0.82, green: 0.66, blue: 0.46).opacity(0.32)).frame(height: 1).padding(.top, 4)
                                HStack(alignment: .firstTextBaseline) {
                                    Text("획득 평판").font(.system(size: 14, weight: .bold)).foregroundColor(cream)
                                    Spacer()
                                    Text("+\(journey.repGain)").font(.system(size: 25, weight: .bold)).monospacedDigit().foregroundColor(Color(red: 0.96, green: 0.84, blue: 0.60))
                                }
                                Text("누적 \(meta.reputation)" + (meta.nextTier.map { " · 다음 단계 \($0)" } ?? "")).font(.system(size: 12)).foregroundColor(Color(red: 0.92, green: 0.83, blue: 0.71))
                                if let t = journey.newTiers.max() { Text("평판 \(t)단계 도달").font(.system(size: 12, weight: .semibold)).foregroundColor(Color(red: 0.96, green: 0.84, blue: 0.60)) }
                            }.padding(12).frame(maxWidth: .infinity, alignment: .leading)
                        }
                        .background(RoundedRectangle(cornerRadius: 8).fill(Color(red: 0.24, green: 0.16, blue: 0.11)))
                        .overlay(RoundedRectangle(cornerRadius: 8).stroke(brass.opacity(0.6), lineWidth: 1))
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                    }
                    HStack(spacing: 8) {
                        Button("여정 기록") { showJournal = true }
                            .font(.system(size: 14, weight: .bold)).foregroundColor(cream).underline().frame(minWidth: 44, minHeight: 44)
                        Spacer()
                        Button("타이틀로") { back() }
                            .font(.system(size: 14, weight: .bold)).foregroundColor(cream).padding(.horizontal, 12).frame(minHeight: 44)
                            .background(RoundedRectangle(cornerRadius: 6).fill(Color(red: 0.18, green: 0.13, blue: 0.09)))
                            .overlay(RoundedRectangle(cornerRadius: 6).stroke(brass, lineWidth: 1))
                        Button("새 여정") { journey.reset() }
                            .font(.system(size: 14, weight: .bold)).foregroundColor(Color(red: 0.12, green: 0.08, blue: 0.04)).padding(.horizontal, 14).frame(minHeight: 44)
                            .background(RoundedRectangle(cornerRadius: 6).fill(accent))
                    }
                }
                .padding(.horizontal, max(14, g.safeAreaInsets.leading, g.safeAreaInsets.trailing)).padding(.top, 12).padding(.bottom, max(10, g.safeAreaInsets.bottom))
                if showJournal { journalPanel(cream: cream, brass: brass) }
            }
        }
    }

    private func endScene(kind: JourneyState.EndKind, label: String, title: String, sub: String, accent: Color) -> some View {
        ZStack(alignment: .bottomLeading) {
            Color(red: 0.13, green: 0.09, blue: 0.06)
            GeometryReader { g in
                if kind == .forfeited, let art = PixelArt.cgImage("title_v5") {
                    Image(decorative: art, scale: 1).interpolation(.none).resizable().scaledToFill()
                        .frame(width: g.size.width, height: g.size.height).clipped().saturation(0.68).brightness(-0.18)
                } else {
                    Image(kind == .cleared ? "door_dawn" : "door_abyss").resizable().scaledToFill()
                        .frame(width: g.size.width, height: g.size.height).clipped().saturation(kind == .defeated ? 0.68 : 1)
                }
            }
            LinearGradient(colors: [Color(red: 0.09, green: 0.06, blue: 0.03).opacity(0), Color(red: 0.09, green: 0.06, blue: 0.04).opacity(0.47), Color(red: 0.09, green: 0.06, blue: 0.04).opacity(0.98)], startPoint: UnitPoint(x: 0.5, y: 0.24), endPoint: .bottom)
            VStack(alignment: .leading, spacing: 4) {
                Text(label).font(.system(size: 12, weight: .bold)).foregroundColor(accent)
                Text(title).font(.system(size: 29, weight: .bold, design: .serif)).foregroundColor(Color(red: 0.96, green: 0.90, blue: 0.82)).minimumScaleFactor(0.6).lineLimit(2)
                Text(sub).font(.system(size: 13)).foregroundColor(Color(red: 0.93, green: 0.86, blue: 0.76))
            }.padding(15).shadow(color: .black.opacity(0.8), radius: 2, y: 2)
        }
        .clipShape(RoundedRectangle(cornerRadius: 8))
        .overlay(RoundedRectangle(cornerRadius: 8).stroke(Color(red: 0.62, green: 0.47, blue: 0.29).opacity(0.6), lineWidth: 1))
        .accessibilityElement(children: .combine)
    }

    private func journalPanel(cream: Color, brass: Color) -> some View {
        ZStack {
            Color.black.opacity(0.72).ignoresSafeArea().onTapGesture { showJournal = false }
            VStack(spacing: 8) {
                HStack {
                    Text("여정 기록").font(.system(size: 16, weight: .bold)).foregroundColor(cream).accessibilityAddTraits(.isHeader)
                    Spacer()
                    Button("닫기") { showJournal = false }.font(.system(size: 14, weight: .bold)).foregroundColor(cream)
                        .padding(.horizontal, 12).frame(minHeight: 44)
                        .overlay(RoundedRectangle(cornerRadius: 6).stroke(brass, lineWidth: 1))
                }
                ScrollView {
                    VStack(alignment: .leading, spacing: 6) {
                        ForEach(Array(journey.log.enumerated()), id: \.offset) { Text($0.element).font(.system(size: 13)).foregroundColor(cream).frame(maxWidth: .infinity, alignment: .leading) }
                    }
                }
            }
            .padding(14).frame(maxWidth: 420, maxHeight: 300)
            .background(RoundedRectangle(cornerRadius: 10).fill(Color(red: 0.15, green: 0.10, blue: 0.07)))
            .overlay(RoundedRectangle(cornerRadius: 10).stroke(brass, lineWidth: 1))
        }
    }

    // MARK: parts
    /// Chips: name only. Active = brass, inactive = dim. Press and hold shows the overlay; release hides it.
    private func synergyChips(_ list: [JourneyState.SynProgress], lit fired: Set<String> = [], compact: Bool = false) -> some View {
        let brass = Color(red: 0.80, green: 0.62, blue: 0.28)
        return HStack(spacing: 4) {
            ForEach(list) { s in
                let flash = fired.contains(s.name)
                Text(s.label)
                    .font(.system(size: compact ? 11 : 12, weight: s.lit ? .heavy : .regular))
                    .foregroundColor(s.lit ? Color(red: 0.12, green: 0.08, blue: 0.04) : .white)
                    .padding(.horizontal, 8).padding(.vertical, 4)
                    .background(Capsule().fill(s.lit ? brass.opacity(flash ? 1 : 0.9) : Color.white.opacity(0.08)))
                    .overlay(Capsule().stroke(s.lit ? brass : Color.gray.opacity(0.4), lineWidth: 1))
                    .opacity(s.lit ? 1 : 0.6)
                    .scaleEffect(flash ? 1.12 : 1)
                    .animation(.easeOut(duration: 0.25), value: flash)
                    .contentShape(Rectangle())
                    .gesture(DragGesture(minimumDistance: 0)
                        .onChanged { _ in if openSynergy != s.name { openSynergy = s.name } }
                        .onEnded { _ in openSynergy = nil })
                    .overlay(alignment: .bottomLeading) {
                        if openSynergy == s.name {
                            // 화면 가장자리 보정: 칩의 전역 좌표로 패널(190pt)이 좌우 8pt 안쪽에 머물도록 x를 민다.
                            GeometryReader { g in
                                let minX = g.frame(in: .global).minX
                                let w = UIScreen.main.bounds.width
                                let dx = max(8 - minX, min(0, w - 8 - 190 - minX))
                                Text(s.name + " · " + s.text)
                                    .font(.system(size: 11)).foregroundColor(paper)
                                    .padding(8).frame(width: 190, alignment: .leading)
                                    .background(RoundedRectangle(cornerRadius: 8).fill(Color.black.opacity(0.92)))
                                    .overlay(RoundedRectangle(cornerRadius: 8).stroke(brass, lineWidth: 1))
                                    .fixedSize(horizontal: false, vertical: true)
                                    .offset(x: dx, y: -30).allowsHitTesting(false)
                                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottomLeading)
                            }
                        }
                    }
                    .zIndex(openSynergy == s.name ? 1 : 0)
            }
        }
    }

    private func card<C: View>(@ViewBuilder _ content: @escaping () -> C) -> some View {
        ZStack {
            Color.black.opacity(0.78).ignoresSafeArea()
            // Landscape screens are short: scroll when the card is taller than the screen, centre it otherwise.
            GeometryReader { proxy in
                ScrollView(.vertical, showsIndicators: true) {
                    VStack(spacing: 9) { content() }
                        .padding(18).frame(maxWidth: 640).foregroundColor(.white)
                        .background(RoundedRectangle(cornerRadius: 10).fill(Color(red: 0.10, green: 0.08, blue: 0.15)))
                        .padding(.vertical, 8)
                        .frame(maxWidth: .infinity, minHeight: proxy.size.height)
                }
            }
        }
    }

    // MARK: pause menu
    private var pauseMenu: some View {
        let wood = Color(red: 0.16, green: 0.10, blue: 0.06)
        let brass = Color(red: 0.80, green: 0.62, blue: 0.28)
        return ZStack {
            Color.black.opacity(0.7).ignoresSafeArea()
            ViewThatFits(in: .vertical) {
                pausePanelBody(brass: brass)
                ScrollView { pausePanelBody(brass: brass) }
            }
            .frame(width: 300).frame(maxHeight: 340).foregroundColor(.white)
            .background(RoundedRectangle(cornerRadius: 10).fill(wood))
            .overlay(RoundedRectangle(cornerRadius: 10).stroke(brass, lineWidth: 1))
            if showOwned { OwnedItemsPanel(journey: journey) { showOwned = false } }
        }
    }

    private func pausePanelBody(brass: Color) -> some View {
                VStack(spacing: 10) {
                    Text(confirmQuit ? "여정을 포기할까요?" : showSettings ? "설정" : "일시정지").font(.system(size: 22, weight: .heavy))
                    if confirmQuit {
                        Text("이번 여정은 종료되며 이어할 수 없습니다. 이전에 얻은 평판은 유지됩니다. 포기하면 여정 결산으로 이동합니다.")
                            .font(.system(size: 12)).multilineTextAlignment(.center)
                        Button("돌아가기") { confirmQuit = false }.buttonStyle(.borderedProminent).tint(.brown)
                            .frame(minHeight: 44)
                        Button("여정 포기") { showPause = false; confirmQuit = false; journey.forfeit() }
                            .buttonStyle(.plain).font(.system(size: 13)).foregroundColor(.gray).frame(minHeight: 44)
                    } else if showSettings {
                        Toggle("배경 음악", isOn: $musicOn).toggleStyle(.switch)
                            .onChange(of: musicOn) { _ in InnSound.refreshMusic() }
                        Toggle("효과음", isOn: $effectsOn).toggleStyle(.switch)
                        Slider(value: $sfxVol, in: 0.1...1).disabled(!effectsOn)
                        Toggle("진동", isOn: $hapticOn).toggleStyle(.switch)
                        Button("뒤로") { showSettings = false }.buttonStyle(.bordered).tint(brass).frame(minHeight: 44)
                    } else {
                        Text("\(journey.night)/\(JourneyState.totalNights)번째 밤").font(.system(size: 12)).foregroundColor(paper)
                        HStack(spacing: 16) {
                            Button("계속하기") { closePause() }.buttonStyle(.borderedProminent).tint(brass)
                            Button("설정") { showSettings = true }.buttonStyle(.bordered).tint(brass)
                            Button("가진 것") { showOwned = true }.buttonStyle(.bordered).tint(brass)
                        }.frame(minHeight: 44)
                        Divider().background(brass.opacity(0.5))
                        HStack { Spacer()
                            Button("전투 나가기") { confirmQuit = true }
                                .buttonStyle(.plain).font(.system(size: 13)).foregroundColor(.gray).frame(minHeight: 44)
                        }
                    }
                }
                .padding(20)
    }

    private func openPause() { if !battle.halted { battle.togglePause() }; confirmQuit = false; showSettings = false; showPause = true }
    private func closePause() { if battle.halted { battle.togglePause() }; showPause = false; confirmQuit = false; showSettings = false }
}

/// Title -> game: the camera dives into the keyhole of the door, the night world behind it turns into pixels,
/// then fades to black. About 1.5 s, cannot be skipped. `done` is called once, at the very end.
struct KeyholeTransition: View {
    let done: () -> Void
    @State private var start = Date()
    @State private var finished = false

    private static let hole = CGPoint(x: 0.607, y: 0.452)            // keyhole position inside the 1848 x 851 key art
    private static let zoomTime = 0.8, pixelTime = 0.5, fadeTime = 0.2
    private static let zoom: CGFloat = 14
    private static let pixelWidths = [120, 76, 48, 30]

    /// The part of the art that fills the screen at the end of the dive, drawn with fewer and fewer pixels.
    private static func pixelFrames(_ art: CGImage, aspect: CGFloat, scale: CGFloat) -> [CGImage] {
        let srcW = CGFloat(art.width), srcH = CGFloat(art.height)
        let cw = srcW / scale, ch = cw / aspect
        let rect = CGRect(x: hole.x * srcW - cw / 2, y: hole.y * srcH - ch / 2, width: cw, height: ch).integral
        guard let crop = art.cropping(to: rect) else { return [] }
        return pixelWidths.compactMap { w in
            let h = max(1, Int(CGFloat(w) / aspect))
            guard let ctx = CGContext(data: nil, width: w, height: h, bitsPerComponent: 8, bytesPerRow: 0,
                                      space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else { return nil }
            ctx.interpolationQuality = .medium
            ctx.draw(crop, in: CGRect(x: 0, y: 0, width: w, height: h))
            return ctx.makeImage()
        }
    }

    var body: some View {
        GeometryReader { proxy in
            let ins = proxy.safeAreaInsets
            let fullW = proxy.size.width + ins.leading + ins.trailing
            let fullH = proxy.size.height + ins.top + ins.bottom
            let unit = min(fullW / TitleKeyhole.gridW, fullH / TitleKeyhole.gridH)     // same placement as the title
            let art = PixelArt.cgImage("title_v5")
            let imgW = TitleKeyhole.gridW * unit, imgH = TitleKeyhole.gridH * unit
            let x0 = (fullW - imgW) / 2, y0 = (fullH - imgH) / 2
            let kh = CGPoint(x: x0 + Self.hole.x * imgW, y: y0 + Self.hole.y * imgH)
            let frames = art.map { Self.pixelFrames($0, aspect: fullW / fullH, scale: Self.zoom * imgW / CGFloat($0.width)) } ?? []
            TimelineView(.animation) { timeline in
                let t = timeline.date.timeIntervalSince(start)
                ZStack {
                    Color.black
                    if t < Self.zoomTime || frames.isEmpty, let art {
                        let p = min(1, t / Self.zoomTime), e = p * p * p            // slow start, fast dive
                        let s = pow(Self.zoom, e)
                        Image(decorative: art, scale: 1).interpolation(.high).resizable()
                            .frame(width: imgW, height: imgH)
                            .position(x: x0 + imgW / 2, y: y0 + imgH / 2)
                            .scaleEffect(s, anchor: UnitPoint(x: kh.x / fullW, y: kh.y / fullH))
                            .offset(x: (fullW / 2 - kh.x) * e, y: (fullH / 2 - kh.y) * e)
                    } else if !frames.isEmpty {
                        let step = min(frames.count - 1, Int((t - Self.zoomTime) / (Self.pixelTime / Double(frames.count))))
                        Image(decorative: frames[max(0, step)], scale: 1).interpolation(.none).resizable()
                            .frame(width: fullW, height: fullH)
                            .opacity(t < Self.zoomTime + Self.pixelTime ? 1 : max(0, 1 - (t - Self.zoomTime - Self.pixelTime) / Self.fadeTime))
                    }
                }
                .frame(width: fullW, height: fullH)
                .onChange(of: t > Self.zoomTime + Self.pixelTime + Self.fadeTime) { over in
                    if over && !finished { finished = true; done() }
                }
            }
            .frame(width: fullW, height: fullH)
            .ignoresSafeArea()
        }
        .background(Color.black.ignoresSafeArea())
        .onAppear { start = Date(); InnSound.play("welcome", volume: 0.7) }
        .allowsHitTesting(true)
    }
}


/// Full-body waiting pose (idle cut 0/1 alternating) for recruit candidates. Never cropped: scaledToFit inside a fixed box, feet on the bottom edge.
struct GuestIdleSprite: View {
    let id: String
    var height: CGFloat = 112

    var body: some View {
        TimelineView(.periodic(from: .now, by: 0.6)) { ctx in
            let frame = Int(ctx.date.timeIntervalSinceReferenceDate / 0.6) % 2
            ZStack(alignment: .bottom) {
                Ellipse().fill(Color(red: 1, green: 0.85, blue: 0.5).opacity(0.22)).frame(width: height * 0.7, height: height * 0.12)   // footlight, not a frame
                if let img = InnArt.image("b_\(id)_idle_\(frame)") {
                    Image(uiImage: img).interpolation(.none).resizable().scaledToFit().frame(width: height * 0.9, height: height)
                } else {
                    Color.clear.frame(width: height * 0.9, height: height)
                }
            }
        }
        .frame(width: height * 0.9, height: height)
    }
}
