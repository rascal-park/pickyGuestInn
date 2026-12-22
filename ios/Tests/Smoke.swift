import Foundation

@main
enum Smoke {
    static func main() { checkDraftProbe() }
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
