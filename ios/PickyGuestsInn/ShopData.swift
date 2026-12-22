import Foundation
import CoreGraphics

/// docs/12_ECONOMY.md, docs/31 §12. Card = a guest gets stronger (numbers, basic attack, skill, synergy). Relic = a rule of the inn changes
/// (waves, gold, shop, rewards, maintenance, boss nights). In `text` everything after "\n" is the price the player pays: the screens show it in red.
struct ShopCard: Identifiable {
    let id: String, name: String, rare: Bool, base: Int, text: String
    var attack: CGFloat = 1, hp: CGFloat = 1, haste: CGFloat = 1, heal: CGFloat = 0
    var cursed = false      // strong upside with a real cost (docs/12): never sold at full price, offered as a night reward
    // docs/18 expansion. `rule` cards change behaviour instead of stats; the battle reads them through JourneyState.ruleFlags.
    var rule: String? = nil
    var needsGuest: String? = nil      // only offered while this guest is in the party
    var needsSynergy: String? = nil    // only offered while this synergy is active
    var live = true                    // false = data only, battle hook not written yet: kept out of every pool
    var line: String { text.replacingOccurrences(of: "\n", with: ", ") }     // one-line form for logs
    var unique: Bool { rule != nil }   // rule cards cannot be taken twice
}
struct ShopRelic: Identifiable {
    let id: String, name: String, base: Int, text: String
    var kind = "power"      // power / economy / synergy (scales with active synergies) / rule (changes a rule)
    var live = true         // see ShopCard.live
}

enum ShopData {
    static let cards: [ShopCard] = [
        ShopCard(id: "c_blade", name: "날 선 칼날", rare: false, base: 30, text: "공격 +12%", attack: 1.12),
        ShopCard(id: "c_coat", name: "두꺼운 외투", rare: false, base: 30, text: "체력 +12%", hp: 1.12),
        ShopCard(id: "c_gear", name: "기름 친 톱니", rare: false, base: 30, text: "공격 간격 -8%", haste: 0.92),
        ShopCard(id: "c_soup", name: "따뜻한 수프", rare: false, base: 35, text: "전원 체력 30% 회복", heal: 0.3),
        ShopCard(id: "c_scarf", name: "털목도리", rare: false, base: 40, text: "체력 +12%", hp: 1.12, live: false),      // merged into c_coat (docs/31 §12)
        ShopCard(id: "c_dagger", name: "작은 단검", rare: false, base: 45, text: "공격 +12%", attack: 1.12, live: false),      // merged into c_blade
        ShopCard(id: "r_fang", name: "붉은 송곳니", rare: true, base: 80, text: "공격 +22%", attack: 1.22),
        ShopCard(id: "r_wall", name: "오래된 성벽", rare: true, base: 80, text: "체력 +22%", hp: 1.22),
        ShopCard(id: "r_wind", name: "한밤의 바람", rare: true, base: 80, text: "공격 간격 -14%", haste: 0.86),
        ShopCard(id: "r_morn", name: "아침 한 모금", rare: true, base: 90, text: "전원 완전 회복, 체력 +5%", hp: 1.05, heal: 1),
        // cursed: a big gain and a real cost
        ShopCard(id: "x_greed", name: "탐욕의 칼날", rare: false, base: 40, text: "공격 +45%\n체력 -12%", attack: 1.45, hp: 0.88, cursed: true),
        ShopCard(id: "x_glass", name: "두꺼운 방패", rare: false, base: 40, text: "체력 +40%\n공격 간격 +8% (느려짐)", hp: 1.40, haste: 1.08, cursed: true),
        ShopCard(id: "x_chase", name: "쫓기는 밤", rare: false, base: 40, text: "공격 간격 -18%\n체력 -12%", hp: 0.88, haste: 0.82, cursed: true),
        ShopCard(id: "x_toll", name: "문지기의 통행세", rare: false, base: 40, text: "공격 +20%\n전원 체력 25% 잃음", attack: 1.20, heal: -0.25, cursed: true),
    ]
    static let relics: [ShopRelic] = [
        ShopRelic(id: "k_key", name: "금 간 열쇠", base: 120, text: "전투 골드 +15%"),
        ShopRelic(id: "k_cushion", name: "낡은 방석", base: 110, text: "정비 회복이 가장 다친 동료에게 2배, 나머지는 절반", kind: "rule"),
        ShopRelic(id: "k_candle", name: "은촛대", base: 120, text: "파도 첫 공격이 체력이 가장 많은 적을 노림", kind: "rule"),
        ShopRelic(id: "k_ledger", name: "두꺼운 장부", base: 100, text: "상점 가격 -10%"),
        ShopRelic(id: "k_bell", name: "놋쇠 종", base: 130, text: "전투 30초마다 종이 울려 적 전체 1초 기절", kind: "rule"),
        ShopRelic(id: "k_herb", name: "약초 주머니", base: 120, text: "전투 시작 3초간 불·봉인에 걸리지 않음", kind: "rule"),
        ShopRelic(id: "k_coin", name: "행운의 동전", base: 110, text: "소원 달성 골드 +10 추가"),
        ShopRelic(id: "k_dew", name: "아침 이슬병", base: 140, text: "밤 시작 시 가장 약한 동료에게 방벽(최대 체력 25%)", kind: "rule"),
        // synergy-linked: S = active synergies, Q = guests who belong to a synergy
        ShopRelic(id: "k_thread", name: "엉킨 실타래", base: 110, text: "같은 시너지 동료가 맞으면 짝이 피해 20%를 대신 받음", kind: "synergy"),
        ShopRelic(id: "k_lamp", name: "짝 등잔", base: 110, text: "동료가 회복을 받으면 같은 시너지 짝도 절반을 회복", kind: "synergy"),
        ShopRelic(id: "k_chime", name: "겹종", base: 120, text: "누가 스킬을 쓰면 같은 시너지 동료 마나 +6", kind: "synergy"),
        ShopRelic(id: "k_guestbook", name: "낡은 방명록", base: 120, text: "파티가 4명이면 첫 소원 달성 선택지 +1", kind: "synergy"),
        ShopRelic(id: "k_pot", name: "큰 냄비", base: 100, text: "시너지가 켜져 있으면 보상 다시 뽑기 1회 무료", kind: "synergy"),
        ShopRelic(id: "k_pin", name: "금빛 핀", base: 130, text: "시너지 2개가 켜져 있으면 밤 시작 3초 무적", kind: "synergy"),
        ShopRelic(id: "k_quilt", name: "누비 이불", base: 110, text: "동료가 쓰러지면 같은 시너지 동료에게 방벽(최대 체력 15%)", kind: "synergy"),
        ShopRelic(id: "k_ticket", name: "단골 쪽지", base: 110, text: "소원을 이룬 동료는 밤마다 1회 쓰러질 때 체력 20%로 버팀", kind: "synergy"),
        // rule-changing
        ShopRelic(id: "k_scale", name: "떠돌이 저울", base: 120, text: "상점 상품이 카드 1장 늘어난다", kind: "rule"),
        ShopRelic(id: "k_dice", name: "닳은 주사위", base: 100, text: "보상 화면마다 다시 뽑기 1회 무료", kind: "rule"),
        ShopRelic(id: "k_purse", name: "새는 주머니", base: 90, text: "보상을 넘기면 골드 +40(기본 +15)", kind: "rule"),
        ShopRelic(id: "k_hourglass", name: "모래시계", base: 130, text: "밤 끝 보상 선택지 +1", kind: "rule"),
    ]

