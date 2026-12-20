import AVFoundation
import Foundation

/// Music and sound effects. Files are `Art/sfx_*.wav` and `Art/bgm_*.wav`, made by tools/audio/make_audio.js.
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
    static var effectsOn: Bool { UserDefaults.standard.object(forKey: effectsKey) as? Bool ?? true }

    private static let musicVolume: Float = 0.5
    private static var pools: [String: [AVAudioPlayer]] = [:]
    private static var lastPlayed: [String: TimeInterval] = [:]
    private static var musicPlayer: AVAudioPlayer?
    private static var track: Track?

    private static let session: Void = {
        try? AVAudioSession.sharedInstance().setCategory(.ambient, mode: .default)
        try? AVAudioSession.sharedInstance().setActive(true)
    }()

    private static func url(_ name: String) -> URL? {
        Bundle.main.url(forResource: name, withExtension: "wav", subdirectory: "Art")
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
            idle.volume = volume
            idle.currentTime = 0
            idle.play()
            return
        }
        guard pool.count < 4, let url = url(file), let player = try? AVAudioPlayer(contentsOf: url) else { return }
        player.volume = volume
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

    /// Switches the background music, fading between tracks.
    static func music(_ next: Track) {
        guard next != track || musicPlayer?.isPlaying != true else { return }
        track = next
        guard musicOn else {
            stopMusic()
            return
        }
        _ = session
        stopMusic()
        guard let url = url(next.rawValue), let player = try? AVAudioPlayer(contentsOf: url) else { return }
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
