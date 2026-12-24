import UIKit

/// One table for the 15 battle backgrounds (docs/11_AREAS_AND_BACKGROUNDS.md).
/// Art: `assets/backgrounds/battle_<id>.png` (666x308 pixel art, approved in docs/monster-75/maps), staged by native-assets.txt as `battle_<id>.png`.
/// Until the PNG exists the scene paints a flat fallback from `sky` / `ground`, so every area is playable and testable now.
struct AreaInfo {
    let id: String
    let name: String
    let tier: Int            // 1...3 (0 = fixed rooms)
    let sky: UIColor         // fallback: upper part
    let ground: UIColor      // fallback: floor band (kept plain, like the real art must be)
    var art: String { "battle_" + id }
}

enum AreaData {
    private static func c(_ r: Int, _ g: Int, _ b: Int) -> UIColor {
        UIColor(red: CGFloat(r) / 255, green: CGFloat(g) / 255, blue: CGFloat(b) / 255, alpha: 1)
    }

    static let all: [String: AreaInfo] = {
        let list = [
            AreaInfo(id: "first", name: "첫 번째 방", tier: 0, sky: c(22, 24, 40), ground: c(40, 36, 52)),
            AreaInfo(id: "graveyard", name: "묘지", tier: 1, sky: c(36, 46, 58), ground: c(56, 66, 76)),
            AreaInfo(id: "anthill", name: "개미굴", tier: 1, sky: c(50, 36, 28), ground: c(84, 62, 44)),
            AreaInfo(id: "wolf", name: "늑대의 방", tier: 1, sky: c(14, 36, 36), ground: c(30, 56, 50)),
            AreaInfo(id: "mushroom", name: "버섯 숲", tier: 1, sky: c(40, 26, 62), ground: c(54, 80, 52)),
            AreaInfo(id: "plains", name: "거친 평야", tier: 2, sky: c(120, 74, 44), ground: c(142, 108, 62)),
            AreaInfo(id: "harbor", name: "선착장", tier: 2, sky: c(22, 40, 74), ground: c(46, 70, 104)),
            AreaInfo(id: "clocktower", name: "시계탑", tier: 2, sky: c(70, 54, 28), ground: c(106, 84, 44)),
            AreaInfo(id: "mountain", name: "거친 산", tier: 3, sky: c(86, 30, 26), ground: c(112, 56, 44)),
            AreaInfo(id: "abyss", name: "심연 입구", tier: 3, sky: c(14, 12, 40), ground: c(34, 28, 74)),
            AreaInfo(id: "frost", name: "얼어붙은 고개", tier: 3, sky: c(26, 40, 76), ground: c(86, 108, 150)),
            AreaInfo(id: "theater", name: "붉은 인형극장", tier: 2, sky: c(64, 18, 20), ground: c(96, 62, 38)),
            AreaInfo(id: "library", name: "잊힌 서고", tier: 2, sky: c(44, 30, 20), ground: c(84, 60, 36)),
            AreaInfo(id: "rooms", name: "빈 객실 복도", tier: 1, sky: c(46, 62, 44), ground: c(82, 54, 34)),
            AreaInfo(id: "dawn", name: "새벽 문", tier: 0, sky: c(250, 214, 158), ground: c(222, 178, 120)),
        ]
        return Dictionary(uniqueKeysWithValues: list.map { ($0.id, $0) })
    }()

    /// Door -> background id. Resting rooms never fight; the unknown case falls back to the first room.
    static func id(for kind: DoorKind) -> String {
        switch kind {
        case .graveyard: return "graveyard"
        case .antNest: return "anthill"
        case .wolfDen: return "wolf"
        case .mushroom: return "mushroom"
        case .plains: return "plains"
        case .dock: return "harbor"
        case .clocktower: return "clocktower"
        case .mountain: return "mountain"
        case .abyss: return "abyss"
        case .frost: return "frost"
        case .theater: return "theater"
        case .library: return "library"
        case .rooms: return "rooms"
        case .dawn: return "dawn"
        case .rest, .guardian, .mystery: return "first"
        }
    }

    /// Room boss (docs/11 §4): appears on the last night of a zone, from the room picked last. Night 12 = the dawn door guardian.
    static func bossId(for kind: DoorKind) -> String {
        switch kind {
        case .graveyard: return "skeleton_captain"
        case .antNest: return "ant_queen"
        case .wolfDen: return "wolf_alpha"
        case .mushroom: return "mushroom_lord"
        case .plains: return "orc_chief"
        case .dock: return "nol_captain"
        case .clocktower: return "clock_keeper"
        case .mountain: return "dragon_king"
        case .abyss: return "abyss_being"
        case .frost: return "frost_stag"
        case .theater: return "puppet_master"
        case .library: return "blank_archivist"
        case .rooms: return "empty_butler"
        case .dawn: return "dawn_guardian"
        case .rest, .guardian, .mystery: return "slime_king"
        }
    }

    static func info(_ id: String) -> AreaInfo { all[id] ?? all["first"]! }
}
