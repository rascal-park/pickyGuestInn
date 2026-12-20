import AVFoundation
import Foundation
import UIKit

/// Music and sound effects. Files are `Art/sfx_*.wav` and `Art/bgm_*.m4a` (AAC), made by tools/audio/make_audio.js and make_music.js.
/// Plays alongside other apps and stays quiet when the ring switch is on silent.
enum InnSound {
    enum Track: String {
        case title = "bgm_title"
        case camp = "bgm_camp"
        case battle = "bgm_battle"
        case boss = "bgm_boss"
    }

    static let musicKey = "inn.music"
    static let effectsKey = "inn.sfx"
    static var musicOn: Bool { UserDefaults.standard.object(forKey: musicKey) as? Bool ?? true }
    static let sfxVolumeKey = "inn.sfxvol"
    /// Master gain for effects. Default 0.55 so the music is not buried (docs: music 100%, effects ~55%).
    static var sfxGain: Float { UserDefaults.standard.object(forKey: sfxVolumeKey) == nil ? 0.55 : Float(UserDefaults.standard.double(forKey: sfxVolumeKey)) }
    static var effectsOn: Bool { UserDefaults.standard.object(forKey: effectsKey) as? Bool ?? true }

    private static let musicVolume: Float = 0.5
    private static var pools: [String: [AVAudioPlayer]] = [:]
    private static var lastPlayed: [String: TimeInterval] = [:]
    private static var musicPlayer: AVAudioPlayer?
    private static var track: Track?
    private static var playingFile: String?
    /// Battle area (AreaData id). Set when a fight starts so the battle and boss tracks follow the room.
    static var area = "first"

    /// File for a track: battle and boss music differ by room; unknown rooms use the generic track.
    private static func file(for track: Track) -> String {
        let key = area == "first" ? "slime" : area
        switch track {
        case .battle: return url("bgm_room_\(key)") != nil ? "bgm_room_\(key)" : track.rawValue
        case .boss: return url("bgm_boss_\(key)") != nil ? "bgm_boss_\(key)" : track.rawValue
        default: return track.rawValue
        }
    }

    private static let session: Void = {
        try? AVAudioSession.sharedInstance().setCategory(.ambient, mode: .default)
        try? AVAudioSession.sharedInstance().setActive(true)
    }()

    private static func url(_ name: String) -> URL? {
        Bundle.main.url(forResource: name, withExtension: name.hasPrefix("bgm_") ? "m4a" : "wav", subdirectory: "Art")
    }

    /// Plays a short sound. The same sound is not restarted within 60 ms, and at most four play at once.
    static func play(_ name: String, volume: Float = 1) {
        guard effectsOn else { return }
        _ = session
        let file = name.hasPrefix("sfx_") ? name : "sfx_" + name
        let now = ProcessInfo.processInfo.systemUptime
        if let last = lastPlayed[file], now - last < 0.06 { return }
        lastPlayed[file] = now
        var pool = pools[file] ?? []
        if let idle = pool.first(where: { !$0.isPlaying }) {
            idle.volume = volume * sfxGain
            idle.currentTime = 0
            idle.play()
            return
        }
        guard pool.count < 4, let url = url(file), let player = try? AVAudioPlayer(contentsOf: url) else { return }
        player.volume = volume * sfxGain
        player.play()
        pool.append(player)
        pools[file] = pool
    }

    /// The sound of a battle effect: each fighting guest has its own voice, each monster its own bite.
    static func effect(_ effect: PartyBattle.Effect, foe: EnemyKind?) {
        switch effect.kind {
        case .bite:
            switch foe {
            case .imp: play("bite_imp", volume: 0.8)
            case .moth: play("bite_moth", volume: 0.8)
            default: play("bite_slime", volume: 0.8)
            }
        case .heal:
            play(effect.guest == .bathkeeper ? "spring" : "herb", volume: 0.7)
        case .soup:
            play("soup")
        case .frost:
            play("tick", volume: 0.8)
        case .slash, .fire, .bolt, .hex, .shove:
            switch effect.guest {
            case .giant: play("giant")
            case .dragon: play("dragon", volume: 0.9)
            case .hunt: play("hunt", volume: 0.8)
            case .courier: play("courier", volume: 0.7)
            case .swordsman: play("sword", volume: 0.8)
            case .witch: play("witch", volume: 0.6)
            case .ferryman: play("ferry")
            default: play("sword", volume: 0.6)
            }
        }
    }

    /// Fighters with their own attack, hit and skill sounds (`sfx_atk_<id>`, `sfx_hit_<id>`, `sfx_skill_<id>`).
    static let voices: Set<String> = ["innkeeper", "hunter", "tailor", "witch", "clockmaker", "bard", "cook", "swordsman", "librarian",
                                      "potter", "courier", "ferryman", "giant", "bathkeeper", "guide", "rabbit", "dragon"]

    /// Hit sound of an ally: its own voice, or the shared one.
    static func hurtSound(_ id: String) {
        if voices.contains(id) { play("hit_" + id, volume: 0.45) } else { play("hit_ally", volume: 0.35) }
    }

