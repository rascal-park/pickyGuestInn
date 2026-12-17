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
    }
}
