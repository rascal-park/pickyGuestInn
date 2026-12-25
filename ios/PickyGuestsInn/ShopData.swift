import Foundation
import CoreGraphics

/// docs/game/11_ECONOMY.md, docs/game/03 §12. Card = a guest gets stronger (numbers, basic attack, skill, synergy). Relic = a rule of the inn changes
/// (waves, gold, shop, rewards, maintenance, boss nights). In `text` everything after "\n" is the price the player pays: the screens show it in red.
enum CardGrade: Int, CaseIterable, Comparable {
    case common, uncommon, rare, epic
    var name: String { ["일반", "고급", "희귀", "에픽"][rawValue] }
    var price: Int { [30, 45, 85, 150][rawValue] }
    static func < (a: CardGrade, b: CardGrade) -> Bool { a.rawValue < b.rawValue }
}
struct ShopCard: Identifiable {
    let id: String, name: String, grade: CardGrade, text: String
    var attack: CGFloat = 1, hp: CGFloat = 1, haste: CGFloat = 1, heal: CGFloat = 0
    var cursed = false      // strong upside with a real cost (docs/game/11): never sold at full price, offered as a night reward
    // docs/game/17 expansion. `rule` cards change behaviour instead of stats; the battle reads them through JourneyState.ruleFlags.
    var rule: String? = nil
    var needsGuest: String? = nil      // only offered while this guest is in the party
    var needsSynergy: String? = nil    // only offered while this synergy is active
    var pair: [String]? = nil          // 짝 카드: both guests must be in the party
    var quote: String? = nil           // one line of the pair
    /// Made for this party: guest, synergy and pair cards.
    var fits: Bool { needsGuest != nil || needsSynergy != nil || pair != nil }
    var base: Int { grade.price }
    var line: String { text.replacingOccurrences(of: "\n", with: ", ") }     // one-line form for logs
    var unique: Bool { rule != nil }   // rule cards cannot be taken twice
}
struct ShopRelic: Identifiable {
    let id: String, name: String, base: Int, grade: CardGrade, text: String
    let kind: String        // 살림 (gold, shop, rewards, maintenance) / 전투 (waves, bosses) / 손님 (synergy, wishes, farewells)
}

