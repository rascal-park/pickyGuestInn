import Foundation
import CoreGraphics

/// docs/12_ECONOMY.md, docs/31 §12. Card = a guest gets stronger (numbers, basic attack, skill, synergy). Relic = a rule of the inn changes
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
    var cursed = false      // strong upside with a real cost (docs/12): never sold at full price, offered as a night reward
    // docs/18 expansion. `rule` cards change behaviour instead of stats; the battle reads them through JourneyState.ruleFlags.
    var rule: String? = nil
    var needsGuest: String? = nil      // only offered while this guest is in the party
    var needsSynergy: String? = nil    // only offered while this synergy is active
    var base: Int { grade.price }
    var line: String { text.replacingOccurrences(of: "\n", with: ", ") }     // one-line form for logs
    var unique: Bool { rule != nil }   // rule cards cannot be taken twice
}
struct ShopRelic: Identifiable {
    let id: String, name: String, base: Int, text: String
    let kind: String        // 살림 (gold, shop, rewards, maintenance) / 전투 (waves, bosses) / 손님 (synergy, wishes, farewells)
}

enum ShopData {
    // docs/39 §3: four grades. No two cards share an effect; the ids of the old cards stay where the art fits.
    static let commons: [ShopCard] = [
        ShopCard(id: "c_blade", name: "날 선 칼날", grade: .common, text: "공격 +12%", attack: 1.12),
        ShopCard(id: "c_coat", name: "두꺼운 외투", grade: .common, text: "체력 +12%", hp: 1.12),
        ShopCard(id: "c_gear", name: "기름 친 톱니", grade: .common, text: "공격 간격 -8%", haste: 0.92),
        ShopCard(id: "c_soup", name: "따뜻한 수프", grade: .common, text: "전원 체력 40% 회복", heal: 0.4),
        ShopCard(id: "c_scarf", name: "털목도리", grade: .common, text: "동료마다 밤에 처음 맞는 공격의 피해 -60%", rule: "c_scarf"),
    ]
    static let uncommons: [ShopCard] = [
        ShopCard(id: "cc_opener", name: "선수", grade: .uncommon, text: "[평타] 파도 첫 공격 +80%\n공격 간격 +3%", rule: "cc_opener"),
        ShopCard(id: "cc_finisher", name: "마무리", grade: .uncommon, text: "[평타] 체력 30% 이하 적에게 +35%\n그 외 -5%", rule: "cc_finisher"),
        ShopCard(id: "cc_focus", name: "한 놈만", grade: .uncommon, text: "[평타] 같은 적을 이어 때리면 +6%씩 (최대 5번)", rule: "cc_focus"),
        ShopCard(id: "cc_relay", name: "이어달리기", grade: .uncommon, text: "[평타] 처치하면 가까운 동료의 다음 공격 간격 -25%\n공격 간격 +3%", rule: "cc_relay"),
        ShopCard(id: "cc_crowd", name: "인파", grade: .uncommon, text: "[평타] 적 4명 이상이면 공격 +12%\n3명 이하면 -8%", rule: "cc_crowd"),
        ShopCard(id: "cc_revenge", name: "앙갚음", grade: .uncommon, text: "[평타] 맞으면 다음 공격 +25% (2초마다)\n받는 피해 +5%", rule: "cc_revenge"),
        ShopCard(id: "c_dagger", name: "작은 단검", grade: .uncommon, text: "[평타] 각자 다섯 번째 공격마다 피해 2배", rule: "c_dagger"),
        ShopCard(id: "r_wind", name: "한밤의 바람", grade: .uncommon, text: "두 번째 파도부터 파도가 시작될 때 전원 마나 +20", rule: "r_wind"),
        ShopCard(id: "r_morn", name: "아침 한 모금", grade: .uncommon, text: "밤의 마지막 파도가 시작될 때 전원 체력 20% 회복", rule: "r_morn"),
        ShopCard(id: "cu_tip", name: "팁 항아리", grade: .uncommon, text: "스킬로 적을 쓰러뜨리면 3G (밤마다 최대 15G)", rule: "cu_tip"),
        ShopCard(id: "cu_lastcall", name: "마지막 주문", grade: .uncommon, text: "동료가 쓰러지면 남은 전원의 마나가 가득 참", rule: "cu_lastcall"),
    ]
    static let rares: [ShopCard] = [
        ShopCard(id: "cc_grit", name: "버티기", grade: .rare, text: "쓰러질 피해에 체력 1로 버팀 (동료당 밤 1번)\n정비 회복 -10%p", rule: "cc_grit"),
        ShopCard(id: "cc_duel", name: "일대일", grade: .rare, text: "[평타] 적이 1명 남으면 간격 -20%\n적 4명 이상이면 공격 -5%", rule: "cc_duel"),
        ShopCard(id: "r_fang", name: "붉은 송곳니", grade: .rare, text: "적을 쓰러뜨릴 때마다 그 밤 동안 전원 공격 +3% (최대 10번)", rule: "r_fang"),
        ShopCard(id: "r_wall", name: "오래된 성벽", grade: .rare, text: "앞열이 모두 서 있는 동안 뒷열 공격 +20%", rule: "r_wall"),
        ShopCard(id: "cr_coin", name: "금화 칼날", grade: .rare, text: "가진 골드 10G마다 공격 +1% (최대 20%)", rule: "cr_coin"),
        ShopCard(id: "gc_hunter", name: "세 번째 화살촉", grade: .rare, text: "[스킬] 불이 4초 → 8초\n스킬 피해 -20%", rule: "gc_hunter", needsGuest: "hunter"),
        ShopCard(id: "gc_witch", name: "겹쌓인 주문", grade: .rare, text: "[스킬] 폭발 범위 +40%\n마나 +10", rule: "gc_witch", needsGuest: "witch"),
        ShopCard(id: "gc_innkeeper", name: "넉넉한 인심", grade: .rare, text: "[스킬] 스킬 마나 -15\n평타 피해 -20%", rule: "gc_innkeeper", needsGuest: "innkeeper"),
        ShopCard(id: "gc_tailor", name: "두 겹 방벽", grade: .rare, text: "[스킬] 방벽을 3명에게\n방벽량 -25%", rule: "gc_tailor", needsGuest: "tailor"),
        ShopCard(id: "gc_bard", name: "앙코르", grade: .rare, text: "[스킬] 후렴 6초 → 9초\n공격 보너스 25% → 20%", rule: "gc_bard", needsGuest: "bard"),
        ShopCard(id: "gc_cook", name: "큰 솥", grade: .rare, text: "[스킬] 회복량 +40%\n마나 +15", rule: "gc_cook", needsGuest: "cook"),
        ShopCard(id: "gc_potter", name: "굳은 도자기", grade: .rare, text: "[스킬] 앞열 동료 방벽 6% → 12%\n자신 방벽 16% → 12%", rule: "gc_potter", needsGuest: "potter"),
        ShopCard(id: "gc_courier", name: "지름길", grade: .rare, text: "[스킬] 스킬 피해 +30%\n스킬 뒤 빨라지지 않음", rule: "gc_courier", needsGuest: "courier"),
        ShopCard(id: "gc_rabbit", name: "겁 많은 발", grade: .rare, text: "[스킬] 회피 2번 → 3번\n스킬 피해 -25%", rule: "gc_rabbit", needsGuest: "rabbit"),
        ShopCard(id: "gc_giant", name: "쿵쿵 걸음", grade: .rare, text: "[스킬] 기절 +0.5초\n마나 +15", rule: "gc_giant", needsGuest: "giant"),
        ShopCard(id: "gc_dragon", name: "숨 고르기", grade: .rare, text: "[스킬] 스킬 피해 +35%\n마나 +15", rule: "gc_dragon", needsGuest: "dragon"),
        ShopCard(id: "gc_clockmaker", name: "멈춘 오후", grade: .rare, text: "[스킬] 적 정지 0.5초 → 1초\n동료 마나 22 → 16", rule: "gc_clockmaker", needsGuest: "clockmaker"),
        ShopCard(id: "gc_swordsman", name: "두 번째 칼날", grade: .rare, text: "[스킬] 처치하면 마나를 전부 회수\n스킬 피해 -15%", rule: "gc_swordsman", needsGuest: "swordsman"),
        ShopCard(id: "gc_librarian", name: "금지된 서가", grade: .rare, text: "[스킬] 표식 6초 → 10초, 표식 피해 +35%\n스킬 피해 -25%", rule: "gc_librarian", needsGuest: "librarian"),
        ShopCard(id: "gc_ferryman", name: "두 번째 나루", grade: .rare, text: "[스킬] 회복 10% → 18%\n스킬 피해 -20%", rule: "gc_ferryman", needsGuest: "ferryman"),
        ShopCard(id: "gc_bathkeeper", name: "끓는 욕조", grade: .rare, text: "[스킬] 2초 더 이어짐\n초당 회복 2.5% → 2%", rule: "gc_bathkeeper", needsGuest: "bathkeeper"),
        ShopCard(id: "gc_guide", name: "밝은 등불", grade: .rare, text: "[스킬] 가리키는 시간 5초 → 8초\n회복 12% → 6%", rule: "gc_guide", needsGuest: "guide"),
        // synergy cards: only while that synergy (two or more members) is on
        ShopCard(id: "sc_fire", name: "옮겨붙는 불", grade: .rare, text: "불씨 손님이 스킬을 쓰거나 불붙은 적이 쓰러지면 불이 옆 적 1명에게 옮겨붙음", rule: "sc_fire", needsSynergy: "불씨"),
        ShopCard(id: "k_fire", name: "불씨 항아리", grade: .rare, text: "불붙은 적에게 주는 스킬 피해 +20%", rule: "k_fire", needsSynergy: "불씨"),
        ShopCard(id: "sc_needle", name: "세 갈래 바늘", grade: .rare, text: "방벽이 깨지면 바늘이 적 3명을 찌르고 0.5초 기절시킴", rule: "sc_needle", needsSynergy: "방벽"),
        ShopCard(id: "sc_gate", name: "철벽 반격", grade: .rare, text: "방벽을 두른 동료를 때린 적은 피해를 받음", rule: "sc_gate", needsSynergy: "방벽"),
        ShopCard(id: "k_shield", name: "방패 못", grade: .rare, text: "방벽을 두른 동료의 공격 +15%", rule: "k_shield", needsSynergy: "방벽"),
        ShopCard(id: "sc_chorus", name: "합창의 막", grade: .rare, text: "누가 스킬을 쓸 때마다 전원 방벽 2%", rule: "sc_chorus", needsSynergy: "발걸음"),
        ShopCard(id: "sc_lunar", name: "달빛 걸음", grade: .rare, text: "스킬을 쓴 동료는 3초간 공격 간격 -20%", rule: "sc_lunar", needsSynergy: "발걸음"),
        ShopCard(id: "sc_table", name: "넉넉한 밥상", grade: .rare, text: "체력 30% 아래로 떨어진 동료 15% 회복 (동료당 밤 1번)", rule: "sc_table", needsSynergy: "온기"),
        ShopCard(id: "sc_steam", name: "김 서린 잔", grade: .rare, text: "체력이 90% 이상인 동료의 공격 +18%", rule: "sc_steam", needsSynergy: "온기"),
    ]
    /// One journey holds at most `epicLimit` of these. The four crests count as one more member of a synergy that already has one.
    static let epicLimit = 2
    static let epics: [ShopCard] = [
        ShopCard(id: "e_ember", name: "불씨 문장", grade: .epic, text: "불씨 손님이 있으면 불씨 시너지 인원 +1", rule: "e_ember"),
        ShopCard(id: "e_wall", name: "방벽 문장", grade: .epic, text: "방벽 손님이 있으면 방벽 시너지 인원 +1", rule: "e_wall"),
        ShopCard(id: "e_step", name: "발걸음 문장", grade: .epic, text: "발걸음 손님이 있으면 발걸음 시너지 인원 +1", rule: "e_step"),
        ShopCard(id: "e_warm", name: "온기 문장", grade: .epic, text: "온기 손님이 있으면 온기 시너지 인원 +1", rule: "e_warm"),
        ShopCard(id: "e_keys", name: "열쇠와 랜턴", grade: .epic, text: "여관주인이 스킬을 쓰면 다른 열의 스킬도 절반 위력으로 함께 씀", rule: "e_keys"),
        ShopCard(id: "e_table", name: "긴 식탁", grade: .epic, text: "켜진 시너지 하나마다 전원 공격 +8%, 체력 +8%", rule: "e_table"),
        ShopCard(id: "e_bell", name: "두 번째 종소리", grade: .epic, text: "밤마다 각자의 첫 스킬이 한 번 더 나감", rule: "e_bell"),
        ShopCard(id: "e_promise", name: "이른 약속", grade: .epic, text: "소망을 이룬 그 밤에 바로 소원에 도전할 수 있음", rule: "e_promise"),
    ]
    /// Cursed: a big gain and a real cost. A mark, not a grade: never sold, offered as a night reward from night 3 on.
    static let curses: [ShopCard] = [
        ShopCard(id: "x_greed", name: "탐욕의 칼날", grade: .uncommon, text: "공격 +45%\n체력 -12%", attack: 1.45, hp: 0.88, cursed: true),
        ShopCard(id: "x_glass", name: "두꺼운 방패", grade: .uncommon, text: "체력 +40%\n공격 간격 +8% (느려짐)", hp: 1.40, haste: 1.08, cursed: true),
        ShopCard(id: "x_chase", name: "쫓기는 밤", grade: .uncommon, text: "공격 간격 -18%\n체력 -12%", hp: 0.88, haste: 0.82, cursed: true),
        ShopCard(id: "x_toll", name: "문지기의 통행세", grade: .uncommon, text: "공격 +20%\n전원 체력 25% 잃음", attack: 1.20, heal: -0.25, cursed: true),
        ShopCard(id: "x_blood", name: "붉은 계약", grade: .uncommon, text: "적을 쓰러뜨릴 때마다 전원 체력 3% 회복\n최대 체력 -12%", hp: 0.88, cursed: true, rule: "x_blood"),
        ShopCard(id: "x_hush", name: "숨죽인 밤", grade: .uncommon, text: "첫 10초 피해 +40%\n이후 공격 간격 +10%", cursed: true, rule: "x_hush"),
        ShopCard(id: "x_gamble", name: "외상 장부", grade: .uncommon, text: "즉시 +80G\n다음 밤 보상 선택지 -1 (최소 2)", cursed: true, rule: "x_gamble"),
        ShopCard(id: "x_lone", name: "외톨이", grade: .uncommon, text: "혼자면 공격·체력 +35%\n2명 이상이면 -10%", cursed: true, rule: "x_lone"),
        ShopCard(id: "x_tight", name: "비좁은 방", grade: .uncommon, text: "전원 공격 +18%\n파티 최대 3명", attack: 1.18, cursed: true, rule: "x_tight"),
        ShopCard(id: "x_curfew", name: "통금", grade: .uncommon, text: "60초 안에 이기면 +25G\n넘기면 받는 피해 +20%", cursed: true, rule: "x_curfew"),
    ]

