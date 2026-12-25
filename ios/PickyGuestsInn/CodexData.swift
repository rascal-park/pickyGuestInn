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

/// Songs of a room, opened together once its boss has been beaten (docs/art/04_SOUND_PLAN.md §5).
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
    /// Every monster in room order (rooms are in `CodexRooms.swift`, generated from docs/game/10).
    static var foes: [CodexEntry] { rooms.flatMap(\.foes) }
    static func legacyFoe(_ id: String) -> CodexEntry { legacyFoes.first { $0.id == id }! }

    static let guests: [CodexEntry] = [
        CodexEntry(id: "innkeeper", name: "루미에", role: "밤에 갇힌 여관의 주인",
                   note: "이 여관의 모든 방을 열 수 있다. 밖으로 나가는 문은 소원을 이룬 손님에게만 열린다. 루미에에게는 아직 한 번도 열리지 않았다.",
                   wish: "손님을 웃으며 배웅할 아침을 되찾는 것",
                   farewell: "", tip: "", partner: ""),
        CodexEntry(id: "hunter", name: "사냥꾼", role: "사흘에 한마디 하는 활잡이",
                   note: "말은 사흘에 한 번, 화살은 한 번에 하나. 대신 빗나가지 않는다. 평생 딱 한 번 놓쳤다는데, 그 이야기만 나오면 창밖을 본다.",
                   wish: "평생 딱 한 번 놓친 사냥감을 다시 만나는 것",
                   farewell: "등불 덕에 과녁이 잘 보였어요. 그 녀석은 또 놓쳤습니다. 이번엔 일부러 보내 줬습니다. 이제 안 쫓아도 됩니다.", tip: "", partner: ""),
        CodexEntry(id: "tailor", name: "재단사", role: "인사보다 소매를 먼저 보는 바늘잡이",
                   note: "단추 하나만 떨어져도 그냥 못 보낸다. 싸움이 한창일 때도 바늘을 들고 뛰어온다. 바늘이 지나간 자리에는 방벽이 선다.",
                   wish: "한쪽 소매만 남은 옷의 주인을 찾는 것",
                   farewell: "커튼 끝단 터진 곳, 몰래 꿰매 두었어요. 당신 앞치마도요. 언제 했게요?", tip: "", partner: ""),
        CodexEntry(id: "witch", name: "마녀", role: "문을 읽는 고고학자",
                   note: "오래된 문만 보면 싸우다 말고 멈춰 선다. 마법은 유물을 비출 불이 필요해서 배웠다. 지금은 불이 조금 과하다.",
                   wish: "문에 새겨진 글자를 끝까지 읽는 것",
                   farewell: "주문 없이 끓인 차도 마실 만하더라. 문에 적힌 글은 해석해서 끼워 뒀어. 혼자 있을 때 읽어.", tip: "", partner: ""),
        CodexEntry(id: "clockmaker", name: "시계공", role: "멈춘 시계 앞을 떠나지 않는 기술자",
                   note: "여관의 멈춘 시계 앞에 의자를 놓고 앉았다. 고칠 수 있는데 고치지 않는다. 대신 동료의 태엽을 감고, 적의 태엽은 뺀다.",
                   wish: "시계가 멈춘 진짜 이유를 알아내는 것",
                   farewell: "시계는 안 고쳤습니다. 고장이 아니었으니까요. 태엽은 감아 뒀습니다. 멈추게 한 사람만 찾으면 알아서 갈 겁니다.", tip: "", partner: ""),
        CodexEntry(id: "bard", name: "음유시인", role: "마지막 소절을 못 쓴 가수",
                   note: "모르는 노래가 없는데 끝까지 부르는 노래도 없다. 후렴만은 끝내준다. 듣고 있으면 칼이 저절로 박자를 탄다.",
                   wish: "끝나지 않은 노래의 마지막 소절을 쓰는 것",
                   farewell: "마지막 소절, 여기 두고 가요. 가사는 없어요. 제가 문을 열고 나가는 소리, 그게 끝 소절이에요.", tip: "", partner: ""),
        CodexEntry(id: "cook", name: "요리사", role: "늘 한 그릇을 더 뜨는 손",
                   note: "싸움터에도 솥을 메고 온다. 솥으로 막고, 솥으로 치고, 끝나면 그 솥에 국을 끓인다. 씻었느냐고는 묻지 않는 편이 좋다.",
                   wish: "모두가 한자리에 앉는 아침 밥상을 차리는 것",
                   farewell: "솥은 닦아 뒀고, 한 그릇 남겨 뒀어요. 당신 거예요. 늘 마지막에 먹잖아요.", tip: "", partner: ""),
        CodexEntry(id: "swordsman", name: "검사", role: "비긴 승부를 못 잊는 싸움꾼",
                   note: "약해진 적을 놓치지 않는다. 비겁한 게 아니라 예의라고 한다. 끝은 짧을수록 좋단다. 사냥꾼 앞에서만 말이 길어진다.",
                   wish: "사냥꾼과 끝내지 못한 승부를 다시 하는 것",
                   farewell: "승부는 또 비겼습니다. 다시 올 핑계가 생겼군요. 솔직히 말하면, 조금 봐줬습니다. 서로요.", tip: "", partner: ""),
        CodexEntry(id: "librarian", name: "사서", role: "연체를 용서하지 않는 마법사",
                   note: "가장 튼튼한 적에게 책갈피를 꽂는다. 다음에 이어서 때리라는 뜻이다. 목소리는 늘 작다. 화가 나면 더 작아진다.",
                   wish: "반납되지 않은 책의 마지막 장을 찾는 것",
                   farewell: "빌린 방명록은 제자리에 두었습니다. 빈 쪽이 아직 많더군요. 천천히 채우세요. 연체료는 없습니다.", tip: "", partner: ""),
        CodexEntry(id: "potter", name: "도공", role: "깨진 그릇을 모으는 장인",
                   note: "흙을 두 겹 두르고 앞에 선다. 맞을 때마다 맑은 소리가 난다. 소리가 탁해지면 비키라는데, 정작 본인은 비킨 적이 없다.",
                   wish: "깨져도 다시 쓸 수 있는 그릇을 굽는 것",
                   farewell: "찻잔 하나를 두고 갑니다. 금이 가면 버리지 말고 불러 주세요. 고친 금 자리가 제일 예쁘거든요. 같이 버틴 자국이니까요.", tip: "", partner: ""),
        CodexEntry(id: "courier", name: "배달부", role: "한 통을 못 전한 발 빠른 손님",
                   note: "세상에서 가장 빠르다. 본인 말이다. 편지 만 통을 전했고 한 통을 못 전했다. 그 한 통 이야기만 나오면 걸음이 느려진다.",
                   wish: "마지막 한 통을 제 주인에게 전하는 것",
                   farewell: "배달 끝! 받는 분이 안 계셔서 문 앞에 두고 갑니다. 대신 읽지는 마세요. 읽고 싶어도 꾹 참으세요.", tip: "", partner: ""),
        CodexEntry(id: "ferryman", name: "뱃사공", role: "돌아온 사람을 세는 사공",
                   note: "강이 없는 곳에서도 노를 놓지 않는다. 적은 밀어내고 동료는 끌어당긴다. 배에서 하던 일과 똑같다고 한다.",
                   wish: "강 건너에 두고 온 고향으로 돌아가는 것",
                   farewell: "노에 눈금 하나 새겼습니다. 가는 쪽이 아니라 오는 쪽에요. 그러니 저는 또 와야 합니다.", tip: "", partner: ""),
        CodexEntry(id: "giant", name: "거인", role: "문틀에 사과하는 큰 손님",
                   note: "누구보다 크고 누구보다 조심스럽다. 발을 한 번 구르면 다들 멈춘다. 그러고는 마루에게 미안하다고 한다.",
                   wish: "작은 의자에 앉아 다 같이 차를 마시는 것",
                   farewell: "작은 의자에 앉아 봤어요. 안 부서졌어요. 정말이에요. …옆에 있던 의자는 죄송해요.", tip: "", partner: ""),
        CodexEntry(id: "bathkeeper", name: "목욕탕지기", role: "마지막 손님을 기다리는 물지기",
                   note: "손만 잡아 보고 물 온도를 맞춘다. 싸움터에서도 더운물을 끊지 않는다. 적에게도 한 바가지 권한 적이 있다. 거절당했다.",
                   wish: "오지 않은 마지막 손님께 더운물을 내주는 것",
                   farewell: "물은 아직 따뜻해요. 기다리던 손님은 안 오셨지만, 덕분에 제가 오래 몸을 담갔네요. 참 좋더라고요.", tip: "", partner: ""),
        CodexEntry(id: "guide", name: "안내인", role: "아직 못 간 곳이 있는 길잡이",
                   note: "처음 온 곳에서도 화장실부터 안다. 가장 위험한 적을 손가락으로 가리킨다. 예의는 아니지만 효과는 확실하다.",
                   wish: "길 잃은 이를 한 명도 빠짐없이 데려다주는 것",
                   farewell: "지도에 이 여관을 그려 넣었어요. ‘쉬어 갈 자리’ 맨 위에요. 나가는 길도 크게 그렸어요.", tip: "", partner: ""),
        CodexEntry(id: "rabbit", name: "토끼", role: "절구를 도둑맞은 달의 손님",
                   note: "가만히 있는 법을 모른다. 맞을 것 같으면 이미 거기 없다. 달에서 왔다는데 아무도 안 믿는다. 떡을 먹어 보면 믿게 된다.",
                   wish: "사라진 절구를 되찾는 것",
                   farewell: "떡 두 개 놓고 가! 하나는 네 거, 하나는 절구 빌려 간 사람 거. 맛있으면 돌려주겠지 뭐.", tip: "", partner: ""),
        CodexEntry(id: "dragon", name: "용", role: "촛불만큼 작아진 산의 불",
                   note: "한때 산 하나를 밝혔다. 지금은 숨을 크게 들이마셔야 방 하나를 데운다. 그래도 자세만은 산꼭대기에 있을 때 그대로다.",
                   wish: "작아진 불을 다시 키우는 것",
                   farewell: "벽난로에 내 불을 조금 나눠 두었다. 장작은 네가 넣어라. 꺼지면 알 수 있다. 바로 온다.", tip: "", partner: ""),
    ]

    static let legacyFoes: [CodexEntry] = [
        CodexEntry(id: "slime", name: "슬라임", role: "",
                   note: "등에 난 새싹이 통통 튈 때마다 흔들린다. 혼자일 때는 눈치를 본다. 둘이면 덤비고, 셋이면 용감하다.",
                   wish: "", farewell: "", tip: "", partner: ""),
        CodexEntry(id: "slime_warrior", name: "슬라임전사", role: "",
                   note: "방패를 들었다. 어디서 났는지는 모른다. 우리 부엌의 냄비 뚜껑이 하나 없어지긴 했다.",
                   wish: "", farewell: "", tip: "", partner: ""),
        CodexEntry(id: "slime_mage", name: "슬라임법사", role: "",
                   note: "빛 구슬을 굴리다 가끔 제 발에 떨어뜨린다. 발이 있는지는 모르겠다. 뒤에서 쏘니 먼저 잡는다.",
                   wish: "", farewell: "", tip: "", partner: ""),
        CodexEntry(id: "slime_king", name: "슬라임킹", role: "첫 번째 밤의 보스",
                   note: "새싹이 왕관처럼 자랐다. 네 번째마다 온몸으로 바닥을 내리친다. 반으로 줄면 갈라진다. 왕이 여럿이 된다.",
                   wish: "", farewell: "", tip: "", partner: ""),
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

    /// Foes the player has beaten at least once: opens the songs of the room in the diary.
    private static let beatenKey = "inn.codex.beaten"
    static var beaten: Set<String> {
        if revealAll { return Set(CodexBook.foes.map(\.id)) }
        return Set(store.stringArray(forKey: beatenKey) ?? [])
    }
    static func beat(_ ids: [String]) { for id in Set(ids) { add(id, to: beatenKey) } }

    static func see(_ id: String) { add(id, to: seenKey) }
    /// 배웅 (docs/game/04 §4): the guest left after their 소원 came true.
    static func farewell(_ id: String) { add(id, to: farewellKey) }

    private static func add(_ id: String, to key: String) {
        if TestMode.on { return }
        var list = store.stringArray(forKey: key) ?? []
        if !list.contains(id) { list.append(id); store.set(list, forKey: key) }
    }
}
