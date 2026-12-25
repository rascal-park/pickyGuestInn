import Foundation

@main
enum Smoke {
    static func main() { checkDraftProbe(); checkBossMoves(); checkTutorialFlow() }
}

// MARK: - Boss moves (docs/game/08 §2, §4)
func checkBossMoves() {
    let bosses = ["skeleton_captain", "ant_queen", "wolf_alpha", "mushroom_lord", "orc_chief", "nol_captain", "clock_keeper", "dragon_king", "abyss_being", "frost_stag", "puppet_master", "blank_archivist", "empty_butler", "dawn_guardian"]
    for b in bosses {
        for p2 in [false, true] {
            guard let every = BossMove.every(b, phase2: p2) else { preconditionFailure(b + " has no timer") }
            for n in 1...2 {
                let turn = BossMove.turn(b, phase2: p2, n: n)
                precondition(!turn.isEmpty, b + " has an empty turn")
                precondition(turn.reduce(0) { $0 + $1.lead + 0.3 } < every, b + " warns longer than its interval")
                precondition(turn[0].lead == BossMove.lead(b, phase2: p2, n: n), b + " starts with another warning length")
                for m in turn {
                    precondition(m.lead == BossMove.normal || m.lead == BossMove.heavy, m.name + " lead")
                    precondition((m.mult > 0) == (m.mark == .hit) && m.minion.isEmpty == (m.mark != .spawn), m.name + " mark does not fit what it does")
                }
            }
        }
        precondition(BossMove.phaseNote(b) != "분노" && !BossMove.doorHint(b).hasPrefix("이 구역"), b + " has no text")
    }
    precondition(BossMove.every("slime_king", phase2: true) == nil && BossMove.slam.mult == 0.9, "slam belongs to the slime king and has no timer")
    precondition(BossMove.turn("orc_chief", phase2: false, n: 1)[0].canBeTaunted && !BossMove.turn("clock_keeper", phase2: false, n: 1)[0].canBeTaunted
                 && !BossMove.turn("dawn_guardian", phase2: true, n: 1)[0].canBeTaunted && !BossMove.turn("mushroom_lord", phase2: false, n: 1)[0].canBeTaunted, "taunt rule")
    // docs/game/24 §6: the 문지기 of zones 1-3 and 새벽 문 수호자. Every key has words, no line is too long, and the lie is about 새벽 (no 아침 comes).
    for z in 1...3 { precondition(BossMove.gateLines[z]?["open"]?.isEmpty == false && BossMove.gateLines[z]?["fall"]?.first?.who == "@boss", "zone \(z) gatekeeper words") }
    let spoken = BossMove.gateLines.values.flatMap { $0.values.joined() } + BossMove.dawnLines.values.joined()
    precondition(spoken.allSatisfy { $0.text.count <= 50 && !$0.text.contains("퇴실") && !$0.text.contains("아침이 옵") && !$0.text.contains("아침이 오면") }, "boss words break the length or dawn rule")
    precondition(["open", "summon", "seal", "haste", "fall"].allSatisfy { BossMove.dawnLines[$0] != nil }, "새벽 문 수호자 lost a key the fight calls")
    print("Boss move checks passed: 14 timers, warnings shorter than intervals, marks fit the moves, taunt rule.")
}

// MARK: - DraftBox / AppliedLog / UIProbe (옛 docs/30 C-25, C-26(git cc11251))
func checkDraftProbe() {
    var box = DraftBox(["a", "b"])
    box.edit { $0.append("c") }
    precondition(box.committed == ["a", "b"] && box.shown == ["a", "b", "c"] && box.isDirty, "draft must not touch committed")
    box.cancel()
    precondition(box.committed == ["a", "b"] && !box.isEditing, "cancel must keep committed")
    box.edit { $0.append("c") }
    precondition(box.commit() && box.committed == ["a", "b", "c"], "commit applies the draft")
    precondition(!box.commit() && box.committed == ["a", "b", "c"], "second commit changes nothing")
    box.edit { _ in }
    precondition(!box.isDirty && !box.commit(), "no-op edit is not a change")

    let log = AppliedLog(); var gold = 0
    precondition(log.applyOnce("tx1") { gold += 10 } && !log.applyOnce("tx1") { gold += 10 } && gold == 10, "transaction applied twice")

    var t = 0.0; let p = UIProbe { t }
    p.start(screen: "shop", task: "buy"); p.tap(); t = 2; p.tap(revealsHiddenInfo: true); p.cancel(); p.finish()
    precondition(p.results.count == 1 && p.results[0].taps == 2 && p.results[0].hiddenInfoTaps == 1 && p.results[0].seconds == 2, "probe numbers")
    print("Draft/probe checks passed: cancel keeps committed; commit once; transactionId applied once; probe counts taps.")
}