enum ShopData {
    // docs/game/04 §3: four grades. No two cards share an effect; the ids of the old cards stay where the art fits.
    static let commons: [ShopCard] = [
        ShopCard(id: "c_blade", name: "날 선 칼날", grade: .common, text: "공격 +12%", attack: 1.12),
        ShopCard(id: "c_coat", name: "두꺼운 외투", grade: .common, text: "체력 +10%", hp: 1.10),
        ShopCard(id: "c_gear", name: "기름 친 톱니", grade: .common, text: "공격 간격 -8%", haste: 0.92),
        ShopCard(id: "c_soup", name: "따뜻한 수프", grade: .common, text: "전원 체력 40% 회복", heal: 0.4),
        ShopCard(id: "c_scarf", name: "털목도리", grade: .common, text: "동료마다 밤에 처음 맞는 공격의 피해 -40%", rule: "c_scarf"),
        ShopCard(id: "c_socks", name: "두꺼운 양말", grade: .common, text: "앞열 체력 +10%", rule: "c_socks"),
        ShopCard(id: "c_whetstone", name: "작은 숫돌", grade: .common, text: "뒷열 공격 +15%", rule: "c_whetstone"),
        ShopCard(id: "c_candle", name: "초 한 자루", grade: .common, text: "밤을 시작할 때 전원 마나 +10", rule: "c_candle"),
    ]
    static let uncommons: [ShopCard] = [
        ShopCard(id: "cc_opener", name: "선수", grade: .uncommon, text: "[평타] 파도마다 각자 첫 공격 +60%", rule: "cc_opener"),
        ShopCard(id: "cc_finisher", name: "마무리", grade: .uncommon, text: "[평타] 체력 40% 이하 적에게 +50%", rule: "cc_finisher"),
        ShopCard(id: "cc_focus", name: "한 놈만", grade: .uncommon, text: "[평타] 같은 적을 이어 때리면 +8%씩 (최대 5번)", rule: "cc_focus"),
        ShopCard(id: "cc_relay", name: "이어달리기", grade: .uncommon, text: "[평타] 처치하면 전원의 다음 공격 간격 -40%", rule: "cc_relay"),
        ShopCard(id: "cc_crowd", name: "인파", grade: .uncommon, text: "[평타] 적이 4명 이상이면 옆 적도 절반 피해", rule: "cc_crowd"),
        ShopCard(id: "cc_revenge", name: "앙갚음", grade: .uncommon, text: "[평타] 맞은 피해의 30%를 다음 공격에 실음", rule: "cc_revenge"),
        ShopCard(id: "c_dagger", name: "작은 단검", grade: .uncommon, text: "[평타] 각자 다섯 번째 공격마다 피해 2.2배", rule: "c_dagger"),
        ShopCard(id: "r_wind", name: "한밤의 바람", grade: .uncommon, text: "두 번째 파도부터 파도가 시작될 때 전원 마나 +18", rule: "r_wind"),
        ShopCard(id: "r_morn", name: "아침 한 모금", grade: .uncommon, text: "밤의 마지막 파도가 시작될 때 전원 체력 15% 회복", rule: "r_morn"),
        ShopCard(id: "cu_tip", name: "팁 항아리", grade: .uncommon, text: "스킬로 적을 쓰러뜨리면 5G (밤마다 최대 25G)", rule: "cu_tip"),
        ShopCard(id: "cu_lastcall", name: "마지막 주문", grade: .uncommon, text: "동료가 쓰러지면 남은 전원의 마나가 가득 참", rule: "cu_lastcall"),
        ShopCard(id: "cc_broom", name: "넓은 빗자루", grade: .uncommon, text: "[평타] 세 번째 공격마다 옆 적도 같은 피해", rule: "cc_broom"),
        ShopCard(id: "cc_peek", name: "문틈 엿보기", grade: .uncommon, text: "[평타] 뒷줄 적에게 +60%", rule: "cc_peek"),
        ShopCard(id: "cc_tea", name: "식은 차", grade: .uncommon, text: "[평타] 스킬을 쓴 뒤 첫 공격 피해 2배", rule: "cc_tea"),
        ShopCard(id: "cc_firewood", name: "마른 장작", grade: .uncommon, text: "[평타] 불붙은 적을 때리면 마나 +6", rule: "cc_firewood"),
        ShopCard(id: "cu_map", name: "접은 지도", grade: .uncommon, text: "방이 주는 골드와 회복 +50%", rule: "cu_map"),
        ShopCard(id: "cc_snack", name: "야식 한 접시", grade: .uncommon, text: "파도가 끝날 때마다 전원 체력 6% 회복", rule: "cc_snack"),
        ShopCard(id: "cc_stance", name: "반듯한 자세", grade: .uncommon, text: "앞열이 체력 절반이 되면 3초간 받는 피해 -30% (동료당 밤 1번)", rule: "cc_stance"),
        ShopCard(id: "cu_receipt", name: "깨끗한 영수증", grade: .uncommon, text: "아무도 쓰러지지 않고 이기면 +12G", rule: "cu_receipt"),
    ]
    static let rares: [ShopCard] = [
        ShopCard(id: "cc_grit", name: "버티기", grade: .rare, text: "쓰러질 피해에 체력 1로 버팀 (동료당 밤 1번)\n정비 회복 -10%p", rule: "cc_grit"),
        ShopCard(id: "cc_duel", name: "일대일", grade: .rare, text: "[평타] 적이 1명 남으면 공격 간격 -45%", rule: "cc_duel"),
        ShopCard(id: "r_fang", name: "붉은 송곳니", grade: .rare, text: "적을 쓰러뜨릴 때마다 그 밤 동안 전원 공격 +4% (최대 10번)", rule: "r_fang"),
        ShopCard(id: "r_wall", name: "오래된 성벽", grade: .rare, text: "앞열이 모두 서 있는 동안 뒷열 공격 +22%", rule: "r_wall"),
        ShopCard(id: "cr_coin", name: "금화 칼날", grade: .rare, text: "가진 골드 5G마다 공격 +1% (최대 25%)", rule: "cr_coin"),
        ShopCard(id: "r_lastlamp", name: "마지막 등불", grade: .rare, text: "혼자 남으면 체력 30% 회복, 10초간 공격 2배, 받는 피해 절반 (밤 1번)", rule: "r_lastlamp"),
        ShopCard(id: "r_steps", name: "겹친 발자국", grade: .rare, text: "같은 적에게 다른 손님의 스킬이 3초 안에 이어지면 피해 +60%", rule: "r_steps"),
        ShopCard(id: "gc_hunter", name: "세 번째 화살촉", grade: .rare, text: "[스킬] 스킬 피해 +60%, 불이 4초 → 8초", rule: "gc_hunter", needsGuest: "hunter"),
        ShopCard(id: "gc_witch", name: "겹쌓인 주문", grade: .rare, text: "[스킬] 스킬 피해 +50%", rule: "gc_witch", needsGuest: "witch"),
        ShopCard(id: "gc_innkeeper", name: "넉넉한 인심", grade: .rare, text: "[스킬] 스킬 마나 -20", rule: "gc_innkeeper", needsGuest: "innkeeper"),
        ShopCard(id: "gc_tailor", name: "두 겹 방벽", grade: .rare, text: "[스킬] 방벽을 3명에게, 방벽량 +25%", rule: "gc_tailor", needsGuest: "tailor"),
        ShopCard(id: "gc_bard", name: "앙코르", grade: .rare, text: "[스킬] 후렴 6초 → 10초, 공격 보너스 25% → 40%", rule: "gc_bard", needsGuest: "bard"),
        ShopCard(id: "gc_cook", name: "큰 솥", grade: .rare, text: "[스킬] 회복량 +60%", rule: "gc_cook", needsGuest: "cook"),
        ShopCard(id: "gc_potter", name: "굳은 도자기", grade: .rare, text: "[스킬] 앞열 동료 방벽 2.5배", rule: "gc_potter", needsGuest: "potter"),
        ShopCard(id: "gc_courier", name: "지름길", grade: .rare, text: "[스킬] 스킬 피해 +35%", rule: "gc_courier", needsGuest: "courier"),
        ShopCard(id: "gc_rabbit", name: "겁 많은 발", grade: .rare, text: "[스킬] 스킬 피해 +70%, 회피 2번 → 3번", rule: "gc_rabbit", needsGuest: "rabbit"),
        ShopCard(id: "gc_giant", name: "쿵쿵 걸음", grade: .rare, text: "[스킬] 스킬 피해 2배, 기절 +0.8초", rule: "gc_giant", needsGuest: "giant"),
        ShopCard(id: "gc_dragon", name: "숨 고르기", grade: .rare, text: "[스킬] 스킬 피해 +50%, 불이 4초 → 8초", rule: "gc_dragon", needsGuest: "dragon"),
        ShopCard(id: "gc_clockmaker", name: "멈춘 오후", grade: .rare, text: "[스킬] 적 정지 0.5초 → 1초, 동료에게 주는 마나 +15%", rule: "gc_clockmaker", needsGuest: "clockmaker"),
        ShopCard(id: "gc_swordsman", name: "두 번째 칼날", grade: .rare, text: "[스킬] 스킬 피해 +25%, 처치하면 마나를 전부 회수", rule: "gc_swordsman", needsGuest: "swordsman"),
        ShopCard(id: "gc_librarian", name: "금지된 서가", grade: .rare, text: "[스킬] 스킬 피해 +30%, 표식 6초 → 10초, 표식 피해 +50%", rule: "gc_librarian", needsGuest: "librarian"),
        ShopCard(id: "gc_ferryman", name: "두 번째 나루", grade: .rare, text: "[스킬] 회복량 +80%", rule: "gc_ferryman", needsGuest: "ferryman"),
        ShopCard(id: "gc_bathkeeper", name: "끓는 욕조", grade: .rare, text: "[스킬] 2초 더 이어짐, 회복량 +30%", rule: "gc_bathkeeper", needsGuest: "bathkeeper"),
        ShopCard(id: "gc_guide", name: "밝은 등불", grade: .rare, text: "[스킬] 가리키는 시간 5초 → 8초, 회복량 +40%", rule: "gc_guide", needsGuest: "guide"),
        // synergy cards: only while that synergy (two or more members) is on
        ShopCard(id: "sc_fire", name: "옮겨붙는 불", grade: .rare, text: "불 피해 2배. 불씨 스킬을 쓰거나 불붙은 적이 쓰러지면 적 2명에게 옮겨붙음", rule: "sc_fire", needsSynergy: "불씨"),
        ShopCard(id: "k_fire", name: "불씨 항아리", grade: .rare, text: "불 피해와 불붙은 적에게 주는 피해 +35%", rule: "k_fire", needsSynergy: "불씨"),
        ShopCard(id: "sc_needle", name: "세 갈래 바늘", grade: .rare, text: "방벽이 깨지면 바늘이 적 3명을 찌르고 0.3초 기절시킴", rule: "sc_needle", needsSynergy: "방벽"),
        ShopCard(id: "sc_gate", name: "철벽 반격", grade: .rare, text: "방벽을 두른 동료를 때린 적은 큰 피해를 받음", rule: "sc_gate", needsSynergy: "방벽"),
        ShopCard(id: "k_shield", name: "방패 못", grade: .rare, text: "방벽을 두른 동료의 공격 +20%", rule: "k_shield", needsSynergy: "방벽"),
        ShopCard(id: "sc_chorus", name: "합창의 막", grade: .rare, text: "누가 스킬을 쓸 때마다 전원 방벽 2%", rule: "sc_chorus", needsSynergy: "발걸음"),
        ShopCard(id: "sc_lunar", name: "달빛 걸음", grade: .rare, text: "스킬을 쓴 동료는 3초간 공격 간격 -30%", rule: "sc_lunar", needsSynergy: "발걸음"),
        ShopCard(id: "sc_table", name: "넉넉한 밥상", grade: .rare, text: "체력 30% 아래로 떨어진 동료 15% 회복 (동료당 밤 1번)", rule: "sc_table", needsSynergy: "온기"),
        ShopCard(id: "sc_steam", name: "김 서린 잔", grade: .rare, text: "체력이 90% 이상인 동료의 공격 +24%", rule: "sc_steam", needsSynergy: "온기"),
    ]
    /// 짝 카드 (docs/game/05 §2): two guests who get along. Only while both are in the party. No picture of its own: the two stand face to face.
    static let pairs: [ShopCard] = [
        ShopCard(id: "pc_fan", name: "불난 집에 부채질", grade: .rare, text: "사냥꾼 스킬에 맞은 자리에서 마녀의 폭발이 한 번 더", rule: "pc_fan", pair: ["hunter", "witch"], quote: "콕 찍으면, 펑 터진다."),
        ShopCard(id: "pc_mend", name: "깨져도 본전", grade: .rare, text: "재단사의 방벽이 깨지면 도공의 방벽 6%가 생김 (손님마다 밤 2번)", rule: "pc_mend", pair: ["tailor", "potter"], quote: "꿰맨 데가 터지면 구워서 막는다."),
        ShopCard(id: "pc_brave", name: "간 큰 토끼", grade: .rare, text: "토끼가 공격을 피하면 거인이 곧바로 큰 반격 (2초에 1번)", rule: "pc_brave", pair: ["giant", "rabbit"], quote: "토끼가 피하면 거인이 화낸다."),
        ShopCard(id: "pc_oar", name: "노 젓는 김에", grade: .rare, text: "안내인이 가리킨 적에게 뱃사공 스킬 피해 2배", rule: "pc_oar", pair: ["ferryman", "guide"], quote: "저기라고 했더니 노가 날아갔다."),
        ShopCard(id: "pc_meal", name: "한 곡에 한 그릇", grade: .rare, text: "후렴이 흐르는 동안 받는 회복 +30%", rule: "pc_meal", pair: ["bard", "cook"], quote: "노래가 좋으면 밥이 잘 넘어간다."),
        ShopCard(id: "pc_post", name: "지각은 없다", grade: .rare, text: "배달부가 스킬을 쓰면 시계공 마나 +12", rule: "pc_post", pair: ["courier", "clockmaker"], quote: "늦은 건 편지가 아니라 시계다."),
        ShopCard(id: "pc_period", name: "칼로 찍는 마침표", grade: .rare, text: "표식이 있는 적을 검사가 스킬로 베면 마나 절반 회수", rule: "pc_period", pair: ["swordsman", "librarian"], quote: "사서가 밑줄 긋고, 검사가 끝맺는다."),
        ShopCard(id: "pc_boil", name: "물불 안 가림", grade: .rare, text: "따뜻한 물에 몸을 담근 손님을 때린 적에게 불 5초", rule: "pc_boil", pair: ["dragon", "bathkeeper"], quote: "목욕 중에 건드리면 데인다."),
    ]
    /// One journey holds at most `epicLimit` of these. The four crests count as one more member of a synergy that already has one.
    static let epicLimit = 2
    static let epics: [ShopCard] = [
        ShopCard(id: "e_ember", name: "불씨 문장", grade: .epic, text: "불씨 손님이 있으면 불씨 시너지 인원 +1, 불이 1초 더 탐", rule: "e_ember"),
        ShopCard(id: "e_wall", name: "방벽 문장", grade: .epic, text: "방벽 손님이 있으면 방벽 시너지 인원 +1, 방벽 +10%", rule: "e_wall"),
        ShopCard(id: "e_step", name: "발걸음 문장", grade: .epic, text: "발걸음 손님이 있으면 발걸음 시너지 인원 +1, 스킬을 쓰면 마나 +2", rule: "e_step"),
        ShopCard(id: "e_warm", name: "온기 문장", grade: .epic, text: "온기 손님이 있으면 온기 시너지 인원 +1, 회복 +10%", rule: "e_warm"),
        ShopCard(id: "e_keys", name: "열쇠와 랜턴", grade: .epic, text: "여관주인이 스킬을 쓰면 다른 열의 스킬도 80% 위력으로 함께 씀", rule: "e_keys"),
        ShopCard(id: "e_table", name: "긴 식탁", grade: .epic, text: "켜진 시너지 하나마다 전원 공격 +8%, 체력 +8%", rule: "e_table"),
        ShopCard(id: "e_bell", name: "두 번째 종소리", grade: .epic, text: "밤마다 각자의 첫 스킬이 한 번 더 나감", rule: "e_bell"),
        ShopCard(id: "e_promise", name: "이른 약속", grade: .epic, text: "작은 소원을 이룬 그 밤에 바로 소원 도전, 인연을 맺은 손님 공격 +25%", rule: "e_promise"),
        ShopCard(id: "e_candle", name: "꺼지지 않는 초", grade: .epic, text: "밤마다 처음 쓰러질 손님이 체력 20%로 다시 일어남", rule: "e_candle"),
        ShopCard(id: "e_gatekey", name: "문지기의 열쇠", grade: .epic, text: "밤마다 여관주인의 첫 스킬에 문지기의 일격이 더해짐: 적 전체 큰 피해, 1초 기절", rule: "e_gatekey"),
        ShopCard(id: "e_thirteen", name: "열세 번째 종", grade: .epic, text: "한 밤에 우리 편 평타가 열세 번 나갈 때마다 전원 마나 +8", rule: "e_thirteen"),
        ShopCard(id: "e_chair", name: "빈 의자", grade: .epic, text: "파티의 빈자리 하나마다 전원 공격 +20%, 체력 +20%", rule: "e_chair"),
    ]
    /// Cursed: a big gain and a real cost. A mark, not a grade: never sold, offered as a night reward from night 3 on.
    static let curses: [ShopCard] = [
        ShopCard(id: "x_greed", name: "탐욕의 칼날", grade: .uncommon, text: "공격 +45%\n체력 -12%", attack: 1.45, hp: 0.88, cursed: true),
        ShopCard(id: "x_glass", name: "두꺼운 방패", grade: .uncommon, text: "밤을 시작할 때 전원 방벽 22%\n공격 간격 +12% (느려짐)", haste: 1.12, cursed: true, rule: "x_glass"),
        ShopCard(id: "x_chase", name: "쫓기는 밤", grade: .uncommon, text: "공격 간격 -18%\n체력 -12%", hp: 0.88, haste: 0.82, cursed: true),
        ShopCard(id: "x_toll", name: "문지기의 통행세", grade: .uncommon, text: "공격 +20%\n전원 체력 25% 잃음", attack: 1.20, heal: -0.25, cursed: true),
        ShopCard(id: "x_blood", name: "붉은 계약", grade: .uncommon, text: "적을 쓰러뜨릴 때마다 전원 체력 4% 회복 (파도마다 최대 12%)\n최대 체력 -12%", hp: 0.88, cursed: true, rule: "x_blood"),
        ShopCard(id: "x_hush", name: "숨죽인 밤", grade: .uncommon, text: "첫 10초 피해 +40%\n이후 공격 간격 +10%", cursed: true, rule: "x_hush"),
        ShopCard(id: "x_gamble", name: "외상 장부", grade: .uncommon, text: "즉시 +120G\n다음 밤 보상 선택지 -1 (최소 2)", cursed: true, rule: "x_gamble"),
        ShopCard(id: "x_lone", name: "외톨이", grade: .uncommon, text: "전원 공격·체력 +30%\n시너지가 켜지지 않음", cursed: true, rule: "x_lone"),
        ShopCard(id: "x_tight", name: "비좁은 방", grade: .uncommon, text: "전원 공격 +18%\n파티 최대 3명", attack: 1.18, cursed: true, rule: "x_tight"),
        ShopCard(id: "x_curfew", name: "통금", grade: .uncommon, text: "60초 안에 이기면 +40G\n넘기면 받는 피해 +12%", cursed: true, rule: "x_curfew"),
    ]