    // MARK: docs/18 expansion (names are placeholders until GPT confirms). live=false until the battle hook exists.
    static let ruleCards: [ShopCard] = [
        // docs/21 1-C: common behaviour cards (names are placeholders until GPT confirms). Each has an upside and a cost.
        ShopCard(id: "cc_opener", name: "선수", rare: false, base: 40, text: "[평타] 파도 첫 공격 +80%\n공격 간격 +3%", rule: "cc_opener"),
        ShopCard(id: "cc_finisher", name: "마무리", rare: false, base: 40, text: "[평타] 체력 30% 이하 적에게 +35%\n그 외 -5%", rule: "cc_finisher"),
        ShopCard(id: "cc_focus", name: "한 놈만", rare: false, base: 40, text: "[평타] 같은 적을 이어 때리면 +6%씩 (최대 5번)", rule: "cc_focus"),
        ShopCard(id: "cc_relay", name: "이어달리기", rare: false, base: 40, text: "[평타] 처치하면 가까운 동료의 다음 공격 간격 -25%\n공격 간격 +3%", rule: "cc_relay"),
        ShopCard(id: "cc_grit", name: "버티기", rare: true, base: 85, text: "쓰러질 피해에 체력 1로 버팀 (동료당 밤 1번)\n정비 회복 -10%p", rule: "cc_grit"),
        ShopCard(id: "cc_crowd", name: "인파", rare: false, base: 40, text: "[평타] 적 4명 이상이면 공격 +12%\n3명 이하면 -8%", rule: "cc_crowd"),
        ShopCard(id: "cc_duel", name: "일대일", rare: true, base: 85, text: "[평타] 적이 1명 남으면 간격 -20%\n적 4명 이상이면 공격 -5%", rule: "cc_duel"),
        ShopCard(id: "cc_revenge", name: "앙갚음", rare: false, base: 40, text: "[평타] 맞으면 다음 공격 +25% (2초마다)\n받는 피해 +5%", rule: "cc_revenge"),
        // guest cards: change the numbers of that guest's skill, always with a price (bonds change how the skill works)
        ShopCard(id: "gc_hunter", name: "세 번째 화살촉", rare: true, base: 85, text: "[스킬] 불이 4초 → 8초\n스킬 피해 -20%", rule: "gc_hunter", needsGuest: "hunter"),
        ShopCard(id: "gc_witch", name: "겹쌓인 주문", rare: true, base: 85, text: "[스킬] 폭발 범위 +40%\n마나 +10", rule: "gc_witch", needsGuest: "witch"),
        ShopCard(id: "gc_innkeeper", name: "넉넉한 인심", rare: true, base: 85, text: "[스킬] 스킬 마나 -15\n평타 피해 -20%", rule: "gc_innkeeper", needsGuest: "innkeeper"),
        ShopCard(id: "gc_tailor", name: "두 겹 방벽", rare: true, base: 90, text: "[스킬] 방벽을 3명에게\n방벽량 -25%", rule: "gc_tailor", needsGuest: "tailor"),
        ShopCard(id: "gc_bard", name: "앙코르", rare: true, base: 85, text: "[스킬] 후렴 6초 → 9초\n공격 보너스 25% → 20%", rule: "gc_bard", needsGuest: "bard"),
        ShopCard(id: "gc_cook", name: "큰 솥", rare: true, base: 85, text: "[스킬] 회복량 +40%\n마나 +15", rule: "gc_cook", needsGuest: "cook"),
        ShopCard(id: "gc_potter", name: "굳은 도자기", rare: true, base: 85, text: "[스킬] 앞열 동료 방벽 6% → 12%\n자신 방벽 16% → 12%", rule: "gc_potter", needsGuest: "potter"),
        ShopCard(id: "gc_courier", name: "지름길", rare: true, base: 80, text: "[스킬] 스킬 피해 +30%\n스킬 뒤 빨라지지 않음", rule: "gc_courier", needsGuest: "courier"),
        ShopCard(id: "gc_rabbit", name: "겁 많은 발", rare: true, base: 80, text: "[스킬] 회피 2번 → 3번\n스킬 피해 -25%", rule: "gc_rabbit", needsGuest: "rabbit"),
        ShopCard(id: "gc_giant", name: "쿵쿵 걸음", rare: true, base: 90, text: "[스킬] 기절 +0.5초\n마나 +15", rule: "gc_giant", needsGuest: "giant"),
        ShopCard(id: "gc_dragon", name: "숨 고르기", rare: true, base: 95, text: "[스킬] 스킬 피해 +35%\n마나 +15", rule: "gc_dragon", needsGuest: "dragon"),
        ShopCard(id: "gc_clockmaker", name: "멈춘 오후", rare: true, base: 85, text: "[스킬] 적 정지 0.5초 → 1초\n동료 마나 22 → 16", rule: "gc_clockmaker", needsGuest: "clockmaker"),
        ShopCard(id: "gc_swordsman", name: "두 번째 칼날", rare: true, base: 85, text: "[스킬] 처치하면 마나를 전부 회수\n스킬 피해 -15%", rule: "gc_swordsman", needsGuest: "swordsman"),
        ShopCard(id: "gc_librarian", name: "금지된 서가", rare: true, base: 85, text: "[스킬] 표식 6초 → 10초, 표식 피해 +35%\n스킬 피해 -25%", rule: "gc_librarian", needsGuest: "librarian"),
        ShopCard(id: "gc_ferryman", name: "두 번째 나루", rare: true, base: 85, text: "[스킬] 회복 10% → 18%\n스킬 피해 -20%", rule: "gc_ferryman", needsGuest: "ferryman"),
        ShopCard(id: "gc_bathkeeper", name: "끓는 욕조", rare: true, base: 85, text: "[스킬] 2초 더 이어짐\n초당 회복 2.5% → 2%", rule: "gc_bathkeeper", needsGuest: "bathkeeper"),
        ShopCard(id: "gc_guide", name: "밝은 등불", rare: true, base: 80, text: "[스킬] 가리키는 시간 5초 → 8초\n회복 12% → 6%", rule: "gc_guide", needsGuest: "guide"),
        // synergy cards: only while that synergy (two or more members) is on
        ShopCard(id: "sc_fire", name: "옮겨붙는 불", rare: true, base: 90, text: "불씨 손님이 스킬을 쓰면 불이 옆 적 1명에게 옮겨붙음", rule: "sc_fire", needsSynergy: "불씨"),
        ShopCard(id: "k_fire", name: "불씨 항아리", rare: true, base: 90, text: "불붙은 적이 쓰러지면 가까운 적 1명에게 불이 번짐", rule: "k_fire", needsSynergy: "불씨"),
        ShopCard(id: "sc_needle", name: "세 갈래 바늘", rare: true, base: 90, text: "방벽이 깨지면 바늘이 적 2명을 찌름", rule: "sc_needle", needsSynergy: "방벽"),
        ShopCard(id: "sc_gate", name: "철벽 반격", rare: true, base: 90, text: "방벽을 두른 동료를 때린 적은 피해를 받음", rule: "sc_gate", needsSynergy: "방벽"),
        ShopCard(id: "k_shield", name: "방패 못", rare: true, base: 90, text: "방벽이 깨지면 주변 적 0.5초 기절", rule: "k_shield", needsSynergy: "방벽"),
        ShopCard(id: "sc_chorus", name: "합창의 막", rare: true, base: 90, text: "누가 스킬을 쓸 때마다 전원 방벽 2%", rule: "sc_chorus", needsSynergy: "발걸음"),
        ShopCard(id: "sc_lunar", name: "달빛 걸음", rare: true, base: 90, text: "스킬을 쓴 동료는 3초간 공격 간격 -20%", rule: "sc_lunar", needsSynergy: "발걸음"),
        ShopCard(id: "sc_table", name: "넉넉한 밥상", rare: true, base: 90, text: "체력 30% 아래로 떨어진 동료 15% 회복 (동료당 밤 1번)", rule: "sc_table", needsSynergy: "온기"),
        // cursed (rule form): never in the shop, night 3+ rewards
        ShopCard(id: "x_blood", name: "붉은 계약", rare: false, base: 40, text: "적을 쓰러뜨릴 때마다 전원 체력 3% 회복\n최대 체력 -12%", hp: 0.88, cursed: true, rule: "x_blood", live: true),
        ShopCard(id: "x_hush", name: "숨죽인 밤", rare: false, base: 40, text: "첫 10초 피해 +40%\n이후 공격 간격 +10%", cursed: true, rule: "x_hush", live: true),
        ShopCard(id: "x_gamble", name: "외상 장부", rare: false, base: 40, text: "즉시 +80G\n다음 밤 보상 선택지 -1 (최소 2)", cursed: true, rule: "x_gamble", live: true),
        ShopCard(id: "x_lone", name: "외톨이", rare: false, base: 40, text: "혼자면 공격·체력 +35%\n2명 이상이면 -10%", cursed: true, rule: "x_lone", live: true),
        ShopCard(id: "x_tight", name: "비좁은 방", rare: false, base: 40, text: "전원 공격 +18%\n파티 최대 3명", attack: 1.18, cursed: true, rule: "x_tight", live: true),
        ShopCard(id: "x_curfew", name: "통금", rare: false, base: 40, text: "60초 안에 이기면 +25G\n넘기면 받는 피해 +20%", cursed: true, rule: "x_curfew", live: true),
    ]
    static let ruleRelics: [ShopRelic] = [
        // former cards (docs/31 §12); ids stay so that saves and art keep working
        ShopRelic(id: "cc_vanguard", name: "앞줄 의지", base: 110, text: "앞줄이 맞으면 뒷줄에 방벽 +6\n앞줄 체력 -5%", kind: "rule"),
        ShopRelic(id: "cc_aftercare", name: "돌봄", base: 110, text: "회복받은 동료는 3초간 받는 피해 -15%\n회복량 -10%", kind: "rule"),
        ShopRelic(id: "cc_hush", name: "느린 발소리", base: 120, text: "파도 시작 때 적의 첫 공격이 2초 늦음\n아군도 1초 늦음", kind: "rule"),
        ShopRelic(id: "cc_purse", name: "비상금", base: 90, text: "밤이 끝나면 가장 다친 동료 체력 12% 추가 회복\n전투 골드 -10%", kind: "rule"),
        ShopRelic(id: "k_chain3", name: "이어진 매듭", base: 130, text: "연쇄 상한 3단계, 3단계 피해 50%", kind: "rule", live: false),
        ShopRelic(id: "k_mend", name: "붉은 리본", base: 120, text: "회복 초과분이 방벽(최대 체력 20%까지)", kind: "rule", live: false),
        ShopRelic(id: "k_front", name: "앞줄 문패", base: 110, text: "앞줄이 2명이면 앞줄 받는 피해 -12%", kind: "rule", live: false),
        ShopRelic(id: "k_back", name: "뒷줄 방석", base: 110, text: "뒷줄 공격 +8%, 앞줄이 쓰러지기 전엔 뒷줄이 안 맞음 확률 증가", kind: "rule", live: false),
        ShopRelic(id: "k_first", name: "첫 손님", base: 110, text: "파도 첫 처치 동료 공격 +15% (그 파도)", kind: "rule", live: false),
        ShopRelic(id: "k_last", name: "마지막 잔", base: 120, text: "동료가 쓰러지면 그 공격력 50%가 전원에게 5초", kind: "rule", live: false),
        ShopRelic(id: "k_door", name: "비밀 열쇠", base: 120, text: "수상한 문·붉은 문 선택지 +1칸", kind: "rule", live: false),
        ShopRelic(id: "k_ledger2", name: "헌 외상장", base: 100, text: "골드가 부족해도 상점 1회 구매(다음 밤 +20% 상환)", kind: "rule", live: false),
        ShopRelic(id: "k_swap", name: "자리 바꿈 쪽지", base: 110, text: "파도 시작 시 앞·뒷줄 한 쌍 무작위 교체", kind: "rule", live: false),
        ShopRelic(id: "k_clean", name: "헌 거울", base: 130, text: "저주 카드 1장의 대가를 반감", kind: "rule", live: false),
        ShopRelic(id: "k_pair", name: "맞춤 단추", base: 110, text: "시너지 2개 이상에 든 동료가 처치하면 시너지 효과 재발동(10초 쿨)", kind: "synergy", live: false),
        ShopRelic(id: "k_solo", name: "홀로 핀 꽃", base: 100, text: "시너지에 안 든 동료는 적의 첫 공격을 받지 않음", kind: "synergy"),
        ShopRelic(id: "k_echo", name: "메아리 종", base: 120, text: "연쇄 발생 시 다음 공격 간격 -8%(2초)", kind: "synergy", live: false),
        ShopRelic(id: "k_wish", name: "소원 쪽지", base: 130, text: "소원 달성 성장 선택지가 3개", kind: "synergy", live: false),
        ShopRelic(id: "k_vault", name: "금 간 금고", base: 100, text: "상점 골드 상한 +20%", live: false),
        ShopRelic(id: "k_sole", name: "두꺼운 신발창", base: 100, text: "정비 때 앞·뒷줄을 한 번 더 바꾸고, 첫 파도 전원 방벽 +8", kind: "rule", live: false),
        ShopRelic(id: "k_knob", name: "튼튼한 문고리", base: 110, text: "보스 페이즈가 바뀔 때 전원 방벽 +10", kind: "rule"),
        ShopRelic(id: "k_stopped", name: "고장 난 시계", base: 120, text: "보스 밤 시작 시 3초 무적", live: false),
    ]