// MARK: - First-play tutorial steps (docs/game/22 §5)
final class MemoryTutorialStore: TutorialStore {
    var box: [String: Data] = [:]
    func data(forKey key: String) -> Data? { box[key] }
    func set(_ data: Data?, forKey key: String) { box[key] = data }
}

func checkTutorialFlow() {
    let store = MemoryTutorialStore()
    var flow = TutorialFlow(store: store)
    precondition(flow.current == .pickGuests && !flow.finished, "tutorial starts at the first step")
    precondition(!flow.complete(.placement), "a later step cannot jump ahead")
    for s in TutorialStep.allCases {      // docs/game/24 §3: one sentence, short enough for one bubble line pair
        precondition(!s.line.isEmpty && s.line.count <= 45 && s.line.filter({ $0 == "." }).count <= 1, "\(s) line breaks the one-sentence rule")
    }
    precondition(TutorialStep.allCases.filter(\.needsAck) == [.autoBattle, .settlement, .readHud], "only read-only steps wait for 알겠어요")
    precondition(FirstTip.allCases.allSatisfy { !$0.title.isEmpty && $0.text.count <= 60 }, "a first tip is empty or too long")
    precondition(flow.complete(.pickGuests) && flow.current == .placement, "finishing the current step moves on")
    precondition(!flow.complete(.pickGuests), "a step counts once")
    flow = TutorialFlow(store: store)
    precondition(flow.current == .placement, "progress survives a restart")
    for step in TutorialStep.allCases.dropFirst() { precondition(flow.complete(step), "\(step) completes in order") }
    precondition(flow.finished && flow.current == nil, "all steps done ends the tutorial")
    flow.replay()
    precondition(TutorialFlow(store: store).current == .pickGuests, "replay starts over and is saved")
    flow.skipAll()
    let skipped = TutorialFlow(store: store)
    precondition(skipped.finished && skipped.isDone(.shop) && !skipped.shouldTeach(.pickGuests), "skip ends everything and is saved")
    store.box[TutorialFlow.key] = Data("{\"version\":99,\"done\":[],\"skipped\":true}".utf8)
    precondition(TutorialFlow(store: store).current == .pickGuests, "an unknown save version starts over")
    let empty = MemoryTutorialStore(); let s2 = TutorialFlow(store: empty, sandbox: true); s2.complete(.pickGuests)
    precondition(empty.box.isEmpty, "test runs write nothing")
    precondition(TutorialStep.allCases.map(\.night) == TutorialStep.allCases.map(\.night).sorted(), "steps are in night order")
    let g = TutorialFlow(store: MemoryTutorialStore())
    precondition(g.guardsNight(1, level: 0) && !g.guardsNight(2, level: 0) && !g.guardsNight(1, level: 1), "only 1밤 on the base difficulty is guarded")
    g.enabled = false
    precondition(g.finished && !g.guardsNight(1, level: 0), "switching the tutorial off ends it and the guard")
    g.enabled = true
    precondition(g.current == .pickGuests && g.guardsNight(1, level: 0), "switching it on again starts over")
    // first tips (docs/game/22 §3): once each, saved, off with the tutorial, back with replay
    let ts = MemoryTutorialStore(); let t = TutorialFlow(store: ts)
    precondition(t.shouldTip(.doors) && t.tipShown(.doors) && !t.tipShown(.doors), "a first tip shows once")
    precondition(!TutorialFlow(store: ts).shouldTip(.doors) && TutorialFlow(store: ts).shouldTip(.curse), "shown tips survive a restart")
    t.skipAll(); precondition(!t.shouldTip(.curse), "안내 끄기 turns the tips off")
    t.replay(); precondition(TutorialFlow(store: ts).shouldTip(.doors), "replay brings the tips back")
    let tsb = MemoryTutorialStore(); TutorialFlow(store: tsb, sandbox: true).tipShown(.wish)
    precondition(tsb.box.isEmpty, "test runs keep no tips")
    print("tutorial flow ok")
}
