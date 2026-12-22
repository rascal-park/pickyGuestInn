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

/// One page of the observation diary: a room, its three ordinary monsters and its boss.
struct CodexRoom: Identifiable {
    let id: String
    let name: String
    let intro: String
    let foes: [CodexEntry]
}

/// Songs of a room, opened together once its boss has been beaten (docs/41_SOUND_PLAN.md §5).
struct CodexSong: Identifiable {
    let file: String, name: String, place: String
    var id: String { file }

    private static let names: [String: (room: String, boss: String)] = [
        "first": ("물웅덩이 산책", "왕관 쓴 젤리"), "graveyard": ("안개 묘비", "녹슨 맹세"), "anthill": ("만 개의 발소리", "여왕의 방"),
        "wolf": ("푸른 숨소리", "보름의 우두머리"), "mushroom": ("보랏빛 포자", "큰 갓 아래"), "plains": ("노을 흙먼지", "맨 앞줄"),
        "harbor": ("젖은 밧줄", "부두의 난투"), "clocktower": ("멈춘 초침", "열세 번째 종"), "mountain": ("붉은 암벽", "용왕의 그림자"),
        "abyss": ("낮춘 등불", "어둠이 센 숫자"), "dawn": ("문틈의 빛", "떠나지 못하게"),
    ]

    static func list(_ room: CodexRoom) -> [CodexSong] {
        guard let name = names[room.id], let boss = room.foes.last else { return [] }
        let key = room.id == "first" ? "slime" : room.id
        return [CodexSong(file: "bgm_room_" + key, name: name.room, place: room.name), CodexSong(file: "bgm_boss_" + key, name: name.boss, place: boss.name)]
            + (room.id == "dawn" ? [CodexSong(file: "bgm_boss_dawn_rush", name: "새벽 재촉", place: "마지막 단계")] : [])
    }
}

enum CodexBook {
    /// Every monster in room order (rooms are in `CodexRooms.swift`, generated from docs/11).
    static var foes: [CodexEntry] { rooms.flatMap(\.foes) }
    static func legacyFoe(_ id: String) -> CodexEntry { legacyFoes.first { $0.id == id }! }

