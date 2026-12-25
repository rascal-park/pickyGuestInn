import Foundation

/// 첫 판 안내의 단계와 진행 상태 (docs/game/22 §5). 화면은 모른다: Foundation 만 써서 Android 로 옮길 때 규칙을 그대로 옮긴다.
enum TutorialStep: String, CaseIterable, Codable {
    case pickGuests, placement, autoBattle, settlement, pickCard, readHud, shop

    /// The night on which the step is taught (docs/game/22 §5).
    var night: Int {
        switch self {
        case .pickGuests, .placement, .autoBattle, .settlement, .pickCard: return 1
        case .readHud, .shop: return 2
        }
    }
}

/// Where the progress is kept. UserDefaults in the app, a dictionary in tests.
protocol TutorialStore: AnyObject {
    func data(forKey key: String) -> Data?
    func set(_ data: Data?, forKey key: String)
}

final class DefaultsTutorialStore: TutorialStore {
    private let defaults: UserDefaults
    init(_ defaults: UserDefaults = .standard) { self.defaults = defaults }
    func data(forKey key: String) -> Data? { defaults.data(forKey: key) }
    func set(_ data: Data?, forKey key: String) {
        if let data { defaults.set(data, forKey: key) } else { defaults.removeObject(forKey: key) }
    }
}

final class TutorialFlow {
    struct Progress: Codable, Equatable {
        static let currentVersion = 1
        var version = Progress.currentVersion
        var done: [TutorialStep] = []      // in the order they were finished
        var skipped = false
    }

    static let key = "inn.tutorial"
    private let store: TutorialStore
    /// Test runs (TestMode) read and write nothing.
    private let sandbox: Bool
    private(set) var progress: Progress

    init(store: TutorialStore = DefaultsTutorialStore(), sandbox: Bool = false) {
        self.store = store; self.sandbox = sandbox
        let saved = sandbox ? nil : store.data(forKey: Self.key).flatMap { try? JSONDecoder().decode(Progress.self, from: $0) }
        // A save from a newer or unknown version starts over rather than guessing.
        progress = saved.flatMap { $0.version == Progress.currentVersion ? $0 : nil } ?? Progress()
    }

    var finished: Bool { progress.skipped || TutorialStep.allCases.allSatisfy(progress.done.contains) }
    /// The step to teach now, nil when the tutorial is over or skipped.
    var current: TutorialStep? { finished ? nil : TutorialStep.allCases.first { !progress.done.contains($0) } }
    func isDone(_ step: TutorialStep) -> Bool { progress.skipped || progress.done.contains(step) }

    /// The step the screen asks about is the one being taught (screens call this before showing a highlight).
    func shouldTeach(_ step: TutorialStep) -> Bool { current == step }

    /// Marks the step done. Only the current step moves the flow, so a screen that opens early cannot jump ahead. Returns whether it counted.
    @discardableResult
    func complete(_ step: TutorialStep) -> Bool {
        guard current == step else { return false }
        progress.done.append(step); save(); return true
    }

    /// 안내 중 "건너뛰기" 확인, 또는 설정에서 "첫 판 안내"를 끔: everything counts as done and stays off.
    func skipAll() { progress.skipped = true; save() }

    /// 설정 → "첫 판 안내"를 켬: the next new journey teaches from the first step, and the first tips come again.
    func replay() { progress = Progress(); save(); tipsShown = []; saveTips() }

    /// The one switch in 설정 (docs/game/23 §4). Off = skipAll, on = replay. Reads as on while there is still something to teach.
    var enabled: Bool {
        get { !finished }
        set { if newValue != enabled { newValue ? replay() : skipAll() } }
    }

    /// docs/game/23 §2: 1밤 cannot be lost while the tutorial is on, on the base difficulty only. Decided when the fight starts,
    /// so a skip in the middle of the fight does not take the guard away.
    func guardsNight(_ night: Int, level: Int) -> Bool { !finished && night == 1 && level == 0 }

    private func save() {
        guard !sandbox else { return }
        store.set(try? JSONEncoder().encode(progress), forKey: Self.key)
    }

    // MARK: first tips (docs/game/22 §3): each one once. Kept under its own key so older saves of `Progress` still read.
    static let tipsKey = "inn.tutorial.tips"
    private lazy var tipsShown: [FirstTip] = sandbox ? [] : store.data(forKey: Self.tipsKey).flatMap { try? JSONDecoder().decode([FirstTip].self, from: $0) } ?? []
    /// A tip shows while the tutorial switch is on and it has not been shown yet. 안내 끄기 turns the tips off too.
    func shouldTip(_ tip: FirstTip) -> Bool { !progress.skipped && !tipsShown.contains(tip) }
    /// Returns whether it counted (false when it was already shown or tips are off).
    @discardableResult
    func tipShown(_ tip: FirstTip) -> Bool {
        guard shouldTip(tip) else { return false }
        tipsShown.append(tip); saveTips(); return true
    }
    private func saveTips() {
        guard !sandbox else { return }
        store.set(try? JSONEncoder().encode(tipsShown), forKey: Self.tipsKey)
    }
}

