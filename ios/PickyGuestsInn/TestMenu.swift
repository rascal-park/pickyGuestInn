import SwiftUI

/// 임시 테스트 메뉴 (옛 docs/30 C-45(git cc11251)의 앞 단계). 타이틀의 "테스트" 버튼 → 화면 목록 → 고른 화면으로 바로 이동.
/// Shown only when the build defines INN_TEST (Debug configuration of the Xcode project); Release builds never show it.
/// Nothing done here reaches the player's save, 등불, clear count or codex.
enum TestMode {
    #if INN_TEST
    static let available = true
    #else
    static let available = false
    #endif
    /// True while a test screen is open. JourneyState copies it at init, CodexRecord reads it before writing.
    static var on = false

    /// tools/capture/capture.sh starts the app with `-shot <key>`: that screen opens by itself, without the test tab. Nil in Release builds.
    static let shot: String? = {
        guard available else { return nil }
        let a = ProcessInfo.processInfo.arguments
        guard let i = a.firstIndex(of: "-shot"), i + 1 < a.count else { return nil }
        return a[i + 1]
    }()
    /// QA (docs/game/25): `-battle -guideFrom autoBattle` opens the guided journey with the earlier steps counted as done, so one
    /// step can be looked at without playing up to it. Nil in Release builds.
    static let guideFrom: TutorialStep? = {
        guard available else { return nil }
        let a = ProcessInfo.processInfo.arguments
        guard let i = a.firstIndex(of: "-guideFrom"), i + 1 < a.count else { return nil }
        return TutorialStep(rawValue: a[i + 1])
    }()
    /// `<key>+pause`, `<key>+detail`, `<key>+owned`: the same screen with that panel open.
    static var shotPanel: String? { shot.flatMap { s in s.contains("+") ? s.components(separatedBy: "+").last : nil } }
    /// Skill screens stop shortly after the first skill so that the picture shows it.
    static var freezeOnCast: Bool { shot?.hasPrefix("skill") == true || shot?.hasPrefix("bond") == true }
}

enum TestStage: Hashable {
    case firstGuests, firstRelic, firstRoom, firstLineup
    case firstNight(boss: Bool)
    case skills([String], bond: Bool, hope: Bool)
    case five(InnTheme)
    case fight(DoorKind), elite(String), boss(DoorKind)
    case rewardThree, rewardFive, rewardRelics, rewardExtra, rewardPairs
    case recruitFree, recruitFull, lineup
    case shop, shopPoor
    case doors, doorsFour, doorBoss
    case event(String)
    case endCleared, endDefeated, endForfeited

    /// Skip the ordinary waves so that the boss or the elite stands on the field at once.
    var lastWaveOnly: Bool {
        switch self {
        case .boss, .elite, .firstNight(boss: true): return true
        default: return false
        }
    }

    struct Item: Identifiable {
        let name: String, stage: TestStage
        var id: TestStage { stage }
    }
    struct Section: Identifiable {
        let name: String, items: [Item]
        var key = ""        // capture key: "<key><1-based position>"
        var id: String { name }
    }

    private static let rooms: [DoorKind] = [.graveyard, .antNest, .wolfDen, .mushroom, .plains, .mountain, .dock, .clocktower, .abyss, .frost, .theater, .library, .rooms]
    private static func roomName(_ k: DoorKind) -> String { JourneyState.doorTable[k]?.name ?? k.rawValue }

    // Built apart from `sections` to keep each expression small for the type checker.
    private static let fights: [Item] = rooms.map { Item(name: roomName($0), stage: .fight($0)) }
    private static let elites: [Item] = JourneyState.eliteAbilities.map { Item(name: "정예 · " + $0.name, stage: .elite($0.id)) }
    private static let bosses: [Item] = rooms.map { Item(name: roomName($0) + " 보스", stage: .boss($0)) }
    private static let events: [Item] = EventData.events.map { Item(name: $0.name, stage: .event($0.id)) }
    private static let slime: [Item] = [Item(name: "슬라임방 (첫 밤)", stage: .firstNight(boss: false))]
    private static let slimeKing: [Item] = [Item(name: "슬라임킹", stage: .firstNight(boss: true))]
    private static let finale: [Item] = [Item(name: "새벽 문 (최종)", stage: .boss(.dawn))]

    /// Every guest and both sides of Lumière appear once per row (first two = front row).
    private static let teams: [(name: String, ids: [String])] = [
        ("불씨 · 사냥꾼·마녀·용", ["dragon", "witch", "innkeeper", "hunter"]),
        ("방벽 · 재단사·도공·거인", ["innkeeper", "giant", "potter", "tailor"]),
        ("발걸음 · 배달부·토끼·시계공", ["innkeeper", "courier", "rabbit", "clockmaker"]),
        ("온기 · 요리사·목욕탕지기·안내인", ["cook", "bathkeeper", "innkeeper", "guide"]),
        ("사서·검사·음유시인", ["innkeeper", "swordsman", "librarian", "bard"]),
        ("뱃사공·거인(뒷열)", ["innkeeper", "ferryman", "giant", "hunter"]),
    ]
    private static let skills: [Item] = teams.map { Item(name: $0.name, stage: .skills($0.ids, bond: false, hope: false)) }
    private static let hopes: [Item] = teams.map { Item(name: $0.name, stage: .skills($0.ids, bond: false, hope: true)) }
    private static let bonds: [Item] = teams.map { Item(name: $0.name, stage: .skills($0.ids, bond: true, hope: true)) }

    private static let fives: [Item] = InnTheme.allCases.map { Item(name: $0.name + " 5 · " + $0.fiveName, stage: .five($0)) }

