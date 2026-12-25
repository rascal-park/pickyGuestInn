// 손님 그림 치수표. 2026-12-25: 18컷 확정 시트(assets/incoming/pixel-motion-test)를 tools/art/pack_guests.swift 로 잘라 다시 씀. 탄 자리는 공격 2번 컷(맞는 컷)의 무기 끝, 손 자리는 대기 0번 컷의 든 물건(재단사는 공격 2번 컷 바늘 끝, 용 입은 공격 2번 컷). 2026-12-25 컷 위에 점을 찍어 확인.
// 그림을 바꾸면 숫자도 같이 고친다 (만들던 도구 apply_guests.js 는 2026-12-24 정리, Git cc11251).
import CoreGraphics

/// 손님 17명 그림 연결표. 1pt = 1.5점. size = 컷 크기(점), feet = 발 위치(위에서 비율), body = 서 있을 때 키(pt), box = 컷 안에서 서 있는 몸의 자리(점), counts = 동작별 컷 수.
enum GuestArt {
    struct Entry { let size: CGSize, feet: CGFloat, body: CGFloat, box: CGRect, counts: [String: Int] }
    static let dots: CGFloat = 1.5
    static let table: [String: Entry] = [
        "clockmaker": Entry(size: CGSize(width: 188, height: 161), feet: 0.9938, body: 104.0, box: CGRect(x: 61, y: 4, width: 72, height: 156), counts: ["idle": 4, "walk": 4, "attack": 4, "hit": 2, "down": 4]),
        "bard": Entry(size: CGSize(width: 184, height: 162), feet: 0.9938, body: 106.0, box: CGRect(x: 43, y: 2, width: 104, height: 159), counts: ["idle": 4, "walk": 4, "attack": 4, "hit": 2, "down": 4]),
        "cook": Entry(size: CGSize(width: 180, height: 156), feet: 0.9936, body: 101.3, box: CGRect(x: 48, y: 3, width: 79, height: 152), counts: ["idle": 4, "walk": 4, "attack": 4, "hit": 2, "down": 4]),
        "swordsman": Entry(size: CGSize(width: 242, height: 163), feet: 0.9939, body: 106.7, box: CGRect(x: 82, y: 2, width: 80, height: 160), counts: ["idle": 4, "walk": 4, "attack": 4, "hit": 2, "down": 4]),
        "innkeeper": Entry(size: CGSize(width: 172, height: 156), feet: 0.9936, body: 101.3, box: CGRect(x: 39, y: 3, width: 94, height: 152), counts: ["idle": 4, "walk": 4, "attack": 4, "hit": 2, "down": 4]),
        "hunter": Entry(size: CGSize(width: 184, height: 160), feet: 0.9938, body: 104.7, box: CGRect(x: 46, y: 2, width: 90, height: 157), counts: ["idle": 4, "walk": 4, "attack": 4, "hit": 2, "down": 4]),
        "tailor": Entry(size: CGSize(width: 158, height: 142), feet: 0.9930, body: 91.3, box: CGRect(x: 43, y: 4, width: 75, height: 137), counts: ["idle": 4, "walk": 4, "attack": 4, "hit": 2, "down": 4]),
        "witch": Entry(size: CGSize(width: 194, height: 177), feet: 0.9944, body: 115.3, box: CGRect(x: 50, y: 3, width: 94, height: 173), counts: ["idle": 4, "walk": 4, "attack": 4, "hit": 2, "down": 4]),
        "librarian": Entry(size: CGSize(width: 182, height: 156), feet: 0.9936, body: 101.3, box: CGRect(x: 59, y: 3, width: 62, height: 152), counts: ["idle": 4, "walk": 4, "attack": 4, "hit": 2, "down": 4]),
        "potter": Entry(size: CGSize(width: 172, height: 153), feet: 0.9935, body: 98.7, box: CGRect(x: 54, y: 4, width: 60, height: 148), counts: ["idle": 4, "walk": 4, "attack": 4, "hit": 2, "down": 4]),
        "courier": Entry(size: CGSize(width: 172, height: 154), feet: 0.9935, body: 100.7, box: CGRect(x: 34, y: 2, width: 101, height: 151), counts: ["idle": 4, "walk": 4, "attack": 4, "hit": 2, "down": 4]),
        "ferryman": Entry(size: CGSize(width: 254, height: 165), feet: 0.9939, body: 107.3, box: CGRect(x: 83, y: 3, width: 91, height: 161), counts: ["idle": 4, "walk": 4, "attack": 4, "hit": 2, "down": 4]),
        "giant": Entry(size: CGSize(width: 238, height: 198), feet: 0.9949, body: 128.0, box: CGRect(x: 61, y: 5, width: 115, height: 192), counts: ["idle": 4, "walk": 4, "attack": 4, "hit": 2, "down": 4]),
        "bathkeeper": Entry(size: CGSize(width: 170, height: 147), feet: 0.9932, body: 96.0, box: CGRect(x: 46, y: 2, width: 77, height: 144), counts: ["idle": 4, "walk": 4, "attack": 4, "hit": 2, "down": 4]),
        "guide": Entry(size: CGSize(width: 212, height: 156), feet: 0.9936, body: 102.0, box: CGRect(x: 62, y: 2, width: 85, height: 153), counts: ["idle": 4, "walk": 4, "attack": 4, "hit": 2, "down": 4]),
        "rabbit": Entry(size: CGSize(width: 184, height: 165), feet: 0.9939, body: 108.0, box: CGRect(x: 46, y: 2, width: 89, height: 162), counts: ["idle": 4, "walk": 4, "attack": 4, "hit": 2, "down": 4]),
        "dragon": Entry(size: CGSize(width: 204, height: 165), feet: 0.9939, body: 108.0, box: CGRect(x: 53, y: 2, width: 98, height: 162), counts: ["idle": 4, "walk": 4, "attack": 4, "hit": 2, "down": 4]),
    ]
    /// 공격할 때 탄이 나가는 자리 (컷의 점, 공격 2번 컷 기준).
    static let muzzle: [String: CGPoint] = [
        "dragon": CGPoint(x: 186, y: 70),
        "bard": CGPoint(x: 152, y: 61),
        "librarian": CGPoint(x: 173, y: 44),
        "clockmaker": CGPoint(x: 155, y: 55),
        "courier": CGPoint(x: 155, y: 59),
        "rabbit": CGPoint(x: 158, y: 128),
        "guide": CGPoint(x: 198, y: 50),
        "ferryman": CGPoint(x: 240, y: 62),
        "hunter": CGPoint(x: 175, y: 60),
        "witch": CGPoint(x: 185, y: 59),
        "innkeeper": CGPoint(x: 163, y: 88)]
    /// 스킬 전에 힘이 모이는 손 (컷의 점). 없으면 발밑.
    static let hand: [String: CGPoint] = [
        "witch": CGPoint(x: 125, y: 85),
        "cook": CGPoint(x: 110, y: 76),
        "bard": CGPoint(x: 96, y: 87),
        "tailor": CGPoint(x: 148, y: 57),
        "bathkeeper": CGPoint(x: 114, y: 77),
        "librarian": CGPoint(x: 104, y: 66),
        "clockmaker": CGPoint(x: 121, y: 56),
        "guide": CGPoint(x: 75, y: 24),
        "hunter": CGPoint(x: 125, y: 92),
        "potter": CGPoint(x: 101, y: 68),
        "dragon": CGPoint(x: 142, y: 55),
        "innkeeper_key": CGPoint(x: 88, y: 104),
        "innkeeper_lantern": CGPoint(x: 122, y: 112),
        "dragon_mouth": CGPoint(x: 106, y: 45)]
}