// MARK: words (docs/game/24 §3). Lumière speaks, one sentence at a time. Shared with Android as plain strings.
extension TutorialStep {
    /// What Lumière says while the step is taught.
    var line: String {
        switch self {
        case .pickGuests: return "카드를 눌러 사연을 듣고, 오늘 밤 함께 걸을 손님 두 분을 골라 주세요."
        case .placement: return "앞줄 두 칸이 먼저 맞아요, 튼튼한 분을 끌어다 앞에 세워 주세요."
        case .autoBattle: return "싸움은 손님들이 알아서 해요, 우리는 속도와 일시정지만 만지면 돼요."
        case .settlement: return "이긴 밤엔 오른쪽 위에 골드가 쌓이고, 이룬 소원은 왼쪽에 적혀요."
        case .pickCard: return "카드 한 장을 골라 오늘 밤을 기억해 두세요, 넘기면 골드로 받아요."
        case .readHud: return "가장자리가 붉어지면 누가 위험하다는 뜻이고, 마나가 차면 기술이 나가요."
        case .shop: return "모은 골드는 여기서 써요, 회복약 하나쯤은 살 수 있을 거예요."
        }
    }
    /// Every step opens as a window that stops the game (확인 / 건너뛰기). Read-only steps end at 확인;
    /// the others shrink to a hint line after 확인 and end when the player does the thing.
    var needsAck: Bool { self == .autoBattle || self == .settlement || self == .readHud }
}

enum TutorialWords {
    static let speaker = "루미에"
    static let ack = "알겠어요"
    static let title = "루미에의 안내"
    static let skip = "안내 건너뛰기"
    static let askTitle = "안내를 그만 들을까요?"
    static let askText = "이번 여정의 남은 안내를 모두 건너뜁니다. 타이틀의 설정 → 첫 판 안내에서 다시 켤 수 있어요."
    static let askYes = "건너뛰기"
    static let askNo = "계속 듣기"
}

/// Shown once, the first time each thing appears (docs/game/22 §3). Wiring is a separate board task; the same text goes into the 관찰일지.
enum FirstTip: String, CaseIterable, Codable {
    case doors, synergy, wish, farewell, mystery, curse, gatekeeper

    var title: String {
        switch self {
        case .doors: return "문 고르기"
        case .synergy: return "시너지"
        case .wish: return "소원"
        case .farewell: return "배웅"
        case .mystery: return "수상한 문"
        case .curse: return "저주 카드"
        case .gatekeeper: return "문지기"
        }
    }
    var text: String {
        switch self {
        case .doors: return "다음 밤에 들어갈 방을 고르세요. 문패에 적힌 보상을 보고 정하면 돼요."
        case .synergy: return "같은 무리의 손님이 모이면 함께 움직이는 법이 바뀌어요. 아래 칩에서 몇 명 모였는지 보여요."
        case .wish: return "1단계 작은 소원 → 2단계 소원 → 3단계 인연. 조건을 채우고 이긴 밤에만 올라가요."
        case .farewell: return "소원을 이룬 손님에게는 밖으로 나가는 문이 열려요. 배웅하면 자리는 비지만 선물이 남아요."
        case .mystery: return "무엇이 있을지 모르는 문이에요. 고른 말에 따라 얻기도, 잃기도 해요."
        case .curse: return "큰 힘을 주는 대신 대가가 따르는 카드예요. 얻는 것과 잃는 것을 함께 읽고 고르세요."
        case .gatekeeper: return "구역 끝 문을 지키는 강한 적이에요. 이기면 다음 구역의 문이 열려요."
        }
    }
    /// 관찰일지 → 용어 page (docs/game/24 §7). The tip says what to do now; this says what the word means, for reading again later.
    /// Not on any screen yet: the page comes with the UI kit (codex_book.png spread).
    var codexText: String {
        switch self {
        case .doors: return "밤이 끝나면 문이 여러 개 나타나요. 문패는 그 방에서 받을 것을 알려 줘요. 고른 문이 다음 밤의 싸움터가 돼요."
        case .synergy: return "손님은 불씨·방벽·발걸음·온기 네 무리 중 하나예요. 같은 무리가 2명부터 힘이 생기고, 5명까지 더 세져요."
        case .wish: return "손님은 못 이룬 소원 때문에 여관에 묶여 있어요. 1단계 작은 소원을 채우면 스킬이 세지고, 다음 밤부터 2단계 소원에 도전해요. 소원을 이루면 3단계 인연이 열려 특별한 힘이 생겨요."
        case .farewell: return "소원을 이룬 손님에게만 바깥 문이 열려요. 배웅하면 그 손님은 떠나고, 남긴 선물이 여정 끝까지 힘이 돼요."
        case .mystery: return "싸움 대신 사건이 기다리는 문이에요. 무엇을 고르느냐에 따라 골드·카드를 얻거나 체력을 잃어요."
        case .curse: return "저주 카드는 힘이 큰 만큼 대가도 분명해요. 카드에 적힌 대가는 여정 내내 남으니 끝까지 읽고 고르세요."
        case .gatekeeper: return "문지기는 구역마다 마지막 문을 지켜요. 누군가 문지기에게 새벽을 막으라고 시켰어요. 우리 말고 누가 있다는 뜻이에요."
        }
    }
}
