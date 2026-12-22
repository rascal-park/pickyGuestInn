// 자동 생성: swift tools/art/gen_monster_art.swift (손으로 고치지 않는다)
import CoreGraphics

/// 몬스터·보스 시트 연결표. frame = 512 정사각 컷의 화면 높이(pt), feet = 발 위치(위에서 비율), body = 화면에서 보이는 키(pt), counts = 모션별 컷 수.
enum MonsterArt {
    struct Entry { let feet: CGFloat, frame: CGFloat, body: CGFloat, counts: [String: Int] }
    static let table: [String: Entry] = [
        "abyss_being": Entry(feet: 0.962890625, frame: 204.8, body: 126.4, counts: ["attack": 4, "darkness": 4, "down": 4, "hit": 2, "idle": 2, "phase2": 4, "summon": 4, "walk": 4]),
        "ant": Entry(feet: 0.962890625, frame: 155.2, body: 60.0, counts: ["attack": 4, "down": 4, "hit": 2, "idle": 2, "walk": 4]),
        "ant_queen": Entry(feet: 0.962890625, frame: 204.8, body: 111.6, counts: ["attack": 4, "down": 4, "hit": 2, "idle": 2, "phase2": 4, "spit": 4, "summon": 4, "walk": 4]),
        "ant_soldier": Entry(feet: 0.962890625, frame: 170.7, body: 60.0, counts: ["attack": 4, "down": 4, "hit": 2, "idle": 2, "walk": 4]),
        "ant_winged": Entry(feet: 0.962890625, frame: 122.9, body: 60.7, counts: ["attack": 4, "down": 4, "hit": 2, "idle": 2, "walk": 4]),
        "bat": Entry(feet: 0.962890625, frame: 189.6, body: 60.0, counts: ["attack": 4, "down": 4, "hit": 2, "idle": 2, "walk": 4]),
        "clock_keeper": Entry(feet: 0.962890625, frame: 204.8, body: 163.6, counts: ["attack": 4, "down": 4, "hit": 2, "idle": 2, "phase2": 4, "seal": 4, "walk": 4, "wind": 4]),
        "dawn_guardian": Entry(feet: 0.962890625, frame: 201.0, body: 170.0, counts: ["attack": 4, "down": 4, "hit": 2, "idle": 2, "phase2": 4, "phase3": 4, "seal": 4, "summon": 4, "walk": 4]),
        "dragon_black": Entry(feet: 0.962890625, frame: 122.9, body: 61.4, counts: ["attack": 4, "down": 4, "hit": 2, "idle": 2, "walk": 4]),
        "dragon_blue": Entry(feet: 0.962890625, frame: 135.9, body: 60.0, counts: ["attack": 4, "down": 4, "hit": 2, "idle": 2, "walk": 4]),
        "dragon_king": Entry(feet: 0.962890625, frame: 204.8, body: 144.0, counts: ["attack": 4, "breath": 4, "down": 4, "hit": 2, "idle": 2, "phase2": 4, "walk": 4]),
        "dragon_red": Entry(feet: 0.962890625, frame: 122.9, body: 62.2, counts: ["attack": 4, "down": 4, "hit": 2, "idle": 2, "walk": 4]),
        "eyeball": Entry(feet: 0.962890625, frame: 122.9, body: 61.7, counts: ["attack": 4, "down": 4, "hit": 2, "idle": 2, "walk": 4]),
        "gear": Entry(feet: 0.962890625, frame: 122.9, body: 67.4, counts: ["attack": 4, "down": 4, "hit": 2, "idle": 2, "walk": 4]),
        "gear_knight": Entry(feet: 0.962890625, frame: 122.9, body: 84.5, counts: ["attack": 4, "down": 4, "hit": 2, "idle": 2, "walk": 4]),
        "gear_soldier": Entry(feet: 0.962890625, frame: 122.9, body: 77.8, counts: ["attack": 4, "down": 4, "hit": 2, "idle": 2, "walk": 4]),
        "ghost": Entry(feet: 0.962890625, frame: 122.9, body: 90.7, counts: ["attack": 4, "down": 4, "hit": 2, "idle": 2, "walk": 4]),
        "mushroom": Entry(feet: 0.962890625, frame: 122.9, body: 66.2, counts: ["attack": 4, "down": 4, "hit": 2, "idle": 2, "walk": 4]),
        "mushroom_lord": Entry(feet: 0.962890625, frame: 204.8, body: 158.8, counts: ["attack": 4, "down": 4, "hit": 2, "idle": 2, "phase2": 4, "spore": 4, "walk": 4]),
        "mushroom_toxic": Entry(feet: 0.962890625, frame: 122.9, body: 79.0, counts: ["attack": 4, "down": 4, "hit": 2, "idle": 2, "walk": 4]),
        "mushroom_vine": Entry(feet: 0.962890625, frame: 122.9, body: 79.0, counts: ["attack": 4, "down": 4, "hit": 2, "idle": 2, "walk": 4]),
        "nol": Entry(feet: 0.962890625, frame: 122.9, body: 76.8, counts: ["attack": 4, "down": 4, "hit": 2, "idle": 2, "walk": 4]),
        "nol_archer": Entry(feet: 0.962890625, frame: 122.9, body: 80.6, counts: ["attack": 4, "down": 4, "hit": 2, "idle": 2, "walk": 4]),
        "nol_captain": Entry(feet: 0.962890625, frame: 204.8, body: 162.8, counts: ["attack": 4, "down": 4, "hit": 2, "idle": 2, "phase2": 4, "rally": 4, "throw": 4, "walk": 4]),
        "nol_soldier": Entry(feet: 0.962890625, frame: 122.9, body: 81.1, counts: ["attack": 4, "down": 4, "hit": 2, "idle": 2, "walk": 4]),
        "orc": Entry(feet: 0.962890625, frame: 122.9, body: 95.3, counts: ["attack": 4, "down": 4, "hit": 2, "idle": 2, "walk": 4]),
        "orc_chief": Entry(feet: 0.962890625, frame: 204.3, body: 170.0, counts: ["attack": 4, "charge": 4, "down": 4, "hit": 2, "idle": 2, "phase2": 2, "walk": 4]),
        "orc_shaman": Entry(feet: 0.962890625, frame: 170.1, body: 96.0, counts: ["attack": 4, "down": 4, "hit": 2, "idle": 2, "walk": 4]),
        "orc_warrior": Entry(feet: 0.962890625, frame: 169.5, body: 100.0, counts: ["attack": 4, "down": 4, "hit": 2, "idle": 2, "walk": 4]),
        "shade": Entry(feet: 0.962890625, frame: 122.9, body: 91.0, counts: ["attack": 4, "down": 4, "hit": 2, "idle": 2, "walk": 4]),
        "skeleton": Entry(feet: 0.962890625, frame: 122.9, body: 98.9, counts: ["attack": 4, "down": 4, "hit": 2, "idle": 2, "walk": 4]),
        "skeleton_captain": Entry(feet: 0.962890625, frame: 202.4, body: 170.0, counts: ["attack": 4, "down": 4, "guard": 4, "hit": 2, "idle": 2, "phase2": 2, "summon": 4, "walk": 4]),
        "tentacle": Entry(feet: 0.962890625, frame: 122.9, body: 86.2, counts: ["attack": 4, "down": 4, "hit": 2, "idle": 2, "walk": 4]),
        "wolf": Entry(feet: 0.962890625, frame: 179.6, body: 60.0, counts: ["attack": 4, "down": 4, "hit": 2, "idle": 2, "walk": 4]),
        "wolf_alpha": Entry(feet: 0.962890625, frame: 204.8, body: 116.4, counts: ["attack": 4, "down": 4, "hit": 2, "howl": 2, "idle": 2, "phase2": 1, "summon": 1, "walk": 4]),
        "wolf_pup": Entry(feet: 0.962890625, frame: 152.8, body: 60.0, counts: ["attack": 4, "down": 4, "hit": 2, "idle": 2, "walk": 4]),
        "zombie": Entry(feet: 0.962890625, frame: 122.9, body: 95.0, counts: ["attack": 4, "down": 4, "hit": 2, "idle": 2, "walk": 4]),
    ]
}
