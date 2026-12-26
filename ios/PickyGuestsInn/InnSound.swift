import AVFoundation
import Foundation
import UIKit

/// Music and sound effects. Files are `Art/sfx_*.wav` and `Art/bgm_*.m4a` (AAC), made by the scripts in tools/audio (songs: make_score.js, the title: make_music.js).
/// Plays alongside other apps and stays quiet when the ring switch is on silent.
enum InnSound {
    enum Track: String {
        case title = "bgm_title"
        case camp = "bgm_camp"
        case battle = "bgm_battle"
        case shop = "bgm_shop"
        case event = "bgm_event"
        case clear = "bgm_clear"
        case fail = "bgm_fail"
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
    #if INN_TEST
    static let logging = ProcessInfo.processInfo.arguments.contains("-soundlog")       // one line per sound
    #endif
    private static var lastPlayed: [String: TimeInterval] = [:]
    private static var musicPlayer: AVAudioPlayer?
    private static var track: Track?
    private static var playingFile: String?
    /// Battle area (AreaData id) and whether a 문지기 stands tonight (nights 5, 10, 14). Set when a fight starts; one fight keeps one song from beginning to end.
    static var area = "first", gate = false

    /// File for a track: the title song follows the title picture, every room has one song, the three 문지기 nights share one.
    private static func file(for track: Track) -> String {
        switch track {
        case .title: return TitlePicture.current.song
        case .battle:
            if gate { return "bgm_boss" }
            let own = "bgm_room_" + (area == "first" ? "slime" : area)
            return url(own) != nil ? own : "bgm_room_slime"
        default: return track.rawValue
        }
    }

    private static let session: Void = {
        try? AVAudioSession.sharedInstance().setCategory(.ambient, mode: .default)
        try? AVAudioSession.sharedInstance().setActive(true)
    }()

    static func openSession() { _ = session }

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
        #if INN_TEST
        if logging { print("[sound] play " + file) }
        #endif
        var pool = pools[file] ?? []
        if let idle = pool.first(where: { !$0.isPlaying }) {
            idle.volume = volume * sfxGain
            idle.currentTime = 0
            idle.play()
            return
        }
        guard pool.count < 4 else { return }
        guard let url = url(file), let player = try? AVAudioPlayer(contentsOf: url) else {
            #if INN_TEST
            print("[sound] missing \(file)")
            #endif
            return
        }
        player.volume = volume * sfxGain
        player.play()
        pool.append(player)
        pools[file] = pool
    }

    /// The music steps back for a moment while a skill lands.
    static func dip(_ time: TimeInterval) {
        guard let player = musicPlayer else { return }
        player.setVolume(musicVolume * 0.6, fadeDuration: 0.05)
        dips += 1
        let mine = dips
        DispatchQueue.main.asyncAfter(deadline: .now() + time) { if dips == mine, musicPlayer === player { player.setVolume(musicVolume, fadeDuration: 0.2) } }
    }
    private static var dips = 0

