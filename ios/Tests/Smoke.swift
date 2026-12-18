import Foundation

@main
enum Smoke {
    static func main() {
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

        // A run: same seed, same schedule; win night one, see off the dragon, get its relic and a draft.
        precondition(RunState(seed: 7).schedule == RunState(seed: 7).schedule)
        var run = RunState(seed: 7)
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
            var trial = RunState(seed: seed)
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
        print("Run rules passed: party battle, wave breaks, picky neighbours, moth light, soup, farewell relic, draft, rooms, guide guarantee.")
    }
}