    /// The sound of a character's special move.
    static func skillSound(_ id: String) {
        if voices.contains(id) { play("skill_" + id, volume: 0.75) }
    }

    /// Attack voice of a battle unit by id: guests keep their own sound, monsters are grouped by family.
    static func strikeSound(_ id: String, base: String, ally: Bool) {
        if ally {
            if voices.contains(id) { play("atk_" + id, volume: 0.7); return }
            switch base {
            case "giant": play("giant", volume: 0.8)
            case "dragon": play("dragon", volume: 0.8)
            case "hunter": play("hunt", volume: 0.7)
            case "courier": play("courier", volume: 0.6)
            case "witch": play("witch", volume: 0.5)
            case "ferryman": play("ferry", volume: 0.7)
            case "bathkeeper", "cook", "potter", "tailor": play("sword", volume: 0.4)
            default: play("sword", volume: 0.5)
            }
            return
        }
        let families: [(String, String)] = [
            ("skeleton", "foe_bone"), ("zombie", "foe_bone"), ("knight", "foe_bone"), ("ghost", "foe_ghost"),
            ("ant", "foe_insect"), ("queen", "foe_insect"), ("bat", "foe_insect"), ("moth", "foe_insect"),
            ("wolf", "foe_beast"), ("mushroom", "foe_spore"), ("orc", "foe_club"), ("nol", "foe_club"),
            ("gear", "foe_gear"), ("clock", "foe_gear"), ("dragon", "foe_fire"),
            ("shade", "foe_abyss"), ("tentacle", "foe_abyss"), ("eyeball", "foe_abyss"), ("abyss", "foe_abyss"), ("dawn", "foe_abyss"),
        ]
        let key = families.first { id.contains($0.0) || base.contains($0.0) }?.1
        play(key ?? "bite_slime", volume: 0.5)
    }

    /// Switches the background music, fading between tracks.
    static func music(_ next: Track) {
        let file = file(for: next)
        guard file != playingFile || musicPlayer?.isPlaying != true else { return }
        track = next
        playingFile = file
        guard musicOn else {
            stopMusic()
            return
        }
        _ = session
        stopMusic()
        guard let url = url(file), let player = try? AVAudioPlayer(contentsOf: url) else { return }
        player.numberOfLoops = -1
        player.volume = 0
        player.play()
        player.setVolume(musicVolume, fadeDuration: 1.0)
        musicPlayer = player
    }

    /// Call when the app becomes active again: a call or Siri can leave the player paused.
    static func resumeMusic() {
        guard musicOn, let track else { return }
        if musicPlayer?.isPlaying != true { music(track) }
    }

    /// Call after the music setting changes.
    static func refreshMusic() {
        if musicOn, let track {
            self.track = nil
            playingFile = nil
            music(track)
        } else {
            stopMusic()
        }
    }

    private static func stopMusic() {
        guard let old = musicPlayer else { return }
        musicPlayer = nil
        old.setVolume(0, fadeDuration: 0.6)
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.7) { old.stop() }
    }
}

/// Vibration. One switch (`inn.haptic`), throttled so a crowded fight stays a patter, not a buzz.
enum InnHaptic {
    static let key = "inn.haptic"
    static var on: Bool { UserDefaults.standard.object(forKey: key) as? Bool ?? true }

    enum Kind { case tick, hitFoe, hitAlly, elite, boss, phase, win, lose, select }

    private static var last: [String: TimeInterval] = [:]
    private static let light = UIImpactFeedbackGenerator(style: .light)
    private static let medium = UIImpactFeedbackGenerator(style: .medium)
    private static let heavy = UIImpactFeedbackGenerator(style: .heavy)
    private static let rigid = UIImpactFeedbackGenerator(style: .rigid)
    private static let soft = UIImpactFeedbackGenerator(style: .soft)
    private static let notice = UINotificationFeedbackGenerator()
    private static let picker = UISelectionFeedbackGenerator()

    static func fire(_ kind: Kind) {
        guard on else { return }
        let gap: TimeInterval
        switch kind {
        case .hitFoe: gap = 0.16
        case .hitAlly: gap = 0.12
        case .tick, .select: gap = 0.05
        default: gap = 0.3
        }
        let now = ProcessInfo.processInfo.systemUptime
        let name = "\(kind)"
        if let before = last[name], now - before < gap { return }
        last[name] = now
        switch kind {
        case .hitFoe: soft.impactOccurred(intensity: 0.5)
        case .hitAlly: light.impactOccurred(intensity: 0.8)
        case .tick: light.impactOccurred(intensity: 0.5)
        case .elite: medium.impactOccurred()
        case .boss: heavy.impactOccurred(); DispatchQueue.main.asyncAfter(deadline: .now() + 0.18) { rigid.impactOccurred() }
        case .phase: rigid.impactOccurred(intensity: 1)
        case .win: notice.notificationOccurred(.success)
        case .lose: notice.notificationOccurred(.error)
        case .select: picker.selectionChanged()
        }
    }
}
