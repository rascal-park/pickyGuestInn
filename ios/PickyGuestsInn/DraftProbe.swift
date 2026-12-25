import Foundation

/// 임시(draft)/확정(committed) 공통 틀. 영입·배치·카드·상점 화면이 같이 쓴다 (옛 docs/30 C-25(git cc11251)).
/// 규칙: 확정(commit)을 눌러야만 값이 바뀐다. 취소·앱 종료·복귀 시에는 committed가 그대로다.
/// Foundation만 사용 → Android(Kotlin) 포팅 때 그대로 옮길 수 있는 구조.
struct DraftBox<Value: Equatable> {
    private(set) var committed: Value
    private(set) var draft: Value?

    init(_ committed: Value) { self.committed = committed }

    var isEditing: Bool { draft != nil }
    var isDirty: Bool { draft != nil && draft != committed }
    /// 화면에 보여줄 값: 편집 중이면 draft, 아니면 committed.
    var shown: Value { draft ?? committed }

    mutating func begin() { if draft == nil { draft = committed } }
    mutating func edit(_ change: (inout Value) -> Void) {
        begin()
        var v = draft ?? committed
        change(&v)
        draft = v
    }
    mutating func cancel() { draft = nil }
    /// 확정. 반환값은 실제로 바뀌었는지 여부.
    @discardableResult
    mutating func commit() -> Bool {
        defer { draft = nil }
        guard let d = draft, d != committed else { return false }
        committed = d
        return true
    }
}

/// 한 번만 적용되는 거래 기록. 같은 transactionId는 두 번 적용되지 않는다 (재시도·복귀 중복 방지).
final class AppliedLog {
    private(set) var ids: Set<String> = []
    /// 처음 보는 id면 body를 실행하고 true, 이미 적용된 id면 false.
    @discardableResult
    func applyOnce(_ id: String, _ body: () -> Void) -> Bool {
        guard !ids.contains(id) else { return false }
        ids.insert(id)
        body()
        return true
    }
}

/// 화면별 탭 수·되돌아간 횟수·취소 횟수·확정까지 걸린 시간 계측 (옛 docs/30 C-26(git cc11251)).
/// 호출부에서는 `#if DEBUG`로 감싸 출시 빌드에는 넣지 않는다(출시 노출 여부는 대표님 결정 대기).
final class UIProbe {
    struct Session { var screen: String; var task: String; var start: Double
        var taps = 0, backs = 0, cancels = 0, hiddenInfoTaps = 0, wrongConfirms = 0 }
    struct Result { var screen: String; var task: String; var taps: Int; var backs: Int
        var cancels: Int; var hiddenInfoTaps: Int; var wrongConfirms: Int; var seconds: Double; var completed: Bool }

    private let now: () -> Double
    private(set) var current: Session?
    private(set) var results: [Result] = []

    init(clock: @escaping () -> Double = { Date().timeIntervalSince1970 }) { now = clock }

    func start(screen: String, task: String) { current = Session(screen: screen, task: task, start: now()) }
    /// `revealsHiddenInfo`: 탭해야 보이는 정보를 열었는지 (항상 보이는 정보와 구분 기록).
    func tap(revealsHiddenInfo: Bool = false) {
        current?.taps += 1
        if revealsHiddenInfo { current?.hiddenInfoTaps += 1 }
    }
    func back() { current?.backs += 1 }
    func cancel() { current?.cancels += 1 }
    func wrongConfirm() { current?.wrongConfirms += 1 }
    func finish(completed: Bool = true) {
        guard let s = current else { return }
        results.append(Result(screen: s.screen, task: s.task, taps: s.taps, backs: s.backs, cancels: s.cancels,
                              hiddenInfoTaps: s.hiddenInfoTaps, wrongConfirms: s.wrongConfirms,
                              seconds: now() - s.start, completed: completed))
        current = nil
    }
    /// GPT가 개편 전후를 비교할 CSV 한 장.
    func csv() -> String {
        var out = "screen,task,taps,hiddenInfoTaps,backs,cancels,wrongConfirms,seconds,completed\n"
        for r in results {
            out += "\(r.screen),\(r.task),\(r.taps),\(r.hiddenInfoTaps),\(r.backs),\(r.cancels),\(r.wrongConfirms),\(String(format: "%.1f", r.seconds)),\(r.completed)\n"
        }
        return out
    }
}
