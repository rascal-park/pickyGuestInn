import Foundation

@main
enum Smoke {
    static func main() {
        checkDraftProbe()
        let nodes = InnBoard.slots
        precondition(nodes.count == 12)
        let a1 = nodes.first(where: { $0.id == "A1" })!
        let b1 = nodes.first(where: { $0.id == "B1" })!
        let c3 = nodes.first(where: { $0.id == "C3" })!
        let d3 = nodes.first(where: { $0.id == "D3" })!
        precondition(NightRules(dragon: c3, giant: c3) == nil)
        var intended = NightRules(dragon: c3, giant: d3)!
        var interior = NightRules(dragon: a1, giant: b1)!
        for _ in 0..<3600 {
            intended.step(1.0 / 60)
            interior.step(1.0 / 60)
        }
        precondition(intended.state == .won && intended.killed == 7 && intended.health == 4)
        precondition(interior.state == .lost && interior.health == 0)
        var road = TrainingRules(plan: .arrangement(besideDragon: false))
        var adjacent = TrainingRules(plan: .arrangement(besideDragon: true))
        for _ in 0..<3600 {
            road.step(1.0 / 60)
            adjacent.step(1.0 / 60)
        }
        precondition(road.done && adjacent.done && road.revealed > 0 && road.bolts > 0 && road.breaths > 0)
        precondition(adjacent.breaths == 0 && adjacent.bolts > 0)
        print("Native rules passed: 12 slots; correct placement wins; interior placement loses; guide reveals enemies and suppresses only adjacent dragon.")
        checkRun()
    }


    /// Runs a battle to the end, continuing through wave breaks without changing the line.
    static func play(_ battle: inout PartyBattle) {
        for _ in 0..<(60 * 300) {
            if battle.state == .between { battle.continueWave() }
            guard battle.state == .fighting else { break }
            battle.step(1.0 / 60)
        }
    }

