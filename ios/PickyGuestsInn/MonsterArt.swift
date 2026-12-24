// 자동 생성: node tools/art/pack_monsters.js (손으로 고치지 않는다)
import CoreGraphics

/// 몬스터·보스 그림 연결표. size = 컷 크기(점), feet = 발 위치(위에서 비율), dots = 1pt에 몇 점, body = 화면에서 보이는 키(pt), counts = 동작별 컷 수.
enum MonsterArt {
    struct Entry { let size: CGSize, feet: CGFloat, dots: CGFloat, body: CGFloat, counts: [String: Int] }
    /// 컷이 많은 동작의 시간(초): 전체 길이, 힘을 모은 때, 닿는 때.
    struct Clip { let length: Double, wind: Double, hit: Double }
    static let table: [String: Entry] = [
        "abyss_being": Entry(size: CGSize(width: 328, height: 265), feet: 0.9887, dots: 1.5, body: 141.3, counts: ["attack": 4, "darkness": 4, "down": 4, "hit": 2, "idle": 2, "phase2": 4, "summon": 4, "walk": 4]),
        "wolf_alpha": Entry(size: CGSize(width: 334, height: 204), feet: 0.9853, dots: 1.5, body: 133.3, counts: ["attack": 4, "down": 4, "hit": 2, "howl": 2, "idle": 2, "phase2": 1, "summon": 1, "walk": 4]),
        "ant": Entry(size: CGSize(width: 252, height: 173), feet: 0.9884, dots: 1.5, body: 78.7, counts: ["attack": 4, "down": 4, "hit": 2, "idle": 2, "walk": 4]),
        "ant_queen": Entry(size: CGSize(width: 326, height: 244), feet: 0.9877, dots: 1.5, body: 124, counts: ["attack": 4, "down": 4, "hit": 2, "idle": 2, "phase2": 4, "spit": 4, "summon": 4, "walk": 4]),
        "ant_soldier": Entry(size: CGSize(width: 264, height: 148), feet: 0.9797, dots: 1.5, body: 78, counts: ["attack": 4, "down": 4, "hit": 2, "idle": 2, "walk": 4]),
        "ant_winged": Entry(size: CGSize(width: 154, height: 117), feet: 0.9744, dots: 1.5, body: 75.3, counts: ["attack": 4, "down": 4, "hit": 2, "idle": 2, "walk": 4]),
        "bat": Entry(size: CGSize(width: 200, height: 112), feet: 0.9732, dots: 1.5, body: 72, counts: ["attack": 4, "down": 4, "hit": 2, "idle": 2, "walk": 4]),
        "clock_keeper": Entry(size: CGSize(width: 262, height: 260), feet: 0.9923, dots: 1.5, body: 164, counts: ["attack": 4, "down": 4, "hit": 2, "idle": 2, "phase2": 4, "seal": 4, "walk": 4, "wind": 4]),
        "dawn_guardian": Entry(size: CGSize(width: 232, height: 188), feet: 0.9894, dots: 1, body: 177, counts: ["attack": 13, "down": 20, "hit": 4, "idle": 4, "p2attack": 13, "p2hit": 4, "p2idle": 4, "p2seal": 22, "p2walk": 10, "p3attack": 13, "p3close": 24, "p3hit": 4, "p3idle": 4, "p3seal": 22, "p3walk": 10, "phase2": 18, "phase3": 19, "summon": 16, "walk": 10]),
        "dragon_black": Entry(size: CGSize(width: 200, height: 133), feet: 0.9774, dots: 1.5, body: 86, counts: ["attack": 4, "down": 4, "hit": 2, "idle": 2, "walk": 4]),
        "dragon_blue": Entry(size: CGSize(width: 272, height: 169), feet: 0.9822, dots: 1.5, body: 83.3, counts: ["attack": 4, "down": 4, "hit": 2, "idle": 2, "walk": 4]),
        "dragon_king": Entry(size: CGSize(width: 328, height: 252), feet: 0.9881, dots: 1.5, body: 160.7, counts: ["attack": 4, "breath": 4, "down": 4, "hit": 2, "idle": 2, "phase2": 4, "walk": 4]),
        "dragon_red": Entry(size: CGSize(width: 194, height: 147), feet: 0.9796, dots: 1.5, body: 86.7, counts: ["attack": 4, "down": 4, "hit": 2, "idle": 2, "walk": 4]),
        "eyeball": Entry(size: CGSize(width: 210, height: 122), feet: 0.9836, dots: 1.5, body: 74, counts: ["attack": 4, "down": 4, "hit": 2, "idle": 2, "walk": 4]),
        "gear": Entry(size: CGSize(width: 116, height: 117), feet: 0.9744, dots: 1.5, body: 75.3, counts: ["attack": 4, "down": 4, "hit": 2, "idle": 2, "walk": 4]),
        "gear_knight": Entry(size: CGSize(width: 176, height: 170), feet: 0.9824, dots: 1.5, body: 96, counts: ["attack": 4, "down": 4, "hit": 2, "idle": 2, "walk": 4]),
        "gear_soldier": Entry(size: CGSize(width: 160, height: 139), feet: 0.9784, dots: 1.5, body: 88.7, counts: ["attack": 4, "down": 4, "hit": 2, "idle": 2, "walk": 4]),
        "ghost": Entry(size: CGSize(width: 156, height: 142), feet: 0.9930, dots: 1.5, body: 90.7, counts: ["attack": 4, "down": 4, "hit": 2, "idle": 2, "walk": 4]),
        "mushroom": Entry(size: CGSize(width: 166, height: 140), feet: 0.9786, dots: 1.5, body: 73.3, counts: ["attack": 4, "down": 4, "hit": 2, "idle": 2, "walk": 4]),
        "mushroom_lord": Entry(size: CGSize(width: 292, height: 287), feet: 0.9930, dots: 1.5, body: 155.3, counts: ["attack": 4, "down": 4, "hit": 2, "idle": 2, "phase2": 4, "spore": 4, "walk": 4]),
        "mushroom_toxic": Entry(size: CGSize(width: 140, height: 134), feet: 0.9851, dots: 1.5, body: 86, counts: ["attack": 4, "down": 4, "hit": 2, "idle": 2, "walk": 4]),
        "mushroom_vine": Entry(size: CGSize(width: 148, height: 133), feet: 0.9850, dots: 1.5, body: 86, counts: ["attack": 4, "down": 4, "hit": 2, "idle": 2, "walk": 4]),
        "nol": Entry(size: CGSize(width: 152, height: 143), feet: 0.9860, dots: 1.5, body: 89.3, counts: ["attack": 4, "down": 4, "hit": 2, "idle": 2, "walk": 4]),
        "nol_archer": Entry(size: CGSize(width: 142, height: 147), feet: 0.9864, dots: 1.5, body: 94, counts: ["attack": 4, "down": 4, "hit": 2, "idle": 2, "walk": 4]),
        "nol_captain": Entry(size: CGSize(width: 270, height: 266), feet: 0.9925, dots: 1.5, body: 163.3, counts: ["attack": 4, "down": 4, "hit": 2, "idle": 2, "phase2": 4, "rally": 4, "throw": 4, "walk": 4]),
        "nol_soldier": Entry(size: CGSize(width: 158, height: 153), feet: 0.9869, dots: 1.5, body: 94, counts: ["attack": 4, "down": 4, "hit": 2, "idle": 2, "walk": 4]),
        "orc": Entry(size: CGSize(width: 188, height: 168), feet: 0.9881, dots: 1.5, body: 98.7, counts: ["attack": 4, "down": 4, "hit": 2, "idle": 2, "walk": 4]),
        "orc_chief": Entry(size: CGSize(width: 290, height: 270), feet: 0.9926, dots: 1.5, body: 169.3, counts: ["attack": 4, "charge": 4, "down": 4, "hit": 2, "idle": 2, "phase2": 2, "walk": 4]),
        "orc_shaman": Entry(size: CGSize(width: 184, height: 167), feet: 0.9880, dots: 1.5, body: 100, counts: ["attack": 4, "down": 4, "hit": 2, "idle": 2, "walk": 4]),
        "orc_warrior": Entry(size: CGSize(width: 184, height: 162), feet: 0.9877, dots: 1.5, body: 104, counts: ["attack": 4, "down": 4, "hit": 2, "idle": 2, "walk": 4]),
        "shade": Entry(size: CGSize(width: 158, height: 147), feet: 0.9864, dots: 1.5, body: 96, counts: ["attack": 4, "down": 4, "hit": 2, "idle": 2, "walk": 4]),
        "skeleton": Entry(size: CGSize(width: 180, height: 155), feet: 0.9806, dots: 1.5, body: 98.7, counts: ["attack": 4, "down": 4, "hit": 2, "idle": 2, "walk": 4]),
        "skeleton_captain": Entry(size: CGSize(width: 306, height: 283), feet: 0.9929, dots: 1.5, body: 170.7, counts: ["attack": 4, "down": 4, "guard": 4, "hit": 2, "idle": 2, "phase2": 2, "summon": 4, "walk": 4]),
        "slime": Entry(size: CGSize(width: 162, height: 98), feet: 0.9592, dots: 1.5, body: 50, counts: ["attack": 10, "down": 15, "hit": 7, "idle": 16, "walk": 7]),
        "slime_king": Entry(size: CGSize(width: 440, height: 203), feet: 0.9754, dots: 1.5, body: 114.7, counts: ["attack": 10, "down": 15, "hit": 7, "idle": 16, "split": 15, "walk": 7]),
        "slime_mage": Entry(size: CGSize(width: 242, height: 130), feet: 0.8846, dots: 1.5, body: 63.3, counts: ["attack": 10, "down": 15, "hit": 7, "idle": 16, "walk": 7]),
        "slime_warrior": Entry(size: CGSize(width: 278, height: 111), feet: 0.8559, dots: 1.5, body: 50, counts: ["attack": 10, "down": 15, "hit": 7, "idle": 16, "walk": 7]),
        "tentacle": Entry(size: CGSize(width: 158, height: 135), feet: 0.9778, dots: 1.5, body: 86, counts: ["attack": 4, "down": 4, "hit": 2, "idle": 2, "walk": 4]),
        "wolf": Entry(size: CGSize(width: 256, height: 134), feet: 0.9776, dots: 1.5, body: 76.7, counts: ["attack": 4, "down": 4, "hit": 2, "idle": 2, "walk": 4]),
        "wolf_pup": Entry(size: CGSize(width: 142, height: 105), feet: 0.9714, dots: 1.5, body: 66.7, counts: ["attack": 4, "down": 4, "hit": 2, "idle": 2, "walk": 4]),
        "zombie": Entry(size: CGSize(width: 182, height: 157), feet: 0.9873, dots: 1.5, body: 96.7, counts: ["attack": 4, "down": 4, "hit": 2, "idle": 2, "walk": 4]),
    ]
    static let clips: [String: [String: Clip]] = [
        "dawn_guardian": ["attack": Clip(length: 1.3, wind: 0.46, hit: 0.6), "down": Clip(length: 2.4, wind: 0, hit: 0), "hit": Clip(length: 0.6, wind: 0, hit: 0), "idle": Clip(length: 2, wind: 0, hit: 0), "p2attack": Clip(length: 1.3, wind: 0.46, hit: 0.6), "p2hit": Clip(length: 0.6, wind: 0, hit: 0), "p2idle": Clip(length: 2, wind: 0, hit: 0), "p2seal": Clip(length: 2.2, wind: 1.35, hit: 1.4), "p2walk": Clip(length: 1.1, wind: 0, hit: 0), "p3attack": Clip(length: 1.3, wind: 0.46, hit: 0.6), "p3close": Clip(length: 2.4, wind: 1.35, hit: 1.4), "p3hit": Clip(length: 0.6, wind: 0, hit: 0), "p3idle": Clip(length: 2, wind: 0, hit: 0), "p3seal": Clip(length: 2.2, wind: 1.35, hit: 1.4), "p3walk": Clip(length: 1.3, wind: 0, hit: 0), "phase2": Clip(length: 2.2, wind: 0, hit: 0), "phase3": Clip(length: 2.8, wind: 0, hit: 0), "summon": Clip(length: 1.6, wind: 0.95, hit: 1), "walk": Clip(length: 1.1, wind: 0, hit: 0)],
        "slime": ["attack": Clip(length: 1, wind: 0.25, hit: 0.36), "down": Clip(length: 1.5, wind: 0, hit: 0), "hit": Clip(length: 0.7, wind: 0, hit: 0), "idle": Clip(length: 1.6, wind: 0, hit: 0), "walk": Clip(length: 0.7, wind: 0, hit: 0)],
        "slime_king": ["attack": Clip(length: 1, wind: 0.25, hit: 0.36), "down": Clip(length: 1.5, wind: 0, hit: 0), "hit": Clip(length: 0.7, wind: 0, hit: 0), "idle": Clip(length: 1.6, wind: 0, hit: 0), "split": Clip(length: 1.5, wind: 0, hit: 0), "walk": Clip(length: 0.7, wind: 0, hit: 0)],
        "slime_mage": ["attack": Clip(length: 1, wind: 0.25, hit: 0.36), "down": Clip(length: 1.5, wind: 0, hit: 0), "hit": Clip(length: 0.7, wind: 0, hit: 0), "idle": Clip(length: 1.6, wind: 0, hit: 0), "walk": Clip(length: 0.7, wind: 0, hit: 0)],
        "slime_warrior": ["attack": Clip(length: 1, wind: 0.25, hit: 0.36), "down": Clip(length: 1.5, wind: 0, hit: 0), "hit": Clip(length: 0.7, wind: 0, hit: 0), "idle": Clip(length: 1.6, wind: 0, hit: 0), "walk": Clip(length: 0.7, wind: 0, hit: 0)],
    ]
}
