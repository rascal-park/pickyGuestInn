import Foundation

@main
enum Smoke {
    static func main() { checkDraftProbe(); checkBossMoves() }
}

// MARK: - Boss moves (docs/38 §2, §4)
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
    print("Boss move checks passed: 14 timers, warnings shorter than intervals, marks fit the moves, taunt rule.")
}

// MARK: - DraftBox / AppliedLog / UIProbe (docs/30 C-25, C-26)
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
