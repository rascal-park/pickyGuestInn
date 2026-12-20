import Foundation

/// One page of the guestbook (a guest) or of the observation diary (a monster).
/// Numbers come from `BattleScene.specs`, so the books always match the fight.
struct CodexEntry: Identifiable {
    let id: String
    let name: String
    let role: String
    let note: String
    /// Guests: the wish and what they write when they leave. Monsters: how to deal with them.
    let wish: String
    let farewell: String
    let tip: String
    let partner: String

    var spec: BattleScene.Spec? { BattleScene.specs[id] }
}

enum CodexBook {
    static let guests: [CodexEntry] = [
        CodexEntry(id: "innkeeper", name: "여관주인", role: "열쇠를 쥔 여관의 주인",
                   note: "밤이 끝나지 않는 여관을 지키는 사람. 열쇠 하나로 객실 문 너머의 세계를 연다.",
                   wish: "이 여관에 아침을 데려오는 것", farewell: "", tip: "", partner: "재단사 · 바늘 방벽"),
        CodexEntry(id: "hunter", name: "사냥꾼", role: "말수 적은 활잡이",
                   note: "무표정하지만 화살은 정확하다. 세 번째 화살에는 불을 얹는다.",
                   wish: "끝내 놓친 사냥감의 자취를 찾는 것",
                   farewell: "등불 덕에 과녁이 잘 보였어요. 다음 사냥철에 또 올게요.", tip: "", partner: "마녀 · 불꽃 사냥"),
        CodexEntry(id: "tailor", name: "재단사", role: "명랑한 바늘잡이",
                   note: "언제나 웃으며 앞에 선다. 바늘 끝에서 방벽이 펼쳐진다.",
                   wish: "세상에 하나뿐인 옷을 완성하는 것",
                   farewell: "커튼 끝단 터진 곳, 몰래 꿰매 두었어요.", tip: "", partner: "여관주인 · 바늘 방벽"),
        CodexEntry(id: "witch", name: "마녀", role: "도도한 고고학자",
                   note: "오래된 문 너머의 유물을 쫓는다. 마법종 소리와 함께 불길이 퍼진다.",
                   wish: "문 너머에 잠든 고대의 기록을 읽는 것",
                   farewell: "주문 없이 끓인 차도 맛있다는 걸 배웠어요.", tip: "", partner: "사냥꾼 · 불꽃 사냥"),
    ]

    static let foes: [CodexEntry] = [
        CodexEntry(id: "slime", name: "슬라임", role: "",
                   note: "등의 새싹이 통통 튈 때마다 흔들린다. 겁이 많아 보이지만 떼로 덮친다.",
                   wish: "", farewell: "", tip: "앞열에 튼튼한 동료를 세운다.", partner: ""),
        CodexEntry(id: "slime_warrior", name: "슬라임전사", role: "",
                   note: "작은 방패를 들고 앞장서 달려든다. 일반 슬라임보다 단단하다.",
                   wish: "", farewell: "", tip: "원거리 동료로 먼저 줄인다.", partner: ""),
        CodexEntry(id: "slime_mage", name: "슬라임법사", role: "",
                   note: "뒤에서 빛 구슬을 굴려 멀리서 쏜다. 몸이 약하다.",
                   wish: "", farewell: "", tip: "마녀의 범위 공격으로 한꺼번에 잡는다.", partner: ""),
        CodexEntry(id: "slime_king", name: "슬라임킹", role: "첫 번째 밤의 보스",
                   note: "새싹이 왕관처럼 자란 거대한 슬라임. 네 번째 공격마다 바닥을 내리친다.",
                   wish: "", farewell: "", tip: "앞열 체력을 채우고 방벽을 씌운다.", partner: ""),
    ]
}

/// What the player has seen. Guests are the party from the start; monsters are written down when first met in a fight.
/// Launch with `-revealAll` to show every page.
enum CodexRecord {
    private static let store = UserDefaults.standard
    private static let seenKey = "inn.codex.seen"
    private static let farewellKey = "inn.codex.farewell"
    private static var revealAll: Bool { ProcessInfo.processInfo.arguments.contains("-revealAll") }

    static var seen: Set<String> {
        if revealAll { return Set(CodexBook.foes.map(\.id)) }
        return Set(store.stringArray(forKey: seenKey) ?? [])
    }

    static var farewelled: Set<String> {
        if revealAll { return Set(CodexBook.guests.map(\.id)) }
        return Set(store.stringArray(forKey: farewellKey) ?? [])
    }

    static func see(_ id: String) { add(id, to: seenKey) }
    /// Call when a guest leaves after their wish came true (the departure scene is not built yet).
    static func farewell(_ id: String) { add(id, to: farewellKey) }

    private static func add(_ id: String, to key: String) {
        var list = store.stringArray(forKey: key) ?? []
        if !list.contains(id) { list.append(id); store.set(list, forKey: key) }
    }
}
