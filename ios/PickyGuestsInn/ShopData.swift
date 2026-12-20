import Foundation
import CoreGraphics

/// docs/12_ECONOMY.md: cards (instant, permanent) and relics (passive) sold in the shop. Values are first drafts.
struct ShopCard: Identifiable {
    let id: String, name: String, rare: Bool, base: Int, text: String
    var attack: CGFloat = 1, hp: CGFloat = 1, haste: CGFloat = 1, heal: CGFloat = 0
}
struct ShopRelic: Identifiable {
    let id: String, name: String, base: Int, text: String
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
        ShopCard(id: "r_fang", name: "붉은 송곳니", rare: true, base: 80, text: "공격 +18%", attack: 1.18),
        ShopCard(id: "r_wall", name: "오래된 성벽", rare: true, base: 80, text: "체력 +18%", hp: 1.18),
        ShopCard(id: "r_wind", name: "한밤의 바람", rare: true, base: 80, text: "공격 간격 -10%", haste: 0.90),
        ShopCard(id: "r_morn", name: "아침 한 모금", rare: true, base: 90, text: "전원 완전 회복, 체력 +5%", hp: 1.05, heal: 1),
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
    ]
    static func card(_ id: String) -> ShopCard? { cards.first { $0.id == id } }
    static func relic(_ id: String) -> ShopRelic? { relics.first { $0.id == id } }

    /// docs/12: price = base x (1 + 0.1 x (zone - 1)); the ledger relic takes 10% off.
    static func price(base: Int, zone: Int, ledger: Bool) -> Int {
        Int((Double(base) * (1 + 0.1 * Double(zone - 1)) * (ledger ? 0.9 : 1)).rounded())
    }
    static let healItemPrice = 25
}