    /// docs/39 §3: thirty relics in three groups of ten. One rule each, no two alike.
    static let allRelics: [ShopRelic] = [
        ShopRelic(id: "k_key", name: "금 간 열쇠", base: 120, text: "전투 골드 +25%", kind: "살림"),
        ShopRelic(id: "k_ledger", name: "두꺼운 장부", base: 100, text: "상점 가격 -15%", kind: "살림"),
        ShopRelic(id: "k_scale", name: "떠돌이 저울", base: 120, text: "상점에 희귀 카드가 1장 더 나옴", kind: "살림"),
        ShopRelic(id: "k_dice", name: "닳은 주사위", base: 100, text: "보상 화면마다 다시 뽑기 1회 무료", kind: "살림"),
        ShopRelic(id: "k_purse", name: "새는 주머니", base: 90, text: "보상을 넘기면 45G를 받고 전원 체력 15% 회복", kind: "살림"),
        ShopRelic(id: "k_hourglass", name: "모래시계", base: 130, text: "밤 끝 보상 선택지 +1", kind: "살림"),
        ShopRelic(id: "k_cushion", name: "낡은 방석", base: 110, text: "정비 때 가장 다친 동료는 완전히 회복", kind: "살림"),
        ShopRelic(id: "k_door", name: "비밀 열쇠", base: 110, text: "갈림길마다 붉은 문이나 수상한 문이 반드시 하나 나옴", kind: "살림"),
        ShopRelic(id: "k_clean", name: "헌 거울", base: 110, text: "앞으로 얻는 저주 카드의 능력치 손해가 절반", kind: "살림"),
        ShopRelic(id: "k_coin", name: "행운의 동전", base: 100, text: "소원이 이루어지면 30G 추가", kind: "살림"),

        ShopRelic(id: "k_candle", name: "은촛대", base: 120, text: "체력이 가장 많은 적에게 주는 피해 +15%", kind: "전투"),
        ShopRelic(id: "k_bell", name: "놋쇠 종", base: 130, text: "전투 25초마다 종이 울려 적 전체 1초 기절", kind: "전투"),
        ShopRelic(id: "k_herb", name: "약초 주머니", base: 120, text: "밤마다 동료 한 명의 봉인이나 시간 정지를 처음 한 번 막음", kind: "전투"),
        ShopRelic(id: "k_dew", name: "아침 이슬병", base: 130, text: "파도가 시작될 때 가장 다친 동료에게 방벽 15%", kind: "전투"),
        ShopRelic(id: "k_quilt", name: "누비 이불", base: 110, text: "동료가 쓰러지면 남은 전원에게 방벽 20%", kind: "전투"),
        ShopRelic(id: "k_knob", name: "튼튼한 문고리", base: 110, text: "보스의 단계가 바뀔 때 전원 방벽 10%, 마나 +20", kind: "전투"),
        ShopRelic(id: "k_stopped", name: "고장 난 시계", base: 110, text: "보스의 첫 기술이 6초 늦게 나옴 (슬라임킹 제외)", kind: "전투"),
        ShopRelic(id: "k_first", name: "첫 손님", base: 120, text: "파도에서 처음 적을 쓰러뜨린 동료는 그 파도 동안 공격 +25%", kind: "전투"),
        ShopRelic(id: "k_front", name: "앞줄 문패", base: 130, text: "앞열이 받는 피해 -10%", kind: "전투"),
        ShopRelic(id: "cc_hush", name: "느린 발소리", base: 120, text: "파도 시작 때 적의 첫 공격이 2초 늦음\n아군도 1초 늦음", kind: "전투"),

        ShopRelic(id: "k_thread", name: "엉킨 실타래", base: 110, text: "같은 시너지 동료가 맞으면 짝이 피해 20%를 대신 받음", kind: "손님"),
        ShopRelic(id: "k_lamp", name: "짝 등잔", base: 110, text: "동료가 회복을 받으면 같은 시너지 짝도 절반을 회복", kind: "손님"),
        ShopRelic(id: "k_chime", name: "겹종", base: 120, text: "누가 스킬을 쓰면 같은 시너지 동료 마나 +8", kind: "손님"),
        ShopRelic(id: "k_pin", name: "금빛 핀", base: 130, text: "시너지 2개가 켜져 있으면 밤 시작 3초 무적", kind: "손님"),
        ShopRelic(id: "k_solo", name: "홀로 핀 꽃", base: 110, text: "켜진 시너지가 없는 손님의 공격 +25%", kind: "손님"),
        ShopRelic(id: "k_last", name: "마지막 잔", base: 110, text: "체력 35% 이하인 동료의 공격 +30%", kind: "손님"),
        ShopRelic(id: "cc_aftercare", name: "돌봄", base: 110, text: "회복받은 동료는 3초간 받는 피해 -15%\n회복량 -10%", kind: "손님"),
        ShopRelic(id: "k_ticket", name: "단골 쪽지", base: 120, text: "소원을 이룬 손님은 마나 40을 더 가지고 밤을 시작", kind: "손님"),
        ShopRelic(id: "k_wish", name: "소원 쪽지", base: 120, text: "소망이 30% 빨리 쌓임", kind: "손님"),
        ShopRelic(id: "k_guestbook", name: "낡은 방명록", base: 120, text: "배웅한 손님이 남긴 선물의 효과 1.5배", kind: "손님"),
    ]
    /// Items that left the tables: a journey saved before docs/39 carries the closest one instead.
    static let renamed: [String: String] = ["cc_vanguard": "k_front", "cc_purse": "k_cushion", "k_pot": "k_dice"]

