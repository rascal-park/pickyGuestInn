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
    @State private var showGuests = false     // GuestBoard: from the party cards or the pause menu
    @State private var confirmQuit = false
    @State private var showSettings = false
    @State private var openSynergy: String?
    @State private var doorLocked = false
    @State private var showJournal = false
    @State private var endLines: [InnTalk.Line] = []      // said on the last screen
    @State private var dive: DoorDiveRequest?
    @State private var showFirstRoom = false   // 첫 밤: 출발 전에 슬라임방 카드를 한 번 보여 준다
    @State private var prepareStep = 0   // 0 = 시작 손님 고르기, 1 = 첫 소품, 2 = 배치·출발
    private enum Hub { case home, shop, recruit, lineup }   // home = 아직 시작 전(허브 화면 없음)
    @State private var hub: Hub = .home
    @State private var newGuest: String?
    @StateObject private var guide = TutorialGuide()     // 첫 판 안내 (TutorialCoach.swift)
    @State private var screenWindow = false              // a window of the screen is open (TutorialQuietKey): no spotlight over it

    private let paper = Color(red: 0.95, green: 0.8, blue: 0.6)

    var body: some View {
        ZStack {
            SpriteView(scene: battle).ignoresSafeArea()
            if journey.step == .fight && battle.phase == .fight {
                if battle.partyHUD.contains(where: { $0.alive && CGFloat($0.hp) <= CGFloat($0.maxHp) * BattleScene.lowHp }) { DangerEdge().transition(.opacity) }
                hud
            }
            else if journey.step == .fight, let l = battle.line {       // last words after the win: the rest of the HUD is gone
                VStack { Spacer(); bossLine(l) }.padding(.bottom, 40).foregroundColor(.white)
            }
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
            if showGuests {
                GuestBoard(party: journey.party.map { battle.memberNow($0) },
                           tonight: { id in battle.partyHUD.first(where: { $0.name == innDisplayName(id) })?.wish }, close: closeGuests)
            }
            if let dive {
                DoorDive(request: dive) { self.dive = nil }.id(dive.id)
            }
            #if DEBUG
            if !journey.statDelta.isEmpty && journey.step != .fight {
                VStack {          // top bar, between the title and the gold: the bottom belongs to the buttons
                    Text(journey.statDelta).font(InnFont.ui(13, bold: true)).foregroundColor(.white)
                        .padding(.horizontal, 12).padding(.vertical, 6).background(Color.black.opacity(0.75)).cornerRadius(8).padding(.top, 8)
                    Spacer()
                }.allowsHitTesting(false)
            }
            #endif
        }
        .onPreferenceChange(TutorialQuietKey.self) { screenWindow = $0 }
        .overlayPreferenceValue(TutorialTargetsKey.self) { targets in coachLayer(targets) }
        .background(Color.black)
        .onAppear {
            if journey.step == .fight { InnSound.music(.camp) } else { innMusic() }
            battle.onFinish = { win, hp, hopes, wishes, progress in
                let extra = (battle.curfewWon ? 40 : 0) + battle.tipGold + battle.strongGold
                if win { CodexRecord.beat(battle.metFoes) }
                journey.lastKiller = battle.lastKiller
                DispatchQueue.main.asyncAfter(deadline: .now() + battle.partingTime) { if win { journey.gold += extra }; journey.fightEnded(win: win, hp: hp, hopes: hopes, wishes: wishes, progress: progress) }
            }
            if resume { journey.resume() } else if test == nil { journey.reset(tutorial: TutorialFlow().enabled) }
            if let test { openTest(test) }
            if ProcessInfo.processInfo.arguments.contains("-autostart") { journey.startFight() }
        }
        .onChange(of: coachHoldsFight) { hold in      // the guide window stops the fight; 알겠어요 or 건너뛰기 lets it go on
            if hold { if !battle.halted { battle.togglePause() } }
            else if battle.halted && !showPause && !showGuests && journey.step == .fight { battle.togglePause() }
        }
        .onChange(of: prepareStep) { s in if s != 0 { guide.complete(.pickGuests) } }
        .onChange(of: journey.step) { step in
            teachAfter(step)
            guide.closeTip()      // a tip belongs to the screen it came on
            DispatchQueue.main.async { offerTip() }
            if step != .maintenance { hub = .home; newGuest = nil }
            if step == .ended {
                endLines = journey.endTalk()
                if journey.cleared { InnSound.play("clear", volume: 0.8) } else if journey.endKind == .forfeited { InnSound.play("fail", volume: 0.8) }      // a lost fight has already said so
                if journey.lanternGain > 0 { DispatchQueue.main.asyncAfter(deadline: .now() + (journey.cleared ? 2 : 1.2)) { if journey.step == .ended { InnSound.play("lantern", volume: 0.6) } } }
            }
            if step == .fight { beginFight() } else { innMusic() }
        }
        .onChange(of: journey.retries) { _ in if journey.step == .fight { beginFight() } }
        .onChange(of: hub) { _ in innMusic(); guide.closeTip(); DispatchQueue.main.async { offerTip() } }
        .onChange(of: guide.current) { _ in DispatchQueue.main.async { offerTip() } }      // a tip that waited for the guide step
        .onChange(of: journey.rewardOptions) { _ in DispatchQueue.main.async { offerTip() } }
        .onChange(of: battle.waveText) { _ in
            if journey.step == .fight && battle.phase == .fight { InnSound.music(.battle) }
        }
    }

    private func beginFight() {
        var encounter = JourneyState.encounter(night: journey.night, door: journey.door, level: journey.level)
        if skipWaves { skipWaves = false; encounter.waves = Array(encounter.waves.suffix(1)) }
        var rules = Set(journey.ruleCards + journey.relics)
        #if DEBUG
        rules.formUnion((UserDefaults.standard.string(forKey: "inn.testRules") ?? "").split(separator: ",").map(String.init))      // `-inn.testRules pc_fan,e_gatekey` with a test screen
        #endif
        let guarded = !TestMode.on && journey.guardsThisNight && TutorialFlow().guardsNight(journey.night, level: journey.level)
        battle.start(party: journey.party, buffs: journey.effectiveBuffs, encounter: encounter, rules: rules, gifts: journey.giftPower, guarded: guarded)
        InnSound.music(.battle)
    }

    /// The song of the screen outside a fight: the shop, the stranger at the door, and the two endings have their own.
    private func innMusic() {
        switch journey.step {
        case .fight: return
        case .ended: InnSound.music(journey.cleared ? .clear : .fail)
        case .event: InnSound.music(.event)
        case .maintenance where hub == .shop: InnSound.music(.shop)
        default: InnSound.music(.camp)
        }
    }

    private func openTest(_ stage: TestStage) {
        skipWaves = stage.lastWaveOnly
        switch stage {
        case .firstRelic: prepareStep = 1
        case .firstRoom: prepareStep = 1; showFirstRoom = true
        case .firstLineup: prepareStep = 2
        case .recruitFree, .recruitFull: hub = .recruit
        case .lineup: hub = .lineup
        case .shop, .shopPoor: hub = .shop
        default: break
        }
        journey.loadTest(stage)
        if TestMode.shotPanel == "guests" { DispatchQueue.main.asyncAfter(deadline: .now() + 2) { openGuests() } }
        if TestMode.shotPanel == "synergy" { openSynergy = "불씨" }
        if ["pause", "quit", "set"].contains(TestMode.shotPanel ?? "") { DispatchQueue.main.asyncAfter(deadline: .now() + 2) { battle.togglePause(); showPause = true }; confirmQuit = TestMode.shotPanel == "quit"; showSettings = TestMode.shotPanel == "set" }
    }

    // MARK: HUD
    private var hud: some View {
        VStack(spacing: 6) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("\(journey.night)/\(JourneyState.totalNights)번째 밤" + (battle.waveNote.isEmpty ? "" : " · " + battle.waveNote)).font(InnFont.ui(12, bold: true))
                    if !battle.chainText.isEmpty {
                        Text(battle.chainText).font(InnFont.ui(16, bold: true)).foregroundColor(.orange)
                    }
                }
                .frame(maxWidth: battle.bossHUD == nil ? .infinity : 190, alignment: .leading)      // the boss bar owns the centre
                .shadow(color: .black, radius: 1).shadow(color: .black.opacity(0.8), radius: 2)
                Spacer()
                HStack(spacing: 8) {
                    // UI 시트 1 (assets/ui/kit/kit_pause, kit_play, kit_ff: 27 x 26 dots, 1.5 pt a dot = 40 pt)
                    Button { InnSound.play("tap", volume: 0.6); openPause() } label: {
                        PixelImage(name: "kit_pause", unit: 1.5)
                            .frame(minWidth: 44, minHeight: 44).contentShape(Rectangle())
                    }.accessibilityLabel("일시정지")
                    Button { InnSound.play("tap", volume: 0.6); battle.toggleSpeed() } label: {
                        PixelImage(name: battle.speedMultiplier == 1 ? "kit_play" : "kit_ff", unit: 1.5)
                            .frame(minWidth: 44, minHeight: 44).contentShape(Rectangle())
                    }.accessibilityLabel("전투 속도 \(battle.speedMultiplier == 1 ? "1배" : "2배")")
                }
                .buttonStyle(.plain).shadow(color: .black, radius: 1).shadow(color: .black.opacity(0.8), radius: 2)
                .tutorialTarget(.autoBattle)      // the 자동 전투 window points at these two (docs/game/25 §3)
            }
            .overlay(alignment: .top) {
                VStack(spacing: 4) {
                    bossBar
                    if let c = battle.caption { CaptionView(caption: c) }
                }.padding(.top, battle.bossHUD == nil ? 22 : 0).fixedSize()
            }
            Spacer()
            // 하단: 칩 줄(인연 + 시너지) 바로 아래에 파티 4칸. 칩 상세는 칩 위로 뜬다.
            VStack(spacing: 3) {
                if let l = battle.line { bossLine(l) }
                chipRow
                PartyBar(party: battle.partyHUD).tutorialTarget(.readHud).contentShape(Rectangle()).onTapGesture { openGuests() }
                    .accessibilityAction(named: "손님 정보") { openGuests() }
            }
        }
        .padding(.horizontal, 10).padding(.top, 10).padding(.bottom, 2).foregroundColor(.white)
    }

    @ViewBuilder private var bossBar: some View {
        if let b = battle.bossHUD { BossBar(boss: b).allowsHitTesting(false) }
    }

    /// 새벽 문 수호자 and 루미에 (docs/game/13). Read only: the fight goes on behind it.
    private func bossLine(_ l: BattleScene.Line) -> some View {
        (Text(l.who + "  ").font(InnFont.ui(11, bold: true)).foregroundColor(Color(red: 1, green: 0.85, blue: 0.6)) + Text(l.text).font(InnFont.ui(13, bold: true)))
            .multilineTextAlignment(.center).fixedSize(horizontal: false, vertical: true)
            .padding(.horizontal, 14).padding(.vertical, 6)
            .background(KitBox())
            .frame(maxWidth: 560).allowsHitTesting(false)
    }

    private var chipRow: some View {
        HStack(spacing: 6) {
            synergyChips(JourneyState.synergyProgress(for: journey.ids, cards: journey.ruleCards), lit: battle.litSynergies, compact: true)
            Spacer(minLength: 0)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    // MARK: night 1 prepare (full screen: InnPrepareScreen in InnScreens.swift)
    private var prepare: some View {
        InnPrepareScreen(journey: journey, step: $prepareStep, back: back) {
            journey.visitors = []; showFirstRoom = true
        }
    }

    /// 첫 방 진입: 복도에 문 하나. 누르면 열쇠구멍 전환 후 첫 밤 전투가 시작된다.
    private var firstRoom: some View {
        hall(title: "첫 번째 밤", signs: [DoorHall.Sign(id: "first", asset: "door_slime", name: "슬라임 숲", hint: "축축한 풀 냄새. 문틈이 말랑하게 부풀었다 꺼진다.", reward: "첫 밤 · 웅덩이가 하나 더 많다",
                                                   label: "슬라임 숲. 첫 번째 방. 누르면 입장합니다") { rect in
            guard dive == nil else { return }
            dive = DoorDiveRequest(asset: "door_slime", rect: rect) { showFirstRoom = false; journey.startFight() }
        }]) { TalkLine { InnTalk.greeting("innkeeper") } }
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
        case .shop: InnShopScreen(journey: journey) { guide.complete(.shop); journey.openDoors() }
        default:
            Color.clear.onAppear { hub = journey.visitors.isEmpty ? .lineup : .recruit }
        }
    }

    // MARK: 첫 판 안내 (docs/game/22 §5)
    /// The step whose bubble belongs on the screen now. Only on the guided journey, and never over a menu or a door dive.
    private var coachStep: TutorialStep? {
        guard journey.firstRun || TestMode.guideFrom != nil, let s = guide.current, !showPause, !showGuests, !showSettings, !showOwned, dive == nil else { return nil }
        let fighting = journey.step == .fight && battle.phase == .fight
        switch s {
        case .pickGuests: return journey.step == .prepare && prepareStep == 0 && !showFirstRoom ? s : nil
        case .placement: return journey.step == .prepare && prepareStep == 2 && !showFirstRoom ? s : nil
        case .autoBattle: return fighting && journey.night == 1 ? s : nil
        case .settlement, .pickCard: return journey.step == .reward ? s : nil
        case .readHud: return fighting && journey.night == 2 ? s : nil
        case .shop: return journey.step == .maintenance && hub == .shop ? s : nil
        }
    }

    /// Above everything: the spotlight of an action step, Lumière's window or hint line, then a first tip.
    /// The spotlight only comes with the hint line (the window has its own dim), and never over a window of the screen.
    @ViewBuilder private func coachLayer(_ targets: [TutorialStep: [Anchor<CGRect>]]) -> some View {
        GeometryReader { geo in
            ZStack(alignment: .topTrailing) {
                if let s = coachStep {
                    let hint = !guide.holds(s)
                    if hint, !screenWindow, let marks = targets[s], !marks.isEmpty { TutorialSpotlight(holes: marks.map { geo[$0] }, hand: TutorialHand.spot(s)) }
                    if !(hint && screenWindow) {      // the hint line lay over the title of an open 상세 window
                    TutorialCoach(step: s, hint: hint, lit: hint ? [] : (targets[s] ?? []).map { geo[$0] }, ack: { guide.ack(s) }, skip: { guide.skipAll() })
                    }
                } else if let t = guide.tip, !screenWindow, !showPause, !showSettings, dive == nil {
                    // 문 고르기: signs fill the top of the wall and doors the bottom; the tip lies as one band on the bare wall
                    // between them (about 31.5~45% of the height), so it hides no sign, door or night label (docs/game/25 §3).
                    let low = journey.step == .doors
                    // SE (667 x 375): the signs reach 36.5% there and the gold badge starts 150 pt from the edge.
                    let small = geo.size.width < 700, room = min(588, geo.size.width - 158)
                    FirstTipCard(tip: t, width: low ? 560 : room, inline: small || (!low && room < 588)) { withAnimation { guide.closeTip() } }
                        .padding(.top, low ? geo.size.height * (small ? 0.366 : 0.315) : 2).padding(.leading, low ? 0 : 12)
                        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: low ? .top : .topLeading)
                }
            }
            .frame(width: geo.size.width, height: geo.size.height, alignment: .topTrailing)
            .animation(.easeOut(duration: 0.18), value: coachStep)
            .animation(.easeOut(duration: 0.18), value: guide.tip)
        }
    }

    /// First tips (docs/game/22 §3), each once: when the thing first shows on a screen and no guide step is on it.
    /// The 1~2밤 tutorial screens come first; 시너지 waits until the tutorial has handed over (3밤 or a journey without the guide).
    private func offerTip() {
        guard coachStep == nil, !showPause, !showSettings, dive == nil else { return }
        let handedOver = !journey.firstRun || guide.current == nil
        switch journey.step {
        case .doors:
            if journey.doors.contains(where: { $0.kind == .guardian || $0.kind == .dawn }) { guide.offer(.gatekeeper) }
            else if journey.doors.contains(where: { $0.kind == .mystery }) { guide.offer(.mystery) }
            else { guide.offer(.doors) }
        case .reward:
            if !journey.newHopes.isEmpty || !journey.newWishes.isEmpty { guide.offer(.wish) }
            else if journey.rewardOptions.contains(where: { ShopData.card($0)?.cursed == true }) { guide.offer(.curse) }
        case .maintenance:
            if hub == .recruit, journey.party.contains(where: \.grown) { guide.offer(.farewell) }
            else if hub == .lineup, handedOver { guide.offer(.synergy) }
        default: break
        }
    }

    /// A guide window is up during a fight: the fight waits for it.
    private var coachHoldsFight: Bool {
        guard journey.step == .fight, let s = coachStep else { return false }
        return guide.holds(s)
    }

    /// Steps that end when the screen moves on. Order matters: each call only counts for the step being taught.
    private func teachAfter(_ step: JourneyState.Step) {
        switch step {
        case .fight: guide.complete(.placement)
        case .reward, .ended:
            guide.complete(.autoBattle)
            if journey.night == 2 { guide.complete(.readHud) }      // the bubble stayed for the whole 2밤 fight
        case .maintenance, .doors, .event:
            guide.complete(.settlement); guide.complete(.pickCard)  // left the reward screen: a card was picked or passed
        case .prepare: break
        }
    }

    private func afterLineup() {
        if journey.shopOpen { hub = .shop } else { journey.openDoors() }
    }

    // MARK: 수상한 문 event
    private var eventView: some View {
        ZStack {
            InnBackdrop(kind: .attic)
            InnModal(width: 600) {
                VStack(spacing: 10) {
                    if let e = journey.eventId.flatMap({ EventData.event($0) }) {
                        Text(e.kind).font(InnFont.ui(12)).foregroundColor(InfoInk.soft)
                        Text(e.name).font(InnFont.ui(20, bold: true)).foregroundColor(InnInk.picked).accessibilityAddTraits(.isHeader)
                        Text(glued(e.text)).font(InnFont.ui(14)).lineSpacing(3).multilineTextAlignment(.center).fixedSize(horizontal: false, vertical: true)
                        if let r = journey.eventResult {
                            Text(glued(r)).font(InnFont.ui(14, bold: true)).foregroundColor(Color(hex: 0xBCECB4)).multilineTextAlignment(.center).fixedSize(horizontal: false, vertical: true)
                            InnButton(title: "다음 문으로", kind: .primary) { journey.finishEvent() }
                        } else {
                            ForEach(e.options) { o in
                                InnButton(title: o.text, enabled: journey.eventEnabled(o), sound: "choice", wide: true) { journey.chooseEvent(o) }.frame(maxWidth: 420)
                            }
                        }
                        InnBadge(text: "보유 \(journey.gold)G")
                    } else { InnButton(title: "다음 문으로", kind: .primary) { journey.finishEvent() } }
                }.frame(maxWidth: .infinity)
            }
        }
    }

    // MARK: doors
    private var doors: some View {
        hall(title: "어느 문을 열까요? · \(journey.night + 1)번째 밤", signs: journey.doors.map(sign)) { TalkLine { journey.doorTalk() }.id(journey.night) }
    }

    /// The corridor (art-src/door-corridor) with a title and a guest's word on the floor.
    private func hall<Talk: View>(title: String, signs: [DoorHall.Sign], @ViewBuilder talk: () -> Talk) -> some View {
        ZStack {
            DoorHall(signs: signs)
            VStack(spacing: 4) {
                Spacer()
                HStack(spacing: 5) {
                    PixelImage(name: "kit_icon_lantern", unit: 0.55)
                    Text(title).font(InnFont.ui(14, bold: true)).foregroundColor(InnInk.picked).accessibilityAddTraits(.isHeader)
                }
                .padding(.horizontal, 20).padding(.vertical, 6).background(Skin("ui_tag", inset: 12, mode: .stretch))
                talk().frame(maxWidth: 620).shadow(color: .black, radius: 0, x: 1, y: 1)
            }.foregroundColor(InnInk.cream).allowsHitTesting(false)
        }
    }

    /// 붉은 문 = 붉은 이름과 붉은 문빛. 첫 탭만 받고 다음 화면까지 추가 입력을 막는다.
    private func sign(_ d: JourneyDoor) -> DoorHall.Sign {
        let asset = "door_" + (d.bossOf ?? d.kind).rawValue
        return DoorHall.Sign(id: d.id, asset: asset, name: d.name, hint: d.hint, reward: d.reward, extra: journey.foePreview(d), red: d.elite != nil,
                             label: "\(d.name). \(d.reward). \(d.hint)") { rect in
            guard !doorLocked, dive == nil else { return }
            doorLocked = true
            dive = DoorDiveRequest(asset: asset, rect: rect) { journey.choose(d); doorLocked = false }
        }
    }

    // MARK: end of run (docs/journey-summary-preview(옛 시안, git cc11251))
    private var ended: some View {
        let kind = journey.endKind
        let meta = MetaProgress.load()
        let accent: Color = kind == .cleared ? Color(red: 0.95, green: 0.80, blue: 0.53) : kind == .defeated ? Color(red: 0.91, green: 0.68, blue: 0.63) : Color(red: 0.77, green: 0.80, blue: 0.75)
        let clears = JourneyState.clearCount
        let label = kind == .cleared ? "클리어 · \(clears)번째 새벽" : "\(kind == .defeated ? "패배" : "포기") · \(journey.endNight)번째 밤"
        let title = kind == .cleared ? "새벽이 밝았습니다" : kind == .defeated ? "등불이 꺼졌습니다" : "등불을 거두었습니다"
        let sub = kind == .cleared ? InnVoice.dawn(clears) : kind == .defeated ? InnVoice.lost(journey.endNight) : InnVoice.quit
        let beaten = journey.nightsBeaten
        let brass = Color(red: 0.62, green: 0.47, blue: 0.29)
        let cream = Color(red: 0.96, green: 0.90, blue: 0.82)
        return GeometryReader { g in
            ZStack {
                InnBackdrop(kind: .board)
                VStack(spacing: 9) {
                    Text("여정 결산").font(InnFont.ui(15, bold: true)).foregroundColor(Color(red: 0.89, green: 0.78, blue: 0.62))
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .overlay(Rectangle().fill(brass.opacity(0.4)).frame(height: 1), alignment: .bottom).accessibilityAddTraits(.isHeader)
                    HStack(spacing: 12) {
                        endScene(kind: kind, label: label, title: title, sub: sub, accent: accent)
                            .frame(maxWidth: .infinity, maxHeight: .infinity)
                        ScrollView {
                            VStack(alignment: .leading, spacing: 8) {
                                HStack(alignment: .firstTextBaseline) {
                                    Text("넘긴 밤").font(InnFont.ui(14, bold: true)).foregroundColor(cream)
                                    Spacer()
                                    (Text("\(beaten)").font(InnFont.ui(25, bold: true)) + Text(" / \(JourneyState.totalNights)").font(InnFont.ui(14)).foregroundColor(Color(red: 0.87, green: 0.78, blue: 0.64)))
                                        .foregroundColor(Color(red: 0.96, green: 0.84, blue: 0.60)).monospacedDigit()
                                }
                                HStack(spacing: 8) {
                                    ForEach(0..<3, id: \.self) { zone in
                                        HStack(spacing: 3) {
                                            ForEach(1...JourneyState.zoneNights, id: \.self) { i in
                                                NotchRect().fill(zone * JourneyState.zoneNights + i <= beaten ? InfoInk.gold : Color(hex: 0x1A1426))
                                                    .frame(height: 8).overlay(NotchRect().stroke(Color(hex: 0x8E6444), lineWidth: 1))
                                            }
                                        }
                                    }
                                }.accessibilityHidden(true)
                                Rectangle().fill(Color(red: 0.82, green: 0.66, blue: 0.46).opacity(0.32)).frame(height: 1).padding(.top, 4)
                                HStack(alignment: .firstTextBaseline) {
                                    HStack(spacing: 5) {
                                        PixelImage(name: "kit_icon_lantern", unit: 0.55)
                                        Text("획득 등불").font(InnFont.ui(14, bold: true)).foregroundColor(cream)
                                    }
                                    Spacer()
                                    Text("+\(journey.lanternGain)").font(InnFont.ui(25, bold: true)).monospacedDigit().foregroundColor(Color(red: 0.96, green: 0.84, blue: 0.60))
                                }
                                if !journey.lanternNote.isEmpty { Text(journey.lanternNote).font(InnFont.ui(11)).foregroundColor(Color(red: 0.92, green: 0.83, blue: 0.71)).fixedSize(horizontal: false, vertical: true) }
                                Text("가진 등불 \(meta.lanterns)" + (meta.nextLevelPrice.map { " · 난이도 \(meta.maxLevel + 1) 해금 \($0)개" } ?? "")).font(InnFont.ui(12)).foregroundColor(Color(red: 0.92, green: 0.83, blue: 0.71))
                                if !endLines.isEmpty {
                                    Rectangle().fill(Color(red: 0.82, green: 0.66, blue: 0.46).opacity(0.32)).frame(height: 1).padding(.top, 4)
                                    Text(kind == .cleared ? "새벽의 첫마디" : "돌아와서 한마디").font(InnFont.ui(14, bold: true)).foregroundColor(cream)
                                    ForEach(endLines, id: \.who) { m in
                                        VStack(alignment: .leading, spacing: 1) {
                                            Text(BattleScene.specs[m.who]?.name ?? "").font(InnFont.ui(12, bold: true)).foregroundColor(Color(red: 0.96, green: 0.84, blue: 0.60))
                                            Text("“\(m.text)”").font(InnFont.ui(13)).foregroundColor(cream).fixedSize(horizontal: false, vertical: true)
                                        }.accessibilityElement(children: .combine)
                                    }
                                }
                            }.padding(.top, 4).padding(.bottom, 14).frame(maxWidth: .infinity, alignment: .leading)
                        }
                        .fadesBelow().padding(.horizontal, 22).padding(.vertical, 13).background(Skin("ui_card_wood"))
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                    }
                    HStack(spacing: 8) {
                        InnButton(title: "여정 기록") { showJournal = true }
                        Spacer()
                        InnButton(title: "◀ 타이틀로", action: back)
                        InnButton(title: "새 여정", kind: .primary) { journey.reset(tutorial: TutorialFlow().enabled) }
                    }
                }
                .padding(.horizontal, max(14, g.safeAreaInsets.leading, g.safeAreaInsets.trailing)).padding(.top, 12).padding(.bottom, max(10, g.safeAreaInsets.bottom))
                if showJournal { journalPanel }
            }
        }
    }

    private func endScene(kind: JourneyState.EndKind, label: String, title: String, sub: String, accent: Color) -> some View {
        ZStack(alignment: .bottomLeading) {
            Color(red: 0.13, green: 0.09, blue: 0.06)
            GeometryReader { g in
                if kind == .forfeited, let art = PixelArt.cgImage("title_hall") {
                    Image(decorative: art, scale: 1).interpolation(.high).resizable().scaledToFill()
                        .frame(width: g.size.width, height: g.size.height).clipped().saturation(0.68).brightness(-0.18)
                } else {
                    let room = InnArt.image(kind == .cleared ? "battle_dawn" : "battle_abyss")
                    Image(uiImage: room ?? UIImage()).interpolation(.none).resizable().scaledToFill()
                        .frame(width: g.size.width, height: g.size.height).clipped().saturation(kind == .defeated ? 0.68 : 1)
                }
            }
            LinearGradient(colors: [Color(red: 0.09, green: 0.06, blue: 0.03).opacity(0), Color(red: 0.09, green: 0.06, blue: 0.04).opacity(0.47), Color(red: 0.09, green: 0.06, blue: 0.04).opacity(0.98)], startPoint: UnitPoint(x: 0.5, y: 0.24), endPoint: .bottom)
            VStack(alignment: .leading, spacing: 4) {
                Text(label).font(InnFont.ui(12, bold: true)).foregroundColor(accent)
                Text(title).font(InnFont.ui(29, bold: true)).foregroundColor(Color(red: 0.96, green: 0.90, blue: 0.82)).minimumScaleFactor(0.6).lineLimit(2)
                Text(sub).font(InnFont.ui(13)).foregroundColor(Color(red: 0.93, green: 0.86, blue: 0.76)).fixedSize(horizontal: false, vertical: true)
            }.padding(15).shadow(color: .black.opacity(0.8), radius: 2, y: 2)
        }
        .padding(5).background(Skin("ui_card_wood"))
        .accessibilityElement(children: .combine)
    }

    private var journalPanel: some View {
        InnModal(title: "여정 기록", width: 460, close: { showJournal = false }) {
            VStack(alignment: .leading, spacing: 6) {
                ForEach(Array(journey.log.enumerated()), id: \.offset) { Text($0.element).font(InnFont.ui(13)).frame(maxWidth: .infinity, alignment: .leading) }
            }
        }
    }

    // MARK: parts
    /// Chips: name only. Active = brass, inactive = dim. One tap opens the note above the chip, the next tap (on the chip or the note) closes it.
    private func synergyChips(_ list: [JourneyState.SynProgress], lit fired: Set<String> = [], compact: Bool = false) -> some View {
        return HStack(spacing: 4) {
            ForEach(list) { s in
                let flash = fired.contains(s.name)
                HStack(spacing: 3) {
                    PixelIcon(name: s.icon, size: compact ? 20 : 24)
                    Text(compact ? s.name : s.label).font(InnFont.ui(compact ? 11 : 12, bold: s.lit))
                        .foregroundColor(s.lit ? Color(red: 1, green: 0.89, blue: 0.68) : .white.opacity(0.75))
                    if compact {                       // one box for every guest it takes
                        HStack(spacing: 1) {
                            ForEach(0..<s.need, id: \.self) { i in
                                Rectangle().fill(i < s.have ? (s.lit ? Color(red: 1, green: 0.81, blue: 0.36) : Color(red: 0.66, green: 0.565, blue: 0.52)) : Color(red: 0.29, green: 0.2, blue: 0.19))
                                    .frame(width: 4, height: 6).padding(1).background(Color(red: 0.09, green: 0.043, blue: 0.063))
                            }
                        }
                    }
                }
                    .padding(.leading, 4).padding(.trailing, 7).padding(.vertical, 2)
                    .background(KitBox(rim: s.lit ? InfoInk.gold : nil, fill: flash ? Color(hex: 0x5A4030) : nil))
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel("시너지 \(s.name), \(s.have)명, " + (s.have >= 2 ? "\(min(5, s.have))명 효과" : "꺼짐"))
                    .scaleEffect(flash ? 1.12 : 1)
                    .animation(.easeOut(duration: 0.25), value: flash)
                    .contentShape(Rectangle().inset(by: -6))
                    .onTapGesture { InnSound.play("tap", volume: 0.6); openSynergy = openSynergy == s.name ? nil : s.name }
                    .accessibilityAddTraits(.isButton)
                    .overlay(alignment: .bottomLeading) {
                        if openSynergy == s.name {
                            // 화면 가장자리 보정: 칩의 전역 좌표로 패널(240pt)이 좌우 8pt 안쪽에 머물도록 x를 민다.
                            GeometryReader { g in
                                let minX = g.frame(in: .global).minX
                                let w = UIScreen.main.bounds.width
                                let dx = max(8 - minX, min(0, w - 8 - 240 - minX))
                                SynergyBox(theme: s.theme, have: s.have).frame(width: 240)
                                    .fixedSize(horizontal: false, vertical: true)
                                    .contentShape(Rectangle()).onTapGesture { openSynergy = nil }
                                    .offset(x: dx, y: -30)
                                    .frame(width: g.size.width, height: g.size.height, alignment: .bottomLeading)       // grows upwards from the chip
                            }
                        }
                    }
                    .zIndex(openSynergy == s.name ? 1 : 0)
            }
        }.onDisappear { openSynergy = nil }
    }

    // MARK: pause menu
    private var pauseMenu: some View {
        ZStack {
            if confirmQuit {
                InnAsk(title: "여정을 포기할까요?", text: "여기서 멈추면 이 여정은 이어 할 수 없어요.\n얻은 등불은 그대로 남고, 여정 결산으로 갑니다.", yes: "여정 포기", no: "돌아가기", danger: true,
                       cancel: { confirmQuit = false }) { showPause = false; confirmQuit = false; journey.forfeit() }
            } else if showSettings {
                InnModal(title: "설정", width: 400, close: { showSettings = false }) { InnSettingsRows() }
            } else {
                InnModal(width: 360) {
                    VStack(spacing: 10) {
                        Text("일시정지").font(InnFont.ui(20, bold: true)).foregroundColor(InnInk.picked).accessibilityAddTraits(.isHeader)
                        Text("\(journey.night)/\(JourneyState.totalNights)번째 밤").font(InnFont.ui(12)).foregroundColor(paper)
                        InnButton(title: "계속하기", kind: .primary, wide: true, action: closePause)
                        HStack(spacing: 10) {
                            InnButton(title: "손님 정보", wide: true) { showGuests = true }
                            InnButton(title: "가진 것", wide: true) { showOwned = true }
                        }
                        HStack(spacing: 10) {
                            InnButton(title: "설정", wide: true) { showSettings = true }
                            InnButton(title: "전투 나가기", kind: .danger, wide: true) { confirmQuit = true }
                        }
                    }.frame(maxWidth: .infinity)
                }
            }
            if showOwned { OwnedItemsPanel(journey: journey) { showOwned = false } }
        }
    }

    /// A tap on the party cards stops the fight and shows every guest's 작은 소원, 소원 and 인연. Closing goes on, unless the pause menu is open behind it.
    private func openGuests() {
        guard battle.phase == .fight, !showPause else { return }
        if !battle.halted { battle.togglePause() }
        showGuests = true
    }
    private func closeGuests() {
        showGuests = false
        if !showPause, battle.halted { battle.togglePause() }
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

    private static var hole: CGPoint { TitlePicture.current.hole }   // the gap of the door in the title picture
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
            let unit = TitlePicture.unit(CGSize(width: fullW, height: fullH))          // same placement as the title
            let art = PixelArt.cgImage(TitlePicture.current.still)
            let imgW = TitlePicture.width * unit, imgH = TitlePicture.height * unit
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
                        Image(decorative: art, scale: 1).interpolation(.none).resizable()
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
        .onAppear { start = Date(); InnSound.play("door", volume: 0.8) }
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
                if let img = InnArt.guest(id, frame) {
                    Image(uiImage: img).interpolation(.none).resizable().scaledToFit().frame(width: height * 0.9, height: height)
                } else {
                    Color.clear.frame(width: height * 0.9, height: height)
                }
            }
        }
        .frame(width: height * 0.9, height: height)
    }
}
