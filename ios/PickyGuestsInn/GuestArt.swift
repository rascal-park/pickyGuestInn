// 손님 그림 치수표. 그림을 바꾸면 숫자도 같이 고친다 (만들던 도구 apply_guests.js 는 2026-12-24 정리, Git cc11251).
import CoreGraphics

/// 손님 17명 그림 연결표. 1pt = 1.5점. size = 컷 크기(점), feet = 발 위치(위에서 비율), body = 서 있을 때 키(pt), box = 컷 안에서 서 있는 몸의 자리(점), counts = 동작별 컷 수.
enum GuestArt {
    struct Entry { let size: CGSize, feet: CGFloat, body: CGFloat, box: CGRect, counts: [String: Int] }
    static let dots: CGFloat = 1.5
    static let table: [String: Entry] = [
        "clockmaker": Entry(size: CGSize(width: 166, height: 165), feet: 0.9879, body: 103.3, box: CGRect(x: 37, y: 8, width: 78, height: 156), counts: ["idle": 2, "walk": 4, "attack": 4, "hit": 2, "down": 4]),
        "bard": Entry(size: CGSize(width: 168, height: 167), feet: 0.9760, body: 105.3, box: CGRect(x: 37, y: 5, width: 99, height: 159), counts: ["idle": 2, "walk": 4, "attack": 4, "hit": 2, "down": 4]),
        "cook": Entry(size: CGSize(width: 198, height: 154), feet: 0.9870, body: 100.0, box: CGRect(x: 57, y: 2, width: 83, height: 151), counts: ["idle": 2, "walk": 4, "attack": 4, "hit": 2, "down": 4]),
        "swordsman": Entry(size: CGSize(width: 176, height: 165), feet: 0.9818, body: 104.7, box: CGRect(x: 51, y: 4, width: 78, height: 159), counts: ["idle": 2, "walk": 4, "attack": 4, "hit": 2, "down": 4]),
        "innkeeper": Entry(size: CGSize(width: 172, height: 158), feet: 0.9747, body: 100.7, box: CGRect(x: 40, y: 3, width: 94, height: 152), counts: ["idle": 2, "walk": 4, "attack": 4, "hit": 2, "down": 4, "attack_key": 4, "attack_lantern": 4]),
        "hunter": Entry(size: CGSize(width: 174, height: 159), feet: 0.9937, body: 104.0, box: CGRect(x: 47, y: 2, width: 91, height: 155), counts: ["idle": 2, "walk": 4, "attack": 4, "hit": 2, "down": 4]),
        "tailor": Entry(size: CGSize(width: 172, height: 139), feet: 0.9856, body: 90.0, box: CGRect(x: 47, y: 2, width: 85, height: 136), counts: ["idle": 2, "walk": 4, "attack": 4, "hit": 2, "down": 4]),
        "witch": Entry(size: CGSize(width: 188, height: 178), feet: 0.9831, body: 114.0, box: CGRect(x: 36, y: 4, width: 113, height: 172), counts: ["idle": 2, "walk": 4, "attack": 4, "hit": 2, "down": 4]),
        "librarian": Entry(size: CGSize(width: 158, height: 156), feet: 0.9744, body: 100.0, box: CGRect(x: 36, y: 2, width: 74, height: 151), counts: ["idle": 2, "walk": 4, "attack": 4, "hit": 2, "down": 4]),
        "potter": Entry(size: CGSize(width: 176, height: 156), feet: 0.9551, body: 98.0, box: CGRect(x: 52, y: 2, width: 69, height: 148), counts: ["idle": 2, "walk": 4, "attack": 4, "hit": 2, "down": 4]),
        "courier": Entry(size: CGSize(width: 184, height: 158), feet: 0.9620, body: 100.0, box: CGRect(x: 43, y: 2, width: 92, height: 151), counts: ["idle": 2, "walk": 4, "attack": 4, "hit": 2, "down": 4]),
        "ferryman": Entry(size: CGSize(width: 240, height: 168), feet: 0.9345, body: 103.3, box: CGRect(x: 78, y: 2, width: 94, height: 156), counts: ["idle": 2, "walk": 4, "attack": 4, "hit": 2, "down": 4]),
        "giant": Entry(size: CGSize(width: 228, height: 196), feet: 0.9898, body: 125.3, box: CGRect(x: 67, y: 6, width: 121, height: 189), counts: ["idle": 2, "walk": 4, "attack": 4, "hit": 2, "down": 4]),
        "bathkeeper": Entry(size: CGSize(width: 158, height: 150), feet: 0.9867, body: 95.3, box: CGRect(x: 40, y: 5, width: 72, height: 143), counts: ["idle": 2, "walk": 4, "attack": 4, "hit": 2, "down": 4]),
        "guide": Entry(size: CGSize(width: 186, height: 158), feet: 0.9747, body: 100.7, box: CGRect(x: 53, y: 3, width: 91, height: 152), counts: ["idle": 2, "walk": 4, "attack": 4, "hit": 2, "down": 4]),
        "rabbit": Entry(size: CGSize(width: 168, height: 163), feet: 0.9816, body: 105.3, box: CGRect(x: 52, y: 2, width: 79, height: 159), counts: ["idle": 2, "walk": 4, "attack": 4, "hit": 2, "down": 4]),
        "dragon": Entry(size: CGSize(width: 172, height: 166), feet: 0.9940, body: 107.3, box: CGRect(x: 33, y: 4, width: 98, height: 160), counts: ["idle": 2, "walk": 4, "attack": 4, "hit": 2, "down": 4]),
    ]
    /// 공격할 때 탄이 나가는 자리 (컷의 점).
    static let muzzle: [String: CGPoint] = [
        "dragon": CGPoint(x: 125, y: 29),
        "bard": CGPoint(x: 131, y: 57),
        "librarian": CGPoint(x: 116, y: 44),
        "clockmaker": CGPoint(x: 120, y: 54),
        "courier": CGPoint(x: 172, y: 50),
        "rabbit": CGPoint(x: 143, y: 82),
        "guide": CGPoint(x: 157, y: 50),
        "ferryman": CGPoint(x: 212, y: 108),
        "hunter": CGPoint(x: 144, y: 48),
        "witch": CGPoint(x: 148, y: 63),
        "innkeeper": CGPoint(x: 146, y: 72)]
    /// 스킬 전에 힘이 모이는 손 (컷의 점). 없으면 발밑.
    static let hand: [String: CGPoint] = [
        "witch": CGPoint(x: 155, y: 80),
        "cook": CGPoint(x: 176, y: 69),
        "bard": CGPoint(x: 91, y: 88),
        "tailor": CGPoint(x: 148, y: 49),
        "bathkeeper": CGPoint(x: 110, y: 53),
        "librarian": CGPoint(x: 125, y: 47),
        "clockmaker": CGPoint(x: 120, y: 54),
        "guide": CGPoint(x: 157, y: 50),
        "hunter": CGPoint(x: 144, y: 48),
        "potter": CGPoint(x: 38, y: 82),
        "dragon": CGPoint(x: 112, y: 56),
        "innkeeper_key": CGPoint(x: 167, y: 26),
        "innkeeper_lantern": CGPoint(x: 146, y: 70),
        "dragon_mouth": CGPoint(x: 91, y: 54)]
}
