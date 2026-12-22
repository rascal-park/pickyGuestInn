import Foundation

/// 수상한 문 (docs: 이벤트 방). A door that skips the fight: gambling, trade, rest or a meeting. Numbers in the options are the rules in JourneyState.chooseEvent.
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
        GameEvent(id: "roulette", name: "낡은 룰렛", kind: "도박", text: "아무도 없는데 룰렛이 돌고 있다. 반은 금빛, 반은 빈 칸. 구슬이 어서 걸라는 듯 통통 튄다.",
                  options: [EventOption(id: 0, text: "20골드를 건다 (50%: 60골드)", cost: 20), EventOption(id: 1, text: "지나간다")]),
        GameEvent(id: "peddler", name: "떠돌이의 거래", kind: "거래", text: "짐을 산더미처럼 진 사람이 소품을 내민다. “돈은 됐고, 기운을 조금 나눠 주게.”",
                  options: [EventOption(id: 0, text: "소품을 받는다 (전원 체력 -25%)"), EventOption(id: 1, text: "35골드를 받고 돌려보낸다")]),
        GameEvent(id: "bed", name: "비어 있는 침대", kind: "휴식", text: "방금 정돈한 듯한 침대가 하나 있다. 베개가 아직 따뜻하다. 옆의 장부에는 퇴실 날짜가 모두 비어 있다.",
                  options: [EventOption(id: 0, text: "잔다 (전원 체력 50% 회복)"), EventOption(id: 1, text: "칼을 간다 (공격 +6%)")]),
        GameEvent(id: "well", name: "속삭이는 우물", kind: "도박", text: "“소원을 말해 봐.” 우물 바닥에서 목소리가 올라온다. 친절한 목소리다. 그게 조금 걸린다.",
                  options: [EventOption(id: 0, text: "빈다 (50%: 체력 +10% / 50%: 전원 체력 -20%)"), EventOption(id: 1, text: "지나간다")]),
        GameEvent(id: "cards", name: "카드 상인", kind: "거래", text: "엎어 놓은 카드 뒤로 손만 보인다. “값은 정해져 있고, 운은 정해져 있지 않습니다.”",
                  options: [EventOption(id: 0, text: "일반 카드 한 장 (30골드)", cost: 30), EventOption(id: 1, text: "희귀 카드 한 장 (70골드)", cost: 70), EventOption(id: 2, text: "지나간다")]),
        GameEvent(id: "lost", name: "길 잃은 손님", kind: "만남", text: "누군가 같은 자리를 빙빙 돌고 있다. “저, 여관이 어디죠? 아까부터 여관 안이라는데요.”",
                  options: [EventOption(id: 0, text: "함께 간다 (손님 한 명 합류, 빈자리 필요)"), EventOption(id: 1, text: "길을 알려 준다 (20골드)")]),
        GameEvent(id: "mirror", name: "금 간 거울", kind: "도박", text: "거울 속의 여관은 아침이다. 거울 속의 우리가 이쪽을 보며 손을 흔든다. 우리는 흔들지 않았다.",
                  options: [EventOption(id: 0, text: "손을 넣는다 (저주 카드 한 장)"), EventOption(id: 1, text: "거울을 깬다 (40골드, 전원 체력 -15%)")]),
        GameEvent(id: "campfire", name: "모닥불 이야기", kind: "휴식", text: "모닥불 곁에서 누군가 옛이야기를 한다. 손님을 너무 좋아해서 문을 잠근 여관 주인 이야기다.",
                  options: [EventOption(id: 0, text: "듣고 쉬어 간다 (체력 30% 회복, 20골드)"), EventOption(id: 1, text: "불씨를 얻는다 (공격 간격 -4%)")]),
    ]
    static func event(_ id: String) -> GameEvent? { events.first { $0.id == id } }
}