    /// Every card/relic that exists in data. Lookups use this so a saved id never dangles.
    static let allCards: [ShopCard] = commons + uncommons + rares + epics + curses

    /// Chance of each grade (일반, 고급, 희귀, 에픽) for one reward card.
    static func odds(night: Int) -> [Int] {
        switch night { case ...3: return [55, 35, 10, 0]; case ...7: return [35, 40, 20, 5]; default: return [20, 40, 30, 10] }
    }

    /// Pool filter (docs/18 section 4): guest/synergy conditions met, rule cards not already owned.
    static func offerable(_ c: ShopCard, guests: [String], synergyNames: Set<String>, owned: [String]) -> Bool {
        if c.grade == .epic, owned.filter({ card($0)?.grade == .epic }).count >= epicLimit { return false }
        if let g = c.needsGuest, !guests.contains(g) { return false }
        if let s = c.needsSynergy, !synergyNames.contains(s) { return false }
        if c.unique, owned.contains(c.id) { return false }
        return true
    }
    static func offerable(_ r: ShopRelic, owned: [String]) -> Bool { !owned.contains(r.id) }

    static func card(_ id: String) -> ShopCard? { allCards.first { $0.id == id } }
    static func relic(_ id: String) -> ShopRelic? { allRelics.first { $0.id == id } }

    /// docs/12: price = base x (1 + 0.1 x (zone - 1)); the ledger relic takes 15% off.
    static func price(base: Int, zone: Int, ledger: Bool) -> Int {
        Int((Double(base) * (1 + 0.1 * Double(zone - 1)) * (ledger ? 0.85 : 1)).rounded())
    }
    static let healItemPrice = 25, healBigPrice = 50
    /// guest introduction: base 70 (dragon 110), same zone scaling and ledger discount as other goods
    static func guestPrice(_ id: String, zone: Int, ledger: Bool) -> Int { price(base: id == "dragon" ? 110 : 70, zone: zone, ledger: ledger) }
    static let skipGold = 15, skipGoldPurse = 45
    static let rerollBase = 20, rerollStep = 10
}
