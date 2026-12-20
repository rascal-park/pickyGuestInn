import Foundation
import CoreGraphics

/// docs/12_ECONOMY.md: cards (instant, permanent) and relics (passive) sold in the shop. Values are first drafts.
struct ShopCard: Identifiable {
    let id: String, name: String, rare: Bool, base: Int, text: String
    var attack: CGFloat = 1, hp: CGFloat = 1, haste: CGFloat = 1, heal: CGFloat = 0
    var cursed = false      // strong upside with a real cost (docs/12): never sold at full price, offered as a night reward
}
struct ShopRelic: Identifiable {
    let id: String, name: String, base: Int, text: String
    var kind = "power"      // power / economy / synergy (scales with active synergies) / rule (changes a rule)
}

enum ShopData {
    static let cards: [ShopCard] = [
        ShopCard(id: "c_blade", name: "날 선 칼날", rare: false, base: 30, text: "공격 +8%", attack: 1.08),
        ShopCard(id: "c_coat", name: "두꺼운 외투", rare: false, base: 30, text: "체력 +8%", hp: 1.08),
        ShopCard(id: "c_gear", name: "기름 친 톱니", rare: false, base: 30, text: "공격 간격 -4%", haste: 0.96),
        ShopCard(id: "c_soup", name: "따뜻한 수프", rare: false, base: 35, text: "전원 체력 30% 회복", heal: 0.3),
        ShopCard(id: "c_pair", name: "맞춘 장갑", rare: false, base: 35, text: "공격 +5%, 체력 +5%", attack: 1.05, hp: 1.05),
        ShopCard(id: "c_step", name: "가벼운 신발", rare: false, base: 35, text: "간격 -3%, 체력 +4%", hp: 1.04, haste: 0.97),
        ShopCard(id: "c_tea", name: "약초차", rare: false, base: 40, text: "전원 20% 회복, 체력 +3%", hp: 1.03, heal: 0.2),
        ShopCard(id: "c_edge", name: "숫돌", rare: false, base: 40, text: "공격 +4%, 간격 -2%", attack: 1.04, haste: 0.98),
        ShopCard(id: "c_wick", name: "새 심지", rare: false, base: 35, text: "공격 +6%", attack: 1.06),
        ShopCard(id: "c_vest", name: "누빈 조끼", rare: false, base: 35, text: "체력 +6%", hp: 1.06),
        ShopCard(id: "c_oil", name: "기름칠", rare: false, base: 40, text: "공격 간격 -5%", haste: 0.95),
        ShopCard(id: "c_bread", name: "갓 구운 빵", rare: false, base: 40, text: "전원 체력 40% 회복", heal: 0.4),
        ShopCard(id: "c_scarf", name: "털목도리", rare: false, base: 40, text: "체력 +10%", hp: 1.10),
        ShopCard(id: "c_dagger", name: "작은 단검", rare: false, base: 45, text: "공격 +10%", attack: 1.10),
        ShopCard(id: "r_fang", name: "붉은 송곳니", rare: true, base: 80, text: "공격 +18%", attack: 1.18),
        ShopCard(id: "r_wall", name: "오래된 성벽", rare: true, base: 80, text: "체력 +18%", hp: 1.18),
        ShopCard(id: "r_wind", name: "한밤의 바람", rare: true, base: 80, text: "공격 간격 -10%", haste: 0.90),
        ShopCard(id: "r_morn", name: "아침 한 모금", rare: true, base: 90, text: "전원 완전 회복, 체력 +5%", hp: 1.05, heal: 1),
        ShopCard(id: "r_twin", name: "쌍둥이 촛불", rare: true, base: 85, text: "공격 +10%, 체력 +10%", attack: 1.10, hp: 1.10),
        ShopCard(id: "r_clock", name: "멈춘 시계", rare: true, base: 85, text: "공격 간격 -7%, 체력 +8%", hp: 1.08, haste: 0.93),
        ShopCard(id: "r_feast", name: "한밤의 만찬", rare: true, base: 85, text: "전원 체력 70% 회복, 공격 +6%", attack: 1.06, heal: 0.7),
        ShopCard(id: "r_lantern", name: "길잡이 등불", rare: true, base: 85, text: "공격 +8%, 간격 -6%", attack: 1.08, haste: 0.94),
        // cursed: a big gain and a real cost
        ShopCard(id: "x_greed", name: "탐욕의 칼날", rare: false, base: 40, text: "공격 +30%, 체력 -15%", attack: 1.30, hp: 0.85, cursed: true),
        ShopCard(id: "x_glass", name: "두꺼운 방패", rare: false, base: 40, text: "체력 +30%, 공격 간격 +10%(느려짐)", hp: 1.30, haste: 1.10, cursed: true),
        ShopCard(id: "x_chase", name: "쫓기는 밤", rare: false, base: 40, text: "공격 간격 -18%, 체력 -12%", hp: 0.88, haste: 0.82, cursed: true),
        ShopCard(id: "x_toll", name: "문지기의 통행세", rare: false, base: 40, text: "공격 +20%, 전원 체력 25% 잃음", attack: 1.20, heal: -0.25, cursed: true),
    ]
    static let relics: [ShopRelic] = [
        ShopRelic(id: "k_key", name: "금 간 열쇠", base: 120, text: "전투 골드 +15%"),
        ShopRelic(id: "k_cushion", name: "낡은 방석", base: 110, text: "정비 회복 +10%"),
        ShopRelic(id: "k_candle", name: "은촛대", base: 120, text: "공격 +5%"),
        ShopRelic(id: "k_ledger", name: "두꺼운 장부", base: 100, text: "상점 가격 -10%"),
        ShopRelic(id: "k_bell", name: "놋쇠 종", base: 130, text: "공격 간격 -5%"),
        ShopRelic(id: "k_herb", name: "약초 주머니", base: 120, text: "체력 +6%"),
        ShopRelic(id: "k_coin", name: "행운의 동전", base: 110, text: "소원 달성 골드 +10 추가"),
        ShopRelic(id: "k_dew", name: "아침 이슬병", base: 140, text: "정비 회복 +15%"),
        // synergy-linked: S = active synergies, Q = guests who belong to a synergy
        ShopRelic(id: "k_thread", name: "엉킨 실타래", base: 110, text: "켜진 시너지 1개당 공격 +4%", kind: "synergy"),
        ShopRelic(id: "k_lamp", name: "짝 등잔", base: 110, text: "켜진 시너지 1개당 체력 +4%", kind: "synergy"),
        ShopRelic(id: "k_chime", name: "겹종", base: 120, text: "켜진 시너지 1개당 간격 -2%", kind: "synergy"),
        ShopRelic(id: "k_guestbook", name: "낡은 방명록", base: 120, text: "파티가 4명이면 공격·체력 +8%", kind: "synergy"),
        ShopRelic(id: "k_pot", name: "큰 냄비", base: 100, text: "켜진 시너지 1개당 정비 회복 +5%p", kind: "synergy"),
        ShopRelic(id: "k_pin", name: "금빛 핀", base: 130, text: "켜진 시너지 3개 이상이면 공격 +12%", kind: "synergy"),
        ShopRelic(id: "k_quilt", name: "누비 이불", base: 110, text: "시너지에 든 동료 1명당 체력 +3%", kind: "synergy"),
        ShopRelic(id: "k_ticket", name: "단골 쪽지", base: 110, text: "소원을 이룬 동료 1명당 공격 +3%", kind: "synergy"),
        // rule-changing
        ShopRelic(id: "k_scale", name: "떠돌이 저울", base: 120, text: "상점 상품이 카드 1장 늘어난다", kind: "rule"),
        ShopRelic(id: "k_dice", name: "닳은 주사위", base: 100, text: "보상 화면마다 다시 뽑기 1회 무료", kind: "rule"),
        ShopRelic(id: "k_purse", name: "새는 주머니", base: 90, text: "보상을 넘기면 골드 +40(기본 +15)", kind: "rule"),
        ShopRelic(id: "k_hourglass", name: "모래시계", base: 130, text: "밤 끝 보상 선택지 +1", kind: "rule"),
    ]
    static func card(_ id: String) -> ShopCard? { cards.first { $0.id == id } }
    static func relic(_ id: String) -> ShopRelic? { relics.first { $0.id == id } }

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
