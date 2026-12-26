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