    static func checkRun() {
        let firstNight: [[EnemyKind]] = [[.slime, .slime], [.slime, .slime], [.slime, .slime, .slime]]

        // First night: giant in front, dragon behind wins without anyone falling.
        var first = PartyBattle(lineup: [.giant, .dragon], waves: firstNight, relics: [])
        play(&first)
        precondition(first.state == .won && first.kills == 7 && first.fallen == 0)
        precondition(first.tally[.giant]!.chills >= 6)

        // Wave breaks stop the fight until the player continues, and allow a new line.
        var paused = PartyBattle(lineup: [.giant, .dragon], waves: firstNight, relics: [])
        for _ in 0..<(60 * 60) where paused.state == .fighting { paused.step(1.0 / 60) }
        precondition(paused.state == .between && paused.wave == 1)
        paused.reorder([.dragon, .giant])
        precondition(paused.lineup == [.dragon, .giant])
        paused.continueWave()
        precondition(paused.state == .fighting && paused.foes.count == 2)

        // Picky neighbours: the bard next to the dragon stops its breath.
        precondition(PartyBattle.disturbedGuests(in: [.giant, .bard, .dragon]) == [.dragon])
        precondition(PartyBattle.disturbedGuests(in: [.bard, .giant, .dragon]).isEmpty)

        // Hidden moths: invisible until they strike, unless the guide lights them up.
        var dark = PartyBattle(lineup: [.giant, .hunt], waves: [[.moth]], relics: [])
        dark.step(1.0 / 60)
        precondition(!dark.foes[0].visible)
        play(&dark)
        precondition(dark.state == .won)
        var lit = PartyBattle(lineup: [.giant, .guide], waves: [[.moth]], relics: [])
        lit.step(1.0 / 60)
        precondition(lit.foes[0].visible && lit.tally[.guide]!.revealed == 1)

        // A party that cannot attack is overrun.
        var helpless = PartyBattle(lineup: [.bard], waves: [[.slime]], relics: [])
        play(&helpless)
        precondition(helpless.state == .lost)

        // Soup heals once per night.
        var soup = PartyBattle(lineup: [.giant, .dragon], waves: firstNight, relics: [])
        for _ in 0..<(60 * 4) { soup.step(1.0 / 60) }
        let before = soup.members[.giant]!.hp
        soup.serveSoup()
        soup.serveSoup()
        precondition(soup.soupUsed && soup.members[.giant]!.hp == min(70, before + PartyBattle.soupHeal))

        checkNewGuests()

        // A run: same seed, same schedule; win night one, see off the dragon, get its relic and a draft.
        precondition(RunState(seed: 7).schedule == RunState(seed: 7).schedule)
        var run = RunState(seed: 7, party: RunState.startingGuests)
        precondition(run.canBegin && run.guests == [.giant, .dragon] && run.rooms == 3)
        run.move(.dragon, by: -1)
        precondition(run.guests == [.dragon, .giant])
        run.swap(.dragon, .giant)
        precondition(run.guests == [.giant, .dragon])
        var night = run.battle()!
        run.beginNight()
        play(&night)
        run.finish(night)
        precondition(run.phase == .morning && run.health == 5 && run.silver == 7 + RunState.cleanNightSilver)
        precondition(run.wishesMet.contains(.dragon) && run.wishesMet.contains(.giant))
        run.farewell(.dragon)
        precondition(run.relics == [.scale] && run.guests == [.giant])
        run.nextDay()
        precondition(run.phase == .day && run.night == 2 && run.offer.count == 3 && !run.canBegin)
        precondition(!run.offer.contains(.dragon) && !run.offer.contains(.giant))
        let pick = run.offer[0]
        run.welcome(pick)
        precondition(run.guests == [.giant, pick] && run.offer.isEmpty && run.canBegin)
        precondition(run.openRoom() && run.rooms == 4 && run.silver == 9 - 3)

        // Counter guarantee: a moth night always offers the guide when there is no light.
        var checked = 0
        for seed in UInt64(1)...60 {
            var trial = RunState(seed: seed, party: RunState.startingGuests)
            guard trial.schedule[1].joined().contains(.moth) else { continue }
            var b = trial.battle()!
            trial.beginNight()
            play(&b)
            trial.finish(b)
            trial.nextDay()
            precondition(trial.offer.contains(.guide))
            checked += 1
        }
        precondition(checked > 0)

        // A fresh run starts by picking two of four cards, and the party always gets an attacker.
        for seed in UInt64(1)...40 {
            var fresh = RunState(seed: seed)
            precondition(fresh.choosingParty && fresh.guests.isEmpty && fresh.offer.count == RunState.startingCards)
            precondition(fresh.offer.filter { $0.spec.ability.attacks }.count >= 2 && !fresh.canBegin && !fresh.canSkipOffer)
            let calm = fresh.offer.filter { !$0.spec.ability.attacks }
            let first = calm.first ?? fresh.offer[0]
            fresh.welcome(first)
            precondition(fresh.guests == [first] && fresh.offer.count == RunState.startingCards - 1)
            if !first.spec.ability.attacks, let other = calm.dropFirst().first {
                precondition(!fresh.canWelcome(other))
            }
            let second = fresh.offer.first { fresh.canWelcome($0) }!
            fresh.welcome(second)
            precondition(!fresh.choosingParty && fresh.offer.isEmpty && fresh.canBegin && fresh.guests.count == 2)
            precondition(fresh.guests.contains { $0.spec.ability.attacks })
        }
        print("Run rules passed: party battle, wave breaks, picky neighbours, moth light, soup, new guests, farewell relic, draft, rooms, guide guarantee.")
    }

    /// Steps until `done` holds or ten seconds pass.
    static func advance(_ battle: inout PartyBattle, until done: (PartyBattle) -> Bool) {
        for _ in 0..<(60 * 10) where battle.state == .fighting && !done(battle) { battle.step(1.0 / 60) }
    }

