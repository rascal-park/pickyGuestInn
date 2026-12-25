import SwiftUI

/// Who says what, and when. The lines are in TalkLines; the situation picks the row, and a line that was heard lately waits its turn.
enum InnTalk {
    struct Line { let who: String, text: String }

    /// guest id -> situation -> lines
    static let book: [String: [String: [String]]] = {
        var out: [String: [String: [String]]] = [:], id = ""
        for raw in TalkLines.text.split(whereSeparator: \.isNewline) {
            let row = raw.trimmingCharacters(in: .whitespaces)
            if row.hasPrefix("# ") { id = String(row.dropFirst(2)); continue }
            guard let cut = row.range(of: ": ") else { continue }
            out[id, default: [:]][String(row[..<cut.lowerBound])] = row[cut.upperBound...].components(separatedBy: " | ")
        }
        return out
    }()

    // MARK: memory. The last lines heard, oldest first, kept between journeys.
    private static let recentKey = "inn.talk.recent", recentMax = 700
    private static var recent: [String] = UserDefaults.standard.stringArray(forKey: recentKey) ?? []

    /// A line of this situation that has not been heard lately; when all of them have, the one heard longest ago.
    static func pick(_ who: String, _ key: String) -> Line? {
        guard let lines = book[who]?[key], !lines.isEmpty else { return nil }
        let tags = lines.indices.map { "\(who).\(key).\($0)" }
        let fresh = tags.indices.filter { !recent.contains(tags[$0]) }
        let i = fresh.randomElement() ?? tags.indices.min { (recent.firstIndex(of: tags[$0]) ?? 0) < (recent.firstIndex(of: tags[$1]) ?? 0) } ?? 0
        recent.removeAll { $0 == tags[i] }
        recent.append(tags[i])
        if recent.count > recentMax { recent.removeFirst(recent.count - recentMax) }
        if !TestMode.on { UserDefaults.standard.set(recent, forKey: recentKey) }
        return Line(who: who, text: lines[i])
    }

    /// The boss night that ended the last lost journey: winning there is worth a word.
    private static let lostKey = "inn.talk.lostTo"
    static var lostTo: String? {
        get { UserDefaults.standard.string(forKey: lostKey) }
        set { if !TestMode.on { UserDefaults.standard.set(newValue, forKey: lostKey) } }
    }

    /// Finished journeys with this guest before the current one.
    static func together(_ id: String) -> Int {
        let meta = MetaProgress.load()
        return id == "innkeeper" ? meta.journeys : (meta.joins[id] ?? 0)
    }
    static func greeting(_ id: String) -> Line? {
        let n = together(id)
        return pick(id, n == 0 ? "join" : (n < 6 ? "join.again" : "join.old"))
    }
}

extension JourneyState {
    /// The boss of this night, nil on ordinary nights.
    var bossTonight: String? {
        night == 1 ? "slime_king" : Self.isBossNight(night) ? AreaData.bossId(for: door?.bossOf ?? door?.kind ?? .graveyard) : nil
    }

    /// Somebody of the party, not the one who spoke last.
    private func speaker() -> String {
        let id = ids.filter { $0 != lastSpeaker }.randomElement() ?? "innkeeper"
        lastSpeaker = id
        return id
    }

    /// After a won night: what just happened to the speaker comes first.
    func nightTalk() -> InnTalk.Line? {
        let who = speaker()
        guard let me = party.first(where: { $0.id == who }) else { return nil }
        if me.hpFrac <= 0 { return InnTalk.pick(who, "night.self") }
        if revenge { return InnTalk.pick(who, "night.revenge") }
        if who == "innkeeper", let b = bossTonight, let t = InnVoice.bossDown[b], Bool.random() { return InnTalk.Line(who: who, text: t) }
        var now: [String] = []
        if party.contains(where: { $0.hpFrac <= 0 }) { now = ["night.down"] }
        else {
            let low = party.map(\.hpFrac).min() ?? 1
            if low < 0.3 { now.append("night.close") } else if low >= 0.7 { now.append("night.easy") }
            if bossTonight != nil { now.append("night.boss") }
            // 문지기 nights (5, 10, 14): the clue of the zone (docs/game/13 §3, docs/game/24 §6). Twice the weight of the other rows.
            if Self.roomBossNights.contains(night) { now += Array(repeating: "night.boss.z\(Self.zone(of: night))", count: 2) }
            if lastKiller == who { now.append("night.kill") }
            if me.grown { now.append("night.grown") }
            if InnTalk.together(who) >= 6 { now.append("night.old") }
        }
        let special = Double.random(in: 0..<1) < 0.7 ? now.randomElement() : nil
        return InnTalk.pick(who, special ?? "night")
    }

    /// In front of the doors: about one of the doors on the screen, or about choosing.
    func doorTalk() -> InnTalk.Line? {
        let who = speaker()
        if doors.contains(where: { $0.kind == .dawn }), InnTalk.book[who]?["door.dawn"] != nil { return InnTalk.pick(who, "door.dawn") }
        if doors.contains(where: { $0.kind == .guardian || $0.kind == .dawn }) { return InnTalk.pick(who, "door.boss") }
        let about = doors.map { $0.elite != nil ? "door.red" : "door." + $0.kind.rawValue }.filter { InnTalk.book[who]?[$0] != nil }
        let special = Double.random(in: 0..<1) < 0.65 ? about.randomElement() : nil
        return InnTalk.pick(who, special ?? "door")
    }

    /// The last screen: everyone after a clear, two of them after a defeat, nobody when the journey was given up.
    func endTalk() -> [InnTalk.Line] {
        switch endKind {
        case .cleared:
            let first = Self.clearCount <= 1
            return ids.compactMap { id in first ? InnVoice.morning[id].map { InnTalk.Line(who: id, text: $0) } : InnTalk.pick(id, "clear") }
        case .defeated:
            return ids.shuffled().prefix(2).enumerated().compactMap { i, id in InnTalk.pick(id, i == 0 && endNight >= 9 ? "lost.near" : "lost") }
        case .forfeited:
            return []
        }
    }
}

/// One spoken line: the name in brass, then the words. Chosen once, when it appears.
struct TalkLine: View {
    var size: CGFloat = 13
    let make: () -> InnTalk.Line?
    @State private var said: InnTalk.Line?
    var body: some View {
        ZStack {
            Color.clear.frame(height: 1)        // something to appear even before the line is chosen
            if let said {
                (Text(innDisplayName(said.who) + "  ").font(InnFont.ui(size - 1, bold: true)).foregroundColor(Color(red: 0.96, green: 0.81, blue: 0.51))
                    + Text("“\(said.text)”").font(InnFont.ui(size)))
                    .foregroundColor(Color(red: 0.96, green: 0.91, blue: 0.84)).lineLimit(2).minimumScaleFactor(0.75).multilineTextAlignment(.center)
            }
        }
        .onAppear { if said == nil { said = make() } }
    }
}