    /// Every card/relic that exists in data. Lookups use this so a saved id never dangles.
    static var allCards: [ShopCard] { cards + ruleCards }
    static var allRelics: [ShopRelic] { relics + ruleRelics }

    /// Pool filter (docs/18 section 4): live only, guest/synergy conditions met, rule cards not already owned.
    static func offerable(_ c: ShopCard, guests: [String], synergyNames: Set<String>, owned: [String]) -> Bool {
        guard c.live else { return false }
        if let g = c.needsGuest, !guests.contains(g) { return false }
        if let s = c.needsSynergy, !synergyNames.contains(s) { return false }
        if c.unique, owned.contains(c.id) { return false }
        return true
    }
    static func offerable(_ r: ShopRelic, owned: [String]) -> Bool { r.live && !owned.contains(r.id) }

    static func card(_ id: String) -> ShopCard? { allCards.first { $0.id == id } }
    static func relic(_ id: String) -> ShopRelic? { allRelics.first { $0.id == id } }

    /// docs/12: price = base x (1 + 0.1 x (zone - 1)); the ledger relic takes 10% off.
    static func price(base: Int, zone: Int, ledger: Bool) -> Int {
        Int((Double(base) * (1 + 0.1 * Double(zone - 1)) * (ledger ? 0.9 : 1)).rounded())
    }
    static let healItemPrice = 25, healBigPrice = 50
    /// guest introduction: base 70 (dragon 110), same zone scaling and ledger discount as other goods
    static func guestPrice(_ id: String, zone: Int, ledger: Bool) -> Int { price(base: id == "dragon" ? 110 : 70, zone: zone, ledger: ledger) }
    static let skipGold = 15, skipGoldPurse = 40
    static let rerollBase = 20, rerollStep = 10
}
