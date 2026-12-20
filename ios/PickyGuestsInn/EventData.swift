import Foundation

/// 수상한 문 (docs: 이벤트 방). A door that skips the fight: gambling, trade, rest or a meeting. Names and texts are drafts for GPT to replace.
struct EventOption: Identifiable {
    let id: Int
    let text: String
    var cost = 0           // gold paid when chosen
}
struct GameEvent: Identifiable {
    let id: String, name: String, kind: String, text: String
    let options: [EventOption]
}

enum EventData {
    static let events: [GameEvent] = [
        GameEvent(id: "roulette", name: "낡은 룰렛", kind: "도박", text: "문 안쪽에 구슬 룰렛이 놓여 있다. 반은 금빛, 반은 빈 칸이다.",
                  options: [EventOption(id: 0, text: "20골드를 건다 (50%: 60골드)", cost: 20), EventOption(id: 1, text: "지나간다")]),
        GameEvent(id: "peddler", name: "떠돌이의 거래", kind: "거래", text: "짐을 진 사람이 소품을 내민다. 값은 골드가 아니라 체력이라고 한다.",
                  options: [EventOption(id: 0, text: "소품을 받는다 (전원 체력 -25%)"), EventOption(id: 1, text: "35골드를 받고 돌려보낸다")]),
        GameEvent(id: "bed", name: "비어 있는 침대", kind: "휴식", text: "깨끗한 침대 하나가 놓여 있다. 누구의 것도 아닌 것 같다.",
                  options: [EventOption(id: 0, text: "잔다 (전원 체력 50% 회복)"), EventOption(id: 1, text: "칼을 간다 (공격 +6%)")]),
        GameEvent(id: "well", name: "속삭이는 우물", kind: "도박", text: "우물 바닥에서 소원을 들어주겠다는 소리가 올라온다.",
                  options: [EventOption(id: 0, text: "빈다 (50%: 체력 +10% / 50%: 전원 체력 -20%)"), EventOption(id: 1, text: "지나간다")]),
        GameEvent(id: "cards", name: "카드 상인", kind: "거래", text: "탁자에 카드가 엎어져 있다. 값은 고정이고 무엇이 나올지는 모른다.",
                  options: [EventOption(id: 0, text: "일반 카드 한 장 (30골드)", cost: 30), EventOption(id: 1, text: "희귀 카드 한 장 (70골드)", cost: 70), EventOption(id: 2, text: "지나간다")]),
        GameEvent(id: "lost", name: "길 잃은 손님", kind: "만남", text: "여관을 찾는 손님이 문 안에서 서성이고 있다.",
                  options: [EventOption(id: 0, text: "함께 간다 (손님 한 명 합류, 빈자리 필요)"), EventOption(id: 1, text: "길을 알려 준다 (20골드)")]),
        GameEvent(id: "mirror", name: "금 간 거울", kind: "도박", text: "거울 속 여관이 조금 더 밝다. 금이 간 틈으로 손이 들어갈 것 같다.",
                  options: [EventOption(id: 0, text: "손을 넣는다 (저주 카드 한 장)"), EventOption(id: 1, text: "거울을 깬다 (40골드, 전원 체력 -15%)")]),
        GameEvent(id: "campfire", name: "모닥불 이야기", kind: "휴식", text: "모닥불 곁에서 누군가 옛이야기를 하고 있다.",
                  options: [EventOption(id: 0, text: "듣고 쉬어 간다 (체력 30% 회복, 20골드)"), EventOption(id: 1, text: "불씨를 얻는다 (공격 간격 -4%)")]),
    ]
    static func event(_ id: String) -> GameEvent? { events.first { $0.id == id } }
}