    /// docs/game/05 §2: forty-two relics in three groups, with grades (10 / 14 / 12 / 6). One rule each, no two alike.
    static let allRelics: [ShopRelic] = [
        ShopRelic(id: "k_key", name: "금 간 열쇠", base: 120, grade: .uncommon, text: "전투 골드 +40%", kind: "살림"),
        ShopRelic(id: "k_ledger", name: "두꺼운 장부", base: 100, grade: .common, text: "상점 가격 -15%", kind: "살림"),
        ShopRelic(id: "k_scale", name: "떠돌이 저울", base: 120, grade: .uncommon, text: "상점에 희귀 카드가 1장 더 나옴", kind: "살림"),
        ShopRelic(id: "k_dice", name: "닳은 주사위", base: 100, grade: .common, text: "보상 화면마다 다시 뽑기 1회 무료", kind: "살림"),
        ShopRelic(id: "k_purse", name: "새는 주머니", base: 90, grade: .common, text: "보상을 넘기면 60G를 받고 전원 체력 15% 회복", kind: "살림"),
        ShopRelic(id: "k_hourglass", name: "모래시계", base: 130, grade: .rare, text: "밤 끝 보상 선택지 +1", kind: "살림"),
        ShopRelic(id: "k_cushion", name: "낡은 방석", base: 110, grade: .uncommon, text: "정비 때 가장 다친 동료는 완전히 회복", kind: "살림"),
        ShopRelic(id: "k_door", name: "비밀 열쇠", base: 110, grade: .uncommon, text: "갈림길마다 붉은 문이나 수상한 문이 반드시 하나 나옴", kind: "살림"),
        ShopRelic(id: "k_clean", name: "헌 거울", base: 110, grade: .common, text: "앞으로 얻는 저주 카드의 능력치 손해가 절반", kind: "살림"),
        ShopRelic(id: "k_coin", name: "행운의 동전", base: 100, grade: .common, text: "소원이 이루어지면 50G 추가", kind: "살림"),

        ShopRelic(id: "k_cane", name: "손때 묻은 지팡이", base: 110, grade: .uncommon, text: "붉은 문을 이기면 +20G", kind: "살림"),
        ShopRelic(id: "k_flask", name: "보온병", base: 110, grade: .uncommon, text: "촛불 켜진 방에서 쉬어도 고급 카드 1장을 고름", kind: "살림"),
        ShopRelic(id: "k_twokeys", name: "두 개의 열쇠", base: 135, grade: .rare, text: "구역마다 한 번, 보상에서 1장을 더 고름", kind: "살림"),
        ShopRelic(id: "k_window", name: "별이 보이는 창", base: 210, grade: .epic, text: "방마다 보상이 하나 더 붙음 (붉은 문·문지기 제외)", kind: "살림"),
        ShopRelic(id: "k_stove", name: "영원한 난로", base: 210, grade: .epic, text: "정비 때 전원 완전 회복", kind: "살림"),
        ShopRelic(id: "k_spring", name: "되감는 태엽", base: 210, grade: .epic, text: "진 밤을 처음부터 다시 싸움 (한 번 쓰면 부서짐)", kind: "살림"),
        ShopRelic(id: "k_card", name: "로벨의 명함", base: 210, grade: .epic, text: "상점이 늘 열리고, 상점마다 한 번 무료로 바꿔 진열", kind: "살림"),

        ShopRelic(id: "k_match", name: "성냥갑", base: 100, grade: .common, text: "밤마다 맨 앞의 첫 적에게 불이 3초 붙음", kind: "전투"),
        ShopRelic(id: "k_umbrella", name: "낡은 우산", base: 100, grade: .common, text: "멀리서 쏘는 공격의 피해 -8%", kind: "전투"),
        ShopRelic(id: "k_shard", name: "문지기의 방패 조각", base: 130, grade: .rare, text: "보스가 기술을 예고하는 동안 전원 받는 피해 -40%", kind: "전투"),
        ShopRelic(id: "k_grandclock", name: "멈춘 괘종시계", base: 210, grade: .epic, text: "밤을 시작할 때 적 전체가 1.5초 동안 멈춤", kind: "전투"),
        ShopRelic(id: "k_candle", name: "은촛대", base: 120, grade: .rare, text: "체력이 가장 많은 적에게 주는 피해 +15%", kind: "전투"),
        ShopRelic(id: "k_bell", name: "놋쇠 종", base: 130, grade: .rare, text: "전투 25초마다 종이 울려 적 전체 1초 기절", kind: "전투"),
        ShopRelic(id: "k_herb", name: "약초 주머니", base: 120, grade: .uncommon, text: "밤마다 동료 한 명의 봉인이나 시간 정지를 처음 한 번 막음", kind: "전투"),
        ShopRelic(id: "k_dew", name: "아침 이슬병", base: 130, grade: .rare, text: "파도가 시작될 때 가장 다친 동료에게 방벽 15%", kind: "전투"),
        ShopRelic(id: "k_quilt", name: "누비 이불", base: 110, grade: .common, text: "동료가 쓰러지면 남은 전원에게 방벽 20%", kind: "전투"),
        ShopRelic(id: "k_knob", name: "튼튼한 문고리", base: 110, grade: .uncommon, text: "보스의 단계가 바뀔 때 전원 방벽 10%, 마나 +20", kind: "전투"),
        ShopRelic(id: "k_stopped", name: "고장 난 시계", base: 110, grade: .uncommon, text: "보스의 기술이 25% 느리게 돌아옴 (슬라임킹 제외)", kind: "전투"),
        ShopRelic(id: "k_first", name: "첫 손님", base: 120, grade: .rare, text: "파도에서 처음 적을 쓰러뜨린 동료는 그 파도 동안 공격 +25%", kind: "전투"),
        ShopRelic(id: "k_front", name: "앞줄 문패", base: 130, grade: .rare, text: "앞열이 받는 피해 -10%", kind: "전투"),
        ShopRelic(id: "cc_hush", name: "느린 발소리", base: 120, grade: .uncommon, text: "파도 시작 때 적의 첫 공격이 1초 늦음\n아군도 0.5초 늦음", kind: "전투"),

        ShopRelic(id: "k_thread", name: "엉킨 실타래", base: 110, grade: .uncommon, text: "같은 시너지 동료가 맞으면 짝이 피해 20%를 대신 받음", kind: "손님"),
        ShopRelic(id: "k_lamp", name: "짝 등잔", base: 110, grade: .common, text: "동료가 회복을 받으면 같은 시너지 짝도 절반을 회복", kind: "손님"),
        ShopRelic(id: "k_chime", name: "겹종", base: 120, grade: .rare, text: "누가 스킬을 쓰면 같은 시너지 동료 마나 +8", kind: "손님"),
        ShopRelic(id: "k_pin", name: "금빛 핀", base: 130, grade: .rare, text: "시너지 2개가 켜져 있으면 밤 시작 2초 무적", kind: "손님"),
        ShopRelic(id: "k_solo", name: "홀로 핀 꽃", base: 110, grade: .uncommon, text: "켜진 시너지가 없는 손님의 공격 +40%", kind: "손님"),
        ShopRelic(id: "k_last", name: "마지막 잔", base: 110, grade: .uncommon, text: "체력 35% 이하인 동료의 공격 +30%", kind: "손님"),
        ShopRelic(id: "cc_aftercare", name: "돌봄", base: 110, grade: .common, text: "회복받은 동료는 3초간 받는 피해 -15%\n회복량 -10%", kind: "손님"),
        ShopRelic(id: "k_ticket", name: "단골 쪽지", base: 120, grade: .rare, text: "소원을 이룬 손님은 마나 25를 더 가지고 밤을 시작", kind: "손님"),
        ShopRelic(id: "k_wish", name: "소원 쪽지", base: 120, grade: .uncommon, text: "작은 소원이 30% 빨리 쌓임", kind: "손님"),
        ShopRelic(id: "k_guestbook", name: "낡은 방명록", base: 120, grade: .rare, text: "배웅한 손님이 남긴 선물의 효과 1.5배", kind: "손님"),
        ShopRelic(id: "k_firstlamp", name: "첫 등불", base: 210, grade: .epic, text: "켜진 시너지마다 스킬 피해 +15%", kind: "손님"),
    ]
    /// Items that left the tables: a journey saved before docs/game/04 carries the closest one instead.
    static let renamed: [String: String] = ["cc_vanguard": "k_front", "cc_purse": "k_cushion", "k_pot": "k_dice"]

