import Foundation

struct TrainingRules {
    struct Enemy: Identifiable {
        let id: Int
        let mist: Bool
        var progress = 170.0
        var hp: Int
        var visible = false
        var found = false
        var point: InnPoint { InnBoard.point(at: progress) }
    }

    struct Projectile: Identifiable {
        let id: Int
        let guest: Guest
        let target: Int
        var lastPoint: InnPoint
        var time = 0.25
    }

    let plan: TrainingPlan
    private(set) var enemies: [Enemy] = []
    private(set) var projectiles: [Projectile] = []
    private(set) var revealed = 0
    private(set) var bolts = 0
    private(set) var breaths = 0
    private(set) var leaks = 0
    private(set) var done = false
    private var elapsed = 0.0
    private var spawned = 0
    private var sequence = 0
    private var huntCooldown = 0.0
    private var dragonCooldown = 0.0

    init(plan: TrainingPlan) { self.plan = plan }

    mutating func step(_ dt: Double) {
        guard !done, dt > 0 else { return }
        elapsed += dt
        while spawned < 4 && elapsed >= 0.4 + Double(spawned) * 1.33 {
            let mist = spawned % 2 == 0
            enemies.append(Enemy(id: spawned, mist: mist, hp: mist ? 24 : 55))
            spawned += 1
        }
        for i in enemies.indices {
            enemies[i].progress = min(InnBoard.length, enemies[i].progress + dt * 117)
            let revealedNow = enemies[i].point.distance(to: plan.guide.point) <= 145
            enemies[i].visible = !enemies[i].mist || revealedNow
            if enemies[i].mist, revealedNow, !enemies[i].found {
                enemies[i].found = true
                revealed += 1
            }
        }
        for index in projectiles.indices {
            projectiles[index].time -= dt
            guard let enemyIndex = enemies.firstIndex(where: { $0.id == projectiles[index].target && $0.hp > 0 }) else { continue }
            projectiles[index].lastPoint = enemies[enemyIndex].point
            if projectiles[index].time <= 0 { enemies[enemyIndex].hp = max(0, enemies[enemyIndex].hp - 24) }
        }
        projectiles.removeAll { $0.time <= 0 }
        huntCooldown = max(0, huntCooldown - dt)
        dragonCooldown = max(0, dragonCooldown - dt)
        if huntCooldown == 0, launch(.hunt, from: plan.hunter.point, range: 253) {
            huntCooldown = 1.11
            bolts += 1
        }
        if !plan.disruptsDragon, dragonCooldown == 0, launch(.dragon, from: plan.dragon.point, range: 164) {
            dragonCooldown = 1.12
            breaths += 1
        }
        leaks += enemies.filter { $0.hp > 0 && $0.progress == InnBoard.length }.count
        enemies.removeAll { $0.hp == 0 || $0.progress == InnBoard.length }
        done = spawned == 4 && enemies.isEmpty && projectiles.isEmpty
    }

    private mutating func launch(_ guest: Guest, from origin: InnPoint, range: Double) -> Bool {
        let candidates = enemies.filter { $0.hp > 0 && $0.visible && $0.point.distance(to: origin) <= range }
        guard let target = candidates.max(by: { a, b in
            if guest == .hunt && a.mist != b.mist { return !a.mist && b.mist }
            return a.progress < b.progress
        }) else { return false }
        sequence += 1
        projectiles.append(Projectile(id: sequence, guest: guest, target: target.id, lastPoint: target.point))
        return true
    }
}