    static let sections: [Section] = [
        Section(name: "출발", items: [
            Item(name: "첫 손님 고르기", stage: .firstGuests),
            Item(name: "첫 소품", stage: .firstRelic),
            Item(name: "첫 번째 방", stage: .firstRoom),
            Item(name: "첫 배치", stage: .firstLineup),
        ], key: "start"),
        Section(name: "카드·소품 보상", items: [
            Item(name: "보상 3장", stage: .rewardThree),
            Item(name: "보상 5장 (스크롤)", stage: .rewardFive),
            Item(name: "소품 3개 (정예)", stage: .rewardRelics),
            Item(name: "난이도 4 · 카드 2/3장째", stage: .rewardExtra),
            Item(name: "짝 카드·에픽", stage: .rewardPairs),
        ], key: "reward"),
        Section(name: "영입·배치·상점", items: [
            Item(name: "영입 (빈자리)", stage: .recruitFree),
            Item(name: "영입 (만석 교체)", stage: .recruitFull),
            Item(name: "배치", stage: .lineup),
            Item(name: "상점", stage: .shop),
            Item(name: "상점 (돈 부족·만석)", stage: .shopPoor),
        ], key: "inn"),
        Section(name: "문 선택", items: [
            Item(name: "문 3개", stage: .doors),
            Item(name: "문 4개 (안내인 인연)", stage: .doorsFour),
            Item(name: "문지기 문", stage: .doorBoss),
        ], key: "door"),
        Section(name: "여정 결과", items: [
            Item(name: "클리어", stage: .endCleared),
            Item(name: "패배", stage: .endDefeated),
            Item(name: "포기", stage: .endForfeited),
        ], key: "end"),
        Section(name: "스킬 (인연 잠김)", items: skills, key: "skill"),
        Section(name: "소원 도전 (작은 소원 이룸)", items: hopes, key: "hope"),
        Section(name: "스킬 (인연 열림)", items: bonds, key: "bond"),
        Section(name: "시너지 다섯", items: fives, key: "five"),
        Section(name: "전투", items: slime + fights + [Item(name: "새벽 문 파도", stage: .fight(.dawn))], key: "fight"),
        Section(name: "전투 · 정예", items: elites, key: "elite"),
        Section(name: "전투 · 보스", items: slimeKing + bosses + finale, key: "boss"),
        Section(name: "수상한 문 (이벤트)", items: events, key: "event"),
    ]
}

extension TestStage {
    /// Stage of a capture key such as "reward2" or "boss1+pause".
    static func stage(shot: String) -> TestStage? {
        let name = shot.components(separatedBy: "+")[0]
        for s in sections where name.hasPrefix(s.key) {
            if let n = Int(name.dropFirst(s.key.count)), s.items.indices.contains(n - 1) { return s.items[n - 1].stage }
        }
        return nil
    }
}

struct TestMenuScreen: View {
    let back: () -> Void
    let open: (TestStage) -> Void
    @AppStorage(TitlePicture.testKey) private var concert = false
    @AppStorage(FxArt.testKey) private var dotFx = false

    var body: some View {
        VStack(spacing: 8) {
            HStack(spacing: 12) {
                Text("테스트").nightText(20, bold: true)
                Text("여기서 한 일은 저장·등불·방명록에 남지 않습니다.").nightText(11).opacity(0.7)
                Spacer(minLength: 0)
                Button("타이틀로", action: back).buttonStyle(WoodButtonStyle()).frame(width: 110)
                    .accessibilityIdentifier("test.back")
            }
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("메인화면").nightText(14, bold: true)
                        InnSwitch(title: "6번 네 사람의 밤으로 바꾸기", on: $concert).frame(maxWidth: 380).accessibilityIdentifier("test.title")
                            .onChange(of: concert) { _ in InnSound.music(.title) }
                        Text(concert ? "지금 메인화면과 음악: 6번 네 사람의 밤" : "지금 메인화면: 여관 홀 + 도트 손님 4명 (기본)").nightText(11).opacity(0.7)
                    }
                    VStack(alignment: .leading, spacing: 2) {
                        Text("전투 이펙트").nightText(14, bold: true)
                        InnSwitch(title: "새 도트 이펙트로 바꾸기", on: $dotFx).frame(maxWidth: 380).accessibilityIdentifier("test.fx")
                        Text(dotFx ? "지금 스킬과 시너지: 새 도트 이펙트 (평타와 보스는 기존)" : "지금 스킬과 시너지: 기존 이펙트").nightText(11).opacity(0.7)
                    }
                    ForEach(TestStage.sections) { section in
                        VStack(alignment: .leading, spacing: 6) {
                            Text(section.name).nightText(14, bold: true)
                            LazyVGrid(columns: [GridItem(.adaptive(minimum: 150), spacing: 8)], spacing: 8) {
                                ForEach(section.items) { item in
                                    Button(item.name) { open(item.stage) }.buttonStyle(WoodButtonStyle())
                                }
                            }
                        }
                    }
                }
                .padding(.bottom, 16)
            }
        }
        .padding(.horizontal, 16).padding(.top, 10)
    }
}

/// Small tab on the left edge of every test screen: back to the test menu at any moment.
struct TestExitTab: View {
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text("목록").font(InnFont.ui(11, bold: true)).foregroundColor(.white)
                .frame(width: 34, height: 44)
                .background(Color(red: 0.55, green: 0.15, blue: 0.45).opacity(0.85))
                .clipShape(RoundedRectangle(cornerRadius: 6))
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel("테스트 목록으로")
        .accessibilityIdentifier("test.menu")
        .padding(.leading, 2).padding(.bottom, 58)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottomLeading)
        .ignoresSafeArea()
    }
}