    /// Every card/relic that exists in data. Lookups use this so a saved id never dangles.
    static let allCards: [ShopCard] = commons + uncommons + rares + pairs + epics + curses

    /// Chance of each grade (일반, 고급, 희귀, 에픽) for one reward card.
    static func odds(night: Int) -> [Int] {
        switch night { case ...4: return [55, 35, 10, 0]; case ...9: return [35, 40, 20, 5]; default: return [20, 40, 30, 10] }
    }

    /// Pool filter (docs/game/17 section 4): guest/synergy conditions met, rule cards not already owned.
    static func offerable(_ c: ShopCard, guests: [String], synergyNames: Set<String>, owned: [String]) -> Bool {
        if c.grade == .epic, owned.filter({ card($0)?.grade == .epic }).count >= epicLimit { return false }
        if let g = c.needsGuest, !guests.contains(g) { return false }
        if let p = c.pair, !p.allSatisfy(guests.contains) { return false }
        if let s = c.needsSynergy, !synergyNames.contains(s) { return false }
        if c.unique, owned.contains(c.id) { return false }
        return true
    }
    /// Share of each relic grade. 에픽 waits for the first guardian.
    static func relicOdds(night: Int) -> [Int] { night <= 4 ? [45, 40, 15, 0] : [35, 35, 23, 7] }
    static func offerable(_ r: ShopRelic, owned: [String]) -> Bool { !owned.contains(r.id) }

    static func card(_ id: String) -> ShopCard? { allCards.first { $0.id == id } }
    static func relic(_ id: String) -> ShopRelic? { allRelics.first { $0.id == id } }

    /// docs/game/11: price = base x (1 + 0.1 x (zone - 1)); the ledger relic takes 15% off.
    static func price(base: Int, zone: Int, ledger: Bool) -> Int {
        Int((Double(base) * (1 + 0.1 * Double(zone - 1)) * (ledger ? 0.85 : 1)).rounded())
    }
    static let healItemPrice = 25, healBigPrice = 50
    /// guest introduction: base 70 (dragon 110), same zone scaling and ledger discount as other goods
    static func guestPrice(_ id: String, zone: Int, ledger: Bool) -> Int { price(base: id == "dragon" ? 110 : 70, zone: zone, ledger: ledger) }
    static let skipGold = 15, skipGoldPurse = 60
    static let rerollBase = 20, rerollStep = 10
}