    static func checkNewGuests() {
        precondition(Guest.allCases.count == 16)
        for guest in Guest.allCases { precondition(guest.spec.hp > 0 && !guest.name.isEmpty) }

        // Swordsman in front halves a slime hit (4 -> 2).
        var parry = PartyBattle(lineup: [.swordsman], waves: [[.slime]], relics: [])
        advance(&parry) { $0.members[.swordsman]!.hp < 44 }
        precondition(parry.members[.swordsman]!.hp == 42)

        // Potter beside: the front guest takes one less per hit (4 -> 3).
        var clay = PartyBattle(lineup: [.giant, .potter], waves: [[.slime]], relics: [])
        advance(&clay) { $0.members[.giant]!.hp < 70 }
        precondition(clay.members[.giant]!.hp == 67)

        // Tailor: both neighbours start with +12 max HP.
        let fitted = PartyBattle(lineup: [.giant, .tailor, .dragon], waves: [[.slime]], relics: [])
        precondition(fitted.members[.giant]!.maxHP == 82 && fitted.members[.dragon]!.maxHP == 46)
        precondition(fitted.members[.tailor]!.maxHP == 24)

        // Witch hits every visible monster at once.
        var hex = PartyBattle(lineup: [.giant, .witch], waves: [[.slime, .slime, .slime]], relics: [])
        advance(&hex) { battle in battle.effects.contains { $0.kind == .hex } }
        precondition(hex.foes.filter { $0.hp < EnemyKind.slime.hp }.count >= 3)

        // Ferryman pushes the front monster to the back of the line.
        var shove = PartyBattle(lineup: [.ferryman, .hunt], waves: [[.slime, .slime, .slime]], relics: [])
        advance(&shove) { $0.tally[.ferryman]!.shoves > 0 }
        precondition(shove.tally[.ferryman]!.shoves == 1)

        // Librarian adds reach: the giant third in line only strikes with the librarian beside it.
        var far = PartyBattle(lineup: [.potter, .rabbit, .giant], waves: [[.slime]], relics: [])
        advance(&far) { $0.elapsed > 4 }
        precondition(far.tally[.giant]!.chills == 0)
        var near = PartyBattle(lineup: [.potter, .librarian, .giant], waves: [[.slime]], relics: [])
        advance(&near) { $0.elapsed > 4 }
        precondition(near.tally[.giant]!.chills > 0)

        // Bathkeeper heals everyone who is hurt.
        var spring = PartyBattle(lineup: [.giant, .bathkeeper], waves: [[.slime, .slime]], relics: [])
        advance(&spring) { $0.tally[.bathkeeper]!.healed > 0 }
        precondition(spring.tally[.bathkeeper]!.healed > 0)

        // Cook: two soups that heal 22; ladle adds a third; jug adds 8.
        let kitchen = PartyBattle(lineup: [.giant, .cook], waves: [[.slime]], relics: [])
        precondition(kitchen.soupLeft == 2 && kitchen.soupAmount == 22)
        let stocked = PartyBattle(lineup: [.giant, .cook], waves: [[.slime]], relics: [.ladle, .jug])
        precondition(stocked.soupLeft == 3 && stocked.soupAmount == 30)

        // Clockmaker slows every visible monster.
        var clock = PartyBattle(lineup: [.potter, .clockmaker], waves: [[.slime, .slime, .slime]], relics: [])
        advance(&clock) { $0.tally[.clockmaker]!.chills > 0 }
        precondition(clock.tally[.clockmaker]!.chills == 3)

        // New picky neighbours.
        precondition(PartyBattle.disturbedGuests(in: [.witch, .clockmaker]) == [.witch])
        precondition(PartyBattle.disturbedGuests(in: [.clockmaker, .bard]) == [.clockmaker])
        precondition(PartyBattle.disturbedGuests(in: [.librarian, .dragon]) == [.librarian])

        // Relics: ink weakens arrivals, cloth adds HP.
        let inked = PartyBattle(lineup: [.giant], waves: [[.slime]], relics: [.ink, .cloth])
        precondition(inked.foes[0].hp == 26 && inked.members[.giant]!.maxHP == 76)

        // Every new guest can hold the first night with the giant in front.
        for guest in [Guest.swordsman, .witch, .ferryman, .courier] {
            var night = PartyBattle(lineup: [.giant, guest],
                                    waves: [[.slime, .slime], [.slime, .slime], [.slime, .slime, .slime]], relics: [])
            play(&night)
            precondition(night.state == .won)
        }
    }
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
