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

    static func slot(_ name: String) -> InnSlot {
        InnBoard.slots.first(where: { $0.name == name })!
    }

    static func play(_ battle: inout NightBattle) {
        for _ in 0..<(60 * 120) where battle.state == .fighting { battle.step(1.0 / 60) }
    }

    static func checkRun() {
        // First night matches the proven first-night placement.
        var first = NightBattle(placement: [.dragon: slot("C3"), .giant: slot("D3")],
                                wave: Array(repeating: .slime, count: 7), relics: [], health: 5)
        play(&first)
        precondition(first.state == .won && first.killed == 7 && first.health == 5)

        // Hidden moths cannot be hit without light; the guide reveals them.
        let mothWave: [EnemyKind] = [.slime, .moth, .slime, .moth, .slime, .moth, .slime, .moth, .slime, .slime]
        var dark = NightBattle(placement: [.dragon: slot("D2"), .giant: slot("C2")], wave: mothWave, relics: [], health: 9)
        play(&dark)
        precondition(dark.leaked >= 4)
        var lit = NightBattle(placement: [.dragon: slot("D2"), .giant: slot("C2"), .guide: slot("B3")],
                              wave: mothWave, relics: [], health: 9)
        play(&lit)
        precondition(lit.tally[.guide]!.revealed > 0 && lit.leaked < dark.leaked)

        // Picky neighbours: the bard next to the dragon stops its breath.
        precondition(NightBattle.disturbedGuests(in: [.dragon: slot("C3"), .bard: slot("B3")]) == [.dragon])
        precondition(NightBattle.disturbedGuests(in: [.dragon: slot("C3"), .bard: slot("B2")]).isEmpty)

        // A run: same seed, same schedule; win night one, see off the dragon, get its relic and a draft.
        precondition(RunState(seed: 7).schedule == RunState(seed: 7).schedule)
        var run = RunState(seed: 7)
        precondition(!run.canBegin && run.schedule.count == RunState.nights)
        run.place(.dragon, in: slot("C3"))
        run.place(.giant, in: slot("D3"))
        run.place(.giant, in: slot("A1")) // locked room: ignored
        precondition(run.placement[.giant] == slot("D3") && run.canBegin)
        var night = run.battle()!
        run.beginNight()
        play(&night)
        run.finish(night)
        precondition(run.phase == .morning && run.health == 5 && run.silver == 7 + RunState.cleanNightSilver)
        precondition(run.wishesMet.contains(.dragon) && run.wishesMet.contains(.giant))
        run.farewell(.dragon)
        precondition(run.relics == [.scale] && !run.guests.contains(.dragon) && run.placement[.dragon] == nil)
        run.nextDay()
        precondition(run.phase == .day && run.night == 2 && run.offer.count == 3 && !run.canBegin)
        precondition(!run.offer.contains(.dragon) && !run.offer.contains(.giant))
        let pick = run.offer[0]
        run.welcome(pick)
        precondition(run.guests.contains(pick) && run.offer.isEmpty)
        precondition(run.openRoom(slot("A1")) && run.rooms.contains(slot("A1")) && run.silver == 9 - 3)

        // Counter guarantee: a moth night always offers the guide when there is no light.
        var checked = 0
        for seed in UInt64(1)...60 {
            var trial = RunState(seed: seed)
            guard trial.schedule[1].contains(.moth) else { continue }
            trial.place(.dragon, in: slot("C3"))
            trial.place(.giant, in: slot("D3"))
            var b = trial.battle()!
            trial.beginNight()
            play(&b)
            trial.finish(b)
            trial.nextDay()
            precondition(trial.offer.contains(.guide))
            checked += 1
        }
        precondition(checked > 0)
        print("Run rules passed: first night, moth light, picky neighbours, farewell relic, draft, rooms, guide guarantee.")
    }
}