    /// Switches the background music, fading between tracks.
    static func music(_ next: Track) {
        song = nil
        if next != .battle { DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) { if track != .battle { FightSound.rest() } } }
        let file = file(for: next)
        guard file != playingFile || musicPlayer?.isPlaying != true else { return }
        track = next
        start(file)
    }

    /// A song picked in the observation diary. nil goes back to the title song; so does any call of `music`.
    private static var song: String?
    static func listen(_ file: String?) {
        guard let file else { music(.title); return }
        song = file
        start(file)
    }

    private static func start(_ file: String) {
        playingFile = file
        #if INN_TEST
        print("[music] " + file)
        #endif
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
        guard musicOn, let track, musicPlayer?.isPlaying != true else { return }
        if let song { start(song) } else { music(track) }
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

/// The fight's own mixer (docs/art/04_SOUND_PLAN.md): four guests and a pack of monsters share a few voices, so the blows that matter stay clear.
/// Same rules as art-src/sound-preview/mixer.js. Files: `sfx_<swing|land|cast|burst|ouch>_<guest>`, `sfx_<bite|down>_<monster>`, all 44.1 kHz mono.
enum FightSound {
    enum Kind: String {
        case swing, down, bite, ouch, land, cast, burst
        /// Who gives way to whom.
        var rank: Int { switch self { case .swing: return 0; case .down, .bite, .ouch: return 1; case .land: return 2; case .cast: return 3; case .burst: return 4 } }
        var gain: Float { switch self { case .swing: return 0.34; case .down, .bite: return 0.42; case .ouch: return 0.28; case .land: return 0.72; case .cast: return 0.6; case .burst: return 0.95 } }
    }

    private static let most = 5, step = 0.05, wait = 0.1, same = 0.22, hushTime = 0.45, hushTo: Float = 0.35
    /// Every monster attack lands this far into its file.
    static let biteHit: TimeInterval = 0.18
    /// Bosses enter and strike with a voice of their own; they fall with the family's, slower and deeper.
    private static let kin = ["slime_king": "slime_warrior", "skeleton_captain": "skeleton", "ant_queen": "ant_soldier", "wolf_alpha": "wolf", "mushroom_lord": "mushroom",
                              "orc_chief": "orc_warrior", "nol_captain": "nol_soldier", "clock_keeper": "gear_knight", "dragon_king": "dragon_black",
                              "abyss_being": "tentacle", "dawn_guardian": "shade",
                              "frost_stag": "dragon_black", "puppet_master": "gear_knight", "blank_archivist": "ghost", "empty_butler": "zombie"]

    private final class Channel {
        let player = AVAudioPlayerNode(), pitch = AVAudioUnitVarispeed()
        var rank = 0, start: TimeInterval = 0, end: TimeInterval = 0, gain: Float = 0, use = 0, five = false
    }
    private static let format = AVAudioFormat(standardFormatWithSampleRate: 44100, channels: 1)!
    private static let engine = AVAudioEngine()
    private static let channels: [Channel] = (0..<8).map { _ in
        let c = Channel()
        engine.attach(c.player); engine.attach(c.pitch)
        engine.connect(c.player, to: c.pitch, format: format); engine.connect(c.pitch, to: engine.mainMixerNode, format: format)
        return c
    }
    private static var buffers: [String: AVAudioPCMBuffer] = [:]
    private static var last: [String: TimeInterval] = [:]
    private static var stageTo: Float = 0.35, stage: TimeInterval = 0                    // until then a synergy of five has the floor
    private static var front: TimeInterval = 0, hush: TimeInterval = 0, boom: TimeInterval = 0
    #if INN_TEST
    private static var asked: [String: Int] = [:], heard: [String: Int] = [:], missing: Set<String> = [], peak = 0
    /// One line per fight: how many sounds were asked for, how many were let through.
    static func report() {
        print("[sound] " + asked.keys.sorted().map { "\($0) \(heard[$0] ?? 0)/\(asked[$0] ?? 0)" }.joined(separator: ", ") + " · most at once \(peak) · missing \(missing.sorted())")
        asked = [:]; heard = [:]; peak = 0
    }
    #endif

    private static func load(_ file: String) -> AVAudioPCMBuffer? {
        guard let url = Bundle.main.url(forResource: file, withExtension: "wav", subdirectory: "Art"), let f = try? AVAudioFile(forReading: url),
              f.processingFormat == format, let b = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: AVAudioFrameCount(f.length)), (try? f.read(into: b)) != nil else { return nil }
        return b
    }

    /// Reads the sounds of a fight ahead of time, away from the main thread.
    static func prepare(guests: [String], foes: [String], five: String? = nil) {
        guard InnSound.effectsOn else { return }
        var names: [String] = []
        for g in guests {
            names += ["swing", "land", "cast", "burst"].map { "sfx_\($0)_\(g)" }
            names.append("sfx_ouch_" + (g.hasPrefix("innkeeper") ? "innkeeper" : g))
        }
        if let five { names += ["sfx_cast_five_" + five, "sfx_burst_five_" + five] }      // a synergy of five has a voice of its own
        for f in foes { names += ["sfx_bite_" + f, "sfx_down_" + (kin[f] ?? f)] }
        let need = Set(names).filter { buffers[$0] == nil }
        DispatchQueue.global(qos: .userInitiated).async {
            let ready = need.compactMap { n in load(n).map { (n, $0) } }
            DispatchQueue.main.async { for (n, b) in ready { buffers[n] = b }; _ = wake() }
        }
    }

    private static func wake() -> Bool {
        if engine.isRunning { return true }
        InnSound.openSession()
        _ = channels
        engine.prepare()
        try? engine.start()
        return engine.isRunning
    }

    private static var quiet: TimeInterval = 0
    /// Small signs of the fight: a ward, a heal, a dodge. They come at most once per `gap`, and stay out when the fight is loud.
    /// `major` ones (a wish, a boss, a synergy) are always heard and keep the small ones away for a moment.
    static func cue(_ name: String, volume: Float, gap: TimeInterval = 0.5, major: Bool = false) {
        let now = ProcessInfo.processInfo.systemUptime
        if let l = last[name], now - l < gap { return }
        if !major, now < quiet || channels.filter({ $0.start <= now && $0.end > now }).count >= 4 { return }
        last[name] = now
        if major { quiet = now + 0.5 }
        #if INN_TEST
        if InnSound.logging { print(String(format: "[sound] %.3f cue %@", now, name)) }
        #endif
        InnSound.play(name, volume: volume * (now < stage ? stageTo : now < hush && !major ? 0.5 : 1))
    }

    /// Outside a fight nothing runs.
    static func rest() { if engine.isRunning { channels.forEach { $0.player.stop(); $0.end = 0 }; engine.pause() } }

    /// `lead`: seconds until the blow, for sounds that build up to one; a long build-up starts part of the way in.
    /// `level`: quieter than usual, for something heard again and again.
    /// `rate`: speed and pitch, on top of the small change every blow gets.
    static func play(_ kind: Kind, _ id: String, lead: TimeInterval? = nil, rate: Float = 1, file name: Kind? = nil, level: Float = 1) {
        guard InnSound.effectsOn, InnSound.sfxGain > 0 else { return }
        let boss = kin[id], relative = kind == .down ? boss : nil, file = "sfx_\((name ?? kind).rawValue)_\(relative ?? id)"
        #if INN_TEST
        asked[kind.rawValue, default: 0] += 1
        #endif
        guard let whole = buffers[file] ?? load(file) else {
            #if INN_TEST
            missing.insert(file)
            #endif
            return
        }
        buffers[file] = whole
        let now = ProcessInfo.processInfo.systemUptime, foe = kind == .bite || kind == .down, big = kind.rank >= 3
        var t = now, gain = kind.gain * level * (kind == .bite && boss != nil ? 1.4 : 1)
        let busy = channels.filter { $0.start <= t && $0.end > t }
        if kind.rank == 1, let l = last[file], now - l < same { return }                    // one pack, one voice
        if kind == .swing, busy.count >= 3 || now < hush { return }                         // the hit matters, not the swing
        if !big { t = max(t, front + step); if t - now > wait { return } }                  // hits line up one behind the other
        if busy.count >= most {
            guard let weak = busy.filter({ $0.rank < kind.rank }).min(by: { ($0.rank, $0.start) < ($1.rank, $1.start) }) else { return }
            fade(weak, to: 0); weak.end = t
        }
        if !big, busy.count >= 3 { gain *= 0.78 }
        if !big, now < hush { gain *= hushTo + (kind == .land ? 0.2 : 0) }
        let five = id.hasPrefix("five_")
        if five {                                                                              // its character must come through: everybody else steps back for as long as the picture stands
            stage = now + (kind == .cast ? max(0.6, (lead ?? 0) + 0.05) : 1.1); stageTo = kind == .cast && id == "five_step" ? 0.12 : 0.35      // the hush of 멈춘 밤 is part of it
            for c in busy where c.end > now && !c.five { fade(c, to: 0.25) }
        } else if now < stage { gain *= big ? stageTo : min(0.5, stageTo * 1.4) }
        if kind == .burst {
            if now - boom < 0.35, !five { gain *= 0.7 }
            boom = now; hush = now + hushTime
            for c in busy where c.rank < 3 && c.end > now { fade(c, to: hushTo) }
            InnSound.dip(hushTime)
        }
        guard wake(), let c = channels.min(by: { $0.end < $1.end }) else { return }
        // Start inside the file when there is less time than the build-up takes.
        let length = Double(whole.frameLength) / 44100, top = kind == .bite ? biteHit : length * 0.88
        let skip = lead.map { max(0, top - max(0, $0)) } ?? 0
        guard let sound = skip > 0.004 ? tail(of: whole, from: skip) : whole else { return }
        let speed = rate * (relative == nil ? 1 : 0.8) * (big ? 1 : Float.random(in: 0.94...1.06))
        last[file] = t; if !big { front = t }
        c.rank = kind.rank; c.five = five; c.start = t; c.end = t + (length - skip) / Double(speed) * 0.7; c.gain = min(1, gain * InnSound.sfxGain * 1.4); c.use += 1
        #if INN_TEST
        heard[kind.rawValue, default: 0] += 1; peak = max(peak, channels.filter { $0.start <= t && $0.end > t }.count)
        if InnSound.logging { print(String(format: "[sound] %.3f %@ skip %.2f length %.2f", t, file, skip, length)) }
        #endif
        let use = c.use
        let begin = {
            guard c.use == use, engine.isRunning else { return }
            c.player.volume = c.gain; c.player.pan = five ? 0 : foe ? 0.3 : -0.25; c.pitch.rate = speed
            c.player.scheduleBuffer(sound, at: nil, options: .interrupts)
            c.player.play()
        }
        if t - now < 0.004 { begin() } else { DispatchQueue.main.asyncAfter(deadline: .now() + (t - now), execute: begin) }
    }

    private static func tail(of b: AVAudioPCMBuffer, from skip: TimeInterval) -> AVAudioPCMBuffer? {
        let from = Int(skip * 44100), n = Int(b.frameLength) - from
        guard n > 200, let part = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: AVAudioFrameCount(n)), let src = b.floatChannelData?[0], let dst = part.floatChannelData?[0] else { return nil }
        part.frameLength = AVAudioFrameCount(n)
        for i in 0..<n { dst[i] = src[from + i] * min(1, Float(i) / 130) }          // 3 ms fade in: no click
        return part
    }

    /// Four short steps: no click.
    private static func fade(_ c: Channel, to level: Float) {
        let use = c.use, from = c.player.volume, to = c.gain * level
        for i in 1...4 {
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.012 * Double(i)) { if c.use == use { c.player.volume = from + (to - from) * Float(i) / 4 } }
        }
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