    static let guests: [CodexEntry] = [
        CodexEntry(id: "innkeeper", name: "여관주인", role: "열쇠를 쥔 여관의 주인",
                   note: "밤이 끝나지 않는 여관을 지키는 사람. 열쇠 하나로 객실 문 너머의 세계를 연다.",
                   wish: "이 여관에 아침을 데려오는 것", farewell: "", tip: "", partner: ""),
        CodexEntry(id: "hunter", name: "사냥꾼", role: "말수 적은 활잡이",
                   note: "무표정하지만 화살은 정확하다. 숨을 고른 화살에는 불을 얹는다.",
                   wish: "끝내 놓친 사냥감의 자취를 찾는 것",
                   farewell: "등불 덕에 과녁이 잘 보였어요. 다음 사냥철에 또 올게요.", tip: "", partner: ""),
        CodexEntry(id: "tailor", name: "재단사", role: "명랑한 바늘잡이",
                   note: "언제나 웃으며 앞에 선다. 바늘 끝에서 방벽이 펼쳐진다.",
                   wish: "세상에 하나뿐인 옷을 완성하는 것",
                   farewell: "커튼 끝단 터진 곳, 몰래 꿰매 두었어요.", tip: "", partner: ""),
        CodexEntry(id: "witch", name: "마녀", role: "도도한 고고학자",
                   note: "오래된 문 너머의 유물을 쫓는다. 마법종 소리와 함께 불길이 퍼진다.",
                   wish: "문 너머에 잠든 고대의 기록을 읽는 것",
                   farewell: "주문 없이 끓인 차도 맛있다는 걸 배웠어요.", tip: "", partner: ""),
        CodexEntry(id: "clockmaker", name: "시계공", role: "멈춘 시계를 고치는 지원가",
                   note: "여관의 멈춘 시계 앞에서 오래 서성인다. 태엽을 감아 동료의 손놀림을 재촉하고 적의 걸음을 멈춘다.",
                   wish: "멈춘 시계를 다시 돌리는 것", farewell: "시계는 안 고쳤어요. 대신 언제든 움직일 수 있게 태엽만 감아 뒀습니다.", tip: "", partner: ""),
        CodexEntry(id: "bard", name: "음유시인", role: "끝나지 않는 노래를 짓는 지원가",
                   note: "후렴이 울리는 동안 동료의 공격이 세진다.",
                   wish: "마지막 노래를 완성하는 것", farewell: "마지막 소절을 두고 가요. 문을 열 때마다 들릴 거예요.", tip: "", partner: ""),
        CodexEntry(id: "cook", name: "요리사", role: "따뜻한 밥을 차리는 회복가",
                   note: "든든한 체격으로 한 솥 가득 끓여 모두에게 나누고, 가장 지친 동료에게는 한 그릇 더 준다.",
                   wish: "따뜻한 밥을 먹이는 것", farewell: "솥은 닦아 뒀고, 한 그릇 남겨 뒀어요. 식기 전에 드세요.", tip: "", partner: ""),
        CodexEntry(id: "swordsman", name: "검사", role: "승부를 청하는 근접 전사",
                   note: "가장 약해진 적을 찾아 단번에 끝낸다. 쓰러뜨리면 숨을 빨리 되찾는다.",
                   wish: "사냥꾼과 겨뤄 보는 것", farewell: "승부는 비겼습니다. 다시 올 핑계가 생겼군요.", tip: "", partner: ""),
        CodexEntry(id: "librarian", name: "사서", role: "잃어버린 책장을 찾는 마법사",
                   note: "가장 튼튼한 적에게 먹물 책갈피를 꽂는다. 표식이 찍힌 적은 더 아프게 맞는다.",
                   wish: "잃어버린 책의 마지막 장을 찾는 것", farewell: "빌린 방명록은 제자리에. 빈 쪽에는 책갈피를 꽂아 두었습니다.", tip: "", partner: ""),
        CodexEntry(id: "potter", name: "도공", role: "깨지지 않는 그릇을 굽는 방어가",
                   note: "흙을 두 겹으로 구워 자신과 앞줄을 감싼다.",
                   wish: "깨지지 않는 그릇을 굽는 것", farewell: "찻잔 하나를 두고 갑니다. 금이 가면 버리지 말고 불러 주세요.", tip: "", partner: ""),
        CodexEntry(id: "courier", name: "배달부", role: "누구보다 빠른 원거리 손님",
                   note: "공격 간격이 가장 짧다. 못 전한 편지를 가슴에 품고 있다.",
                   wish: "못 전한 편지를 전하는 것", farewell: "배달 끝! 받는 분이 안 계셔서, 문 앞에 두고 갑니다.", tip: "", partner: ""),
        CodexEntry(id: "ferryman", name: "뱃사공", role: "강 건너를 그리워하는 손님",
                   note: "노를 저어 앞을 막는 것들을 밀어내고 지친 동료를 다독인다.",
                   wish: "강 건너 옛 고향에 가는 것", farewell: "노에 눈금 하나 새겼습니다. 다음엔 반대쪽에 새기러 오지요.", tip: "", partner: ""),
        CodexEntry(id: "giant", name: "거인", role: "여관 문이 낮은 큰 손님",
                   note: "체력이 가장 높다. 발을 구르면 앞에 선 것들이 비틀거린다. 작은 의자에 앉아 보는 게 꿈이다.",
                   wish: "작은 몸으로 여관에 앉아 보는 것", farewell: "작은 의자에 앉아 봤어요. 안 부서졌어요. 정말이에요.", tip: "", partner: ""),
        CodexEntry(id: "bathkeeper", name: "목욕탕지기", role: "따뜻한 물을 내어 주는 회복가",
                   note: "따뜻한 물로 모두의 몸을 천천히 데워 준다. 쉬는 시간에도 회복이 늘어난다.",
                   wish: "마지막 손님께 따뜻한 물을 내주는 것", farewell: "물은 아직 따뜻해요. 다음 손님께 양보할게요.", tip: "", partner: ""),
        CodexEntry(id: "guide", name: "안내인", role: "길 잃은 이를 문 앞까지 데려다주는 손님",
                   note: "문 너머의 기척을 먼저 읽고, 가장 위험한 적을 가리킨다.",
                   wish: "길 잃은 이들을 문 앞까지 데려다주는 것", farewell: "지도에 이 여관을 그려 넣었어요. ‘쉬어 갈 자리’ 맨 위에요.", tip: "", partner: ""),
        CodexEntry(id: "rabbit", name: "토끼", role: "달에서 온 날쌘 손님",
                   note: "높이 뛰어 뒤에 숨은 적을 찌르고 공격을 피한다. 달에 두고 온 절구를 찾는 중이다.",
                   wish: "달에 두고 온 절구를 찾는 것", farewell: "떡 두 개 놓고 가! 하나는 주인 거, 하나는 절구 빌려 간 사람 거.", tip: "", partner: ""),
        CodexEntry(id: "dragon", name: "용", role: "작아진 불꽃을 지닌 화력가",
                   note: "크게 숨을 들이마신 뒤 넓게 불꽃을 뿜는다. 불꽃은 아직 작지만 꺼지지 않았다.",
                   wish: "작아진 불꽃을 다시 키우는 것", farewell: "벽난로에 내 불을 조금 나눠 뒀다. 꺼지지 않을 거야.", tip: "", partner: ""),
    ]

    static let legacyFoes: [CodexEntry] = [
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

    /// The first four are in the party from the start; every other guest is written in once they have been welcomed.
    private static let metKey = "inn.codex.met"
    static let startGuests: Set<String> = ["innkeeper", "hunter", "tailor", "witch"]
    static var met: Set<String> {
        if revealAll { return Set(CodexBook.guests.map(\.id)) }
        return startGuests.union(store.stringArray(forKey: metKey) ?? [])
    }
    /// Call when a guest joins the party. Second faces (hunter_b ...) count as their original.
    static func meet(_ id: String) { add(id, to: metKey) }

    static var farewelled: Set<String> {
        if revealAll { return Set(CodexBook.guests.map(\.id)) }
        return Set(store.stringArray(forKey: farewellKey) ?? [])
    }

    /// Foes the player has beaten at least once: opens 공략 in the diary.
    private static let beatenKey = "inn.codex.beaten"
    static var beaten: Set<String> {
        if revealAll { return Set(CodexBook.foes.map(\.id)) }
        return Set(store.stringArray(forKey: beatenKey) ?? [])
    }
    static func beat(_ ids: [String]) { for id in Set(ids) { add(id, to: beatenKey) } }

    static func see(_ id: String) { add(id, to: seenKey) }
    /// 배웅 (docs/39 §4): the guest left after their 소원 came true.
    static func farewell(_ id: String) { add(id, to: farewellKey) }

    private static func add(_ id: String, to key: String) {
        if TestMode.on { return }
        var list = store.stringArray(forKey: key) ?? []
        if !list.contains(id) { list.append(id); store.set(list, forKey: key) }
    }
}
