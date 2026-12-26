import Foundation

/// Rule checks for the full-party recruit flow (docs/game/21). Built with Mac Catalyst by verify-journey.sh.
@main
enum JourneyCheck {
    static func main() {
        // 0) Free seats (docs/game/03): three on the first night may all leave the front row, nobody shares a seat, newcomers take a free one.
        var trio = ["innkeeper", "tailor", "hunter"].map { PartyMember(id: $0, hpFrac: 1) }
        precondition(trio.seats == [0, 1, 2], "without a choice: party order")
        trio.move(from: 0, to: 3); precondition(trio.map(\.id) == ["tailor", "hunter", "innkeeper"] && trio.seats == [1, 2, 3], "into the empty back seat")
        trio.move(from: 1, to: 2); precondition(trio.map(\.id) == ["hunter", "tailor", "innkeeper"] && trio.seats == [1, 2, 3], "a taken seat changes places")
        trio.remove(at: 0); precondition(trio.seats == [2, 3], "an empty front row is allowed")
        precondition(BattleScene.stand(seat: 2, among: [2, 3]) == 2 && BattleScene.stand(seat: 2, among: [0, 1, 2]) == 3, "alone in a column stands low")
        trio.append(PartyMember(id: "cook", hpFrac: 1)); precondition(trio.seats == [2, 3, 0], "a newcomer takes the first free seat")
        let reread = try! JSONDecoder().decode([PartyMember].self, from: JSONEncoder().encode(trio)); precondition(reread.seats == [2, 3, 0], "seats are saved")

        // 1) Full party: accepting a visitor waits for a choice and changes nothing yet.
        let j = JourneyState()
        j.party = [PartyMember(id: "innkeeper", hpFrac: 1), PartyMember(id: "tailor", hpFrac: 1),
                   PartyMember(id: "hunter", hpFrac: 1), PartyMember(id: "cook", hpFrac: 1)]
        j.visitors = ["witch", "bard"]
        j.accept("witch")
        precondition(j.joining == "witch" && j.party.count == 4 && j.party.map(\.id).contains("witch") == false, "full party must wait")

        // 2) The innkeeper can never be replaced.
        j.replace(at: 0)
        precondition(j.party[0].id == "innkeeper" && j.joining == "witch", "innkeeper must stay")
        // Cancel keeps everything as it was.
        j.cancelJoin()
        precondition(j.joining == nil && j.party.map(\.id) == ["innkeeper", "tailor", "hunter", "cook"], "cancel must not change the party")

        // 3) Replace works and the guest who left never comes back.
        j.accept("witch")
        j.replace(at: 1)
        precondition(j.party.map(\.id) == ["innkeeper", "witch", "hunter", "cook"] && j.joining == nil, "replace failed")
        precondition(!j.visitors.contains("witch"), "joined guest must leave the visitor list")
        for _ in 0..<500 {
            j.enterMaintenance()
            precondition(!j.visitors.contains("tailor"), "guest who left came back")
            precondition(!j.stock.contains { $0.hasPrefix("g_") }, "a full inn must not be sold a guest")
            precondition(!j.visitors.contains("innkeeper"), "innkeeper offered as a guest")
            precondition(Set(j.visitors).isDisjoint(with: Set(j.party.map(\.id))), "party member offered again")
        }
        // Pool sanity: 16 guests, innkeeper not among them.
        precondition(JourneyState.guestPool.count == 16 && !JourneyState.guestPool.contains("innkeeper"))
        // Four different first guests, never the dragon, and always two of them from one synergy group.
        for _ in 0..<500 {
            j.reset()
            precondition(j.visitors.count == 4 && Set(j.visitors).count == 4, "same first guest twice")
            precondition(InnTheme.allCases.contains { t in j.visitors.filter { SkillBook.theme($0, front: true) == t }.count >= 2 }, "no pair among the first guests")
            precondition(!j.visitors.contains("dragon") && !j.visitors.contains("innkeeper"), "wrong first guest")
        }
        // docs/game/23 §1: the guided first journey. Same four first guests, two plain doors for night 2, the shop and the 15 gold seed once.
        let fr = JourneyState(); var guidedRuns = 0
        for _ in 0..<300 {
            fr.reset(tutorial: true)
            guard fr.level == 0 else { break }          // a Mac with a higher saved level is not a first run
            precondition(fr.visitors == JourneyState.guidedVisitors && fr.guardsThisNight && fr.startRelics.isEmpty, "guided start")
            let ds = fr.drawDoors(night: 2)
            precondition(ds.count == 2 && ds.allSatisfy { $0.isFight && $0.elite == nil && $0.kind != .mystery && $0.kind != .rest && $0.gift != .curse }, "night 2 doors: two plain rooms")
            fr.party = ["innkeeper", "giant", "hunter"].map { PartyMember(id: $0, hpFrac: 1) }
            fr.night = 2; fr.gold = 22; fr.enterMaintenance()
            precondition(fr.shopOpen && fr.gold == 37 && fr.stock.contains { fr.price($0) <= fr.gold }, "night 2: shop, seed, something to buy")
            fr.enterMaintenance(); precondition(fr.gold == 37, "the seed is given once"); guidedRuns += 1
        }
        // 회복약: not sold while everyone is well, sold once somebody is hurt.
        fr.stock = ["heal", "heal_big"]; fr.gold = 100; fr.party = ["innkeeper", "giant"].map { PartyMember(id: $0, hpFrac: 1) }
        fr.buy("heal"); precondition(fr.gold == 100 && fr.stock.count == 2, "potion sold to a healthy party")
        fr.party[1].hpFrac = 0.5; fr.buy("heal"); precondition(fr.gold == 75 && abs(fr.party[1].hpFrac - 0.9) < 0.001, "potion for a hurt guest")
        print("guided first journey: \(guidedRuns) runs checked")
        for _ in 0..<200 { fr.reset(); precondition(!fr.guardsThisNight, "no guard without the tutorial") }
        // docs/game/03: tables are complete and every guest belongs to exactly one synergy with four members.
        for id in JourneyState.guestPool {
            precondition(SkillBook.skill(id, front: true) != nil && SkillBook.wishes[id] != nil && SkillBook.bonds[id] != nil, "missing skill, wish or bond: " + id)
            precondition(SkillBook.theme(id, front: true) != nil && SkillBook.theme(id, front: true) == SkillBook.theme(id, front: false), "synergy must not depend on the row: " + id)
        }
        for t in InnTheme.allCases { precondition(SkillBook.members(of: t).count == 4, "four guests per synergy") }

        // Without a choice she counts as 방벽 and 온기 in front, as 불씨 and 발걸음 in the back.
        SkillBook.keeperPick = nil
        precondition(JourneyState.has("온기", ["innkeeper", "cook", "hunter"]) && JourneyState.synergies(for: ["tailor", "cook", "innkeeper", "rabbit"]).map(\.name) == ["발걸음"])
        precondition(JourneyState.synergies(for: ["innkeeper", "tailor", "cook", "hunter"]).map(\.name) == ["방벽", "온기"], "she must bridge two groups at once")
        // A crest adds one member to a group that is there, and does nothing for a group that is not.
        precondition(JourneyState.synergies(for: ["innkeeper", "tailor", "hunter"], cards: ["e_wall", "e_step"]).map(\.count) == [3])
        precondition(JourneyState.has("방벽", ["innkeeper", "tailor", "hunter"]) && !JourneyState.has("불씨", ["innkeeper", "tailor", "hunter"]))
        precondition(JourneyState.has("불씨", ["tailor", "cook", "innkeeper", "hunter"]) && !JourneyState.has("방벽", ["tailor", "cook", "innkeeper", "hunter"]))

        // The player picks two of the four for her: always two different ones, the older choice leaves, the row no longer matters.
        let kp = JourneyState(); kp.reset()
        var dealt: Set<Set<InnTheme>> = []
        for _ in 0..<300 {
            kp.reset(); let was = kp.keeperPick!
            precondition(Set(was).count == 2, "two different ones on the first night"); dealt.insert(Set(was))
            kp.turnKeeper(); precondition(kp.keeperPick! == was, "no turn before the first night")
            kp.party = ["innkeeper", "hunter"].map { PartyMember(id: $0, hpFrac: 1) }; kp.enterMaintenance(); precondition(kp.keeperPick! == was, "nothing turns by itself")
            kp.turnKeeper(); let now = kp.keeperPick!
            precondition(Set(now).count == 2 && Set(now).intersection(was).count == 1 && kp.keeperTurn.count == 2, "exactly one turns")
            kp.turnKeeper(); precondition(kp.keeperPick! == now && !kp.canTurnKeeper, "once a night")
            kp.night += 1; precondition(kp.canTurnKeeper, "again on the next night")
        }
        precondition(dealt.count == 6, "every pair must come up")
        // Five of one: she holds on to it and only the other one turns.
        kp.party = ["innkeeper", "hunter", "witch", "dragon"].map { PartyMember(id: $0, hpFrac: 1) }; kp.ruleCards = ["e_ember"]
        precondition(SkillBook.theme("dragon", front: true) == .ember)
        for _ in 0..<100 { kp.night += 1; kp.setKeeper([.ember, .wall]); kp.turnKeeper(); precondition(kp.keeperPick!.contains(.ember) && !kp.keeperPick!.contains(.wall), "five must hold") }
        precondition(JourneyState.synergyProgress(for: kp.ids, cards: kp.ruleCards).first?.have == 5)
        kp.setKeeper([.ember, .step])
        precondition(JourneyState.synergies(for: ["innkeeper", "hunter", "witch", "rabbit"]).map(\.count) == [3, 2], "3 and 2 at once")
        SkillBook.keeperPick = nil
        // Saves of the 12 nights go on in the same place: guardians stay guardians.
        precondition((1...12).map(JourneyState.stretched) == [1, 2, 3, 5, 6, 7, 8, 10, 11, 12, 14, 15])

        // The giant may stand in the back row now.
        let g = JourneyState()
        g.party = ["innkeeper", "tailor", "giant", "cook"].map { PartyMember(id: $0, hpFrac: 1) }
        g.picking = 1; g.tapSlot(3)
        precondition(g.party.map(\.id) == ["innkeeper", "cook", "giant", "tailor"], "nobody is moved to the front")

        // docs/game/03 §11: 작은 소원 adds up between nights, then the 소원 opens the bond once.
        let w = JourneyState()
        w.party = [PartyMember(id: "innkeeper", hpFrac: 1), PartyMember(id: "hunter", hpFrac: 1)]
        w.fightEnded(win: true, hp: [:], progress: ["hunter": 3])
        precondition(w.party[1].wish == 3 && !w.party[1].hoped && JourneyState.wishProgress(w.party[1]) == "작은 소원 3/6", "progress must be kept")
        precondition(JourneyState.wishNote(w.party[1]) == "1단계 작은 소원 · 스킬 3/6" && JourneyState.wishNote(w.party[0]) == nil, "screens must say what is counted")
        w.fightEnded(win: true, hp: [:], hopes: ["hunter"], progress: ["hunter": 6])
        precondition(w.party[1].hoped && !w.party[1].grown && w.newHopes == ["hunter"] && w.newWishes.isEmpty, "작은 소원 must not open the bond")
        precondition(JourneyState.wishProgress(w.party[1]) == "소원 도전" && w.lastGain == JourneyState.goldGain(night: 1, wishes: 0), "작은 소원 gives no gold")
        w.fightEnded(win: true, hp: [:], wishes: ["hunter"])
        precondition(w.party[1].grown && w.newWishes == ["hunter"] && w.newHopes.isEmpty && JourneyState.wishProgress(w.party[1]) == nil, "bond must open")
        precondition(w.lastGain == JourneyState.goldGain(night: 1, wishes: 1), "소원 gives gold")
        // Nothing opens on a lost night.
        let lost = JourneyState()
        lost.party = [PartyMember(id: "innkeeper", hpFrac: 1), PartyMember(id: "cook", hpFrac: 1, hope: true)]
        lost.fightEnded(win: false, hp: [:], wishes: ["cook"])
        precondition(!lost.party[1].grown && lost.newWishes.isEmpty, "a lost night opens no bond")
        // Late guests have a smaller goal (60% from night 6, 40% from night 11, at least 1).
        precondition([1, 5, 6, 10, 11, 15].map { SkillBook.hopeGoal("hunter", since: $0) } == [6, 6, 4, 4, 2, 2])
        precondition(SkillBook.hopeGoal("ferryman", since: 11) == 1 && SkillBook.hopeText("witch", since: 6) == "한 폭발로 2마리 이상을 2번 맞힌다")
        let late = JourneyState()
        late.party = [PartyMember(id: "innkeeper", hpFrac: 1)]; late.night = 6; late.visitors = ["hunter"]
        late.accept("hunter")
        precondition(late.party.last?.since == 7 && late.party.last?.hopeGoal == 4, "joining night must be stored")
        // Saves before version 3: old progress starts again, open bonds stay.
        let moved = JourneyState.migrated([PartyMember(id: "witch", hpFrac: 1, wish: 4), PartyMember(id: "cook", hpFrac: 1, grown: true, wish: 60)], from: 2)
        precondition(moved[0].wish == nil && !moved[0].hoped && moved[1].grown && moved[1].hoped)
        for id in JourneyState.guestPool { precondition(!SkillBook.hopeText(id, since: 1).contains("#"), "goal missing in the text: " + id) }

        // A save written before wishes had progress still loads.
        let old = Data("{\"id\":\"hunter\",\"hpFrac\":1,\"grown\":false}".utf8)
        precondition((try? JSONDecoder().decode(PartyMember.self, from: old))?.wish == nil && (try? JSONDecoder().decode(PartyMember.self, from: old)) != nil)

        // Cards and relics: ids are unique, synergy cards name a real synergy, every guest has a skill card.
        let all = ShopData.allCards.map(\.id) + ShopData.allRelics.map(\.id)
        precondition(Set(all).count == all.count, "duplicate card or relic id")
        let names = Set(InnTheme.allCases.map(\.name))
        for c in ShopData.allCards { if let s = c.needsSynergy { precondition(names.contains(s), "unknown synergy: " + s) } }
        for id in JourneyState.guestPool + ["innkeeper"] { precondition(ShopData.card("gc_" + id) != nil, "no skill card: " + id) }

        // docs/game/04 §3: grades, no two cards with the same text, epics at most twice, no epic on the first nights.
        precondition(Set(ShopData.allCards.map(\.text)).count == ShopData.allCards.count && Set(ShopData.allRelics.map(\.text)).count == ShopData.allRelics.count, "two items do the same")
        precondition(ShopData.epics.count == 12 && ShopData.epics.allSatisfy { $0.grade == .epic } && ShopData.allCards.count == 90 && ShopData.allRelics.count == 42)
        precondition(CardGrade.allCases.map { g in ShopData.allRelics.filter { $0.grade == g }.count } == [10, 14, 12, 6], "relic grades")
        for n in 1...15 { precondition(ShopData.relicOdds(night: n).reduce(0, +) == 100, "relic odds must add up") }
        for p in ShopData.pairs {      // only with both guests, and never twice
            let two = p.pair!; precondition(two.count == 2 && two.allSatisfy(JourneyState.guestPool.contains) && p.quote != nil, "bad pair: " + p.id)
            precondition(ShopData.offerable(p, guests: two, synergyNames: [], owned: []) && !ShopData.offerable(p, guests: [two[0]], synergyNames: [], owned: []) && !ShopData.offerable(p, guests: two, synergyNames: [], owned: [p.id]))
        }
        checkNewItems()
        for n in 1...15 { precondition(ShopData.odds(night: n).reduce(0, +) == 100, "odds must add up") }
        let full = ["e_bell", "e_table"]
        precondition(!ShopData.offerable(ShopData.card("e_keys")!, guests: [], synergyNames: [], owned: full) && ShopData.offerable(ShopData.card("e_keys")!, guests: [], synergyNames: [], owned: ["e_bell"]))
        let c = JourneyState()
        c.party = ["innkeeper", "tailor", "hunter", "cook"].map { PartyMember(id: $0, hpFrac: 1) }
        for n in 1...14 {
            c.night = n
            for _ in 0..<200 {
                let o = c.makeRewardOptions()
                precondition(o.count == c.rewardCount && Set(o).count == o.count, "reward count")
                precondition(o.contains { ["c_blade", "c_coat", "c_gear"].contains($0) }, "one plain card is always there")
                precondition(o.allSatisfy { ShopData.card($0) != nil || ShopData.relic($0) != nil }, "unknown reward")
                if n <= 4 { precondition(!o.contains { ShopData.card($0)?.grade == .epic }, "epic too early") }
                if n == 5 || n == 10 { precondition(o.contains { (ShopData.card($0)?.grade ?? .common) >= .rare }, "boss night without a 희귀") }
            }
        }

        // docs/game/04 §4 배웅: gift for the rest of the journey, the newcomer's 작은 소원 is met. Without a bond: half of the progress.
        let f = JourneyState()
        f.party = [PartyMember(id: "innkeeper", hpFrac: 1), PartyMember(id: "hunter", hpFrac: 1, grown: true), PartyMember(id: "tailor", hpFrac: 1, wish: 125), PartyMember(id: "cook", hpFrac: 1)]
        let base = f.effectiveBuffs.attack
        f.visitors = ["witch"]; f.accept("witch"); f.replace(at: 1)
        precondition(f.gifts == ["ember"] && f.party[1].id == "witch" && f.party[1].hoped && !f.party[1].grown, "farewell must leave a gift")
        precondition(abs(f.effectiveBuffs.attack - base - InnTheme.ember.giftSize) < 0.001, "불씨 gift is attack")
        f.visitors = ["potter"]; f.accept("potter"); f.replace(at: 2)
        precondition(f.gifts.count == 1 && !f.party[2].hoped && f.party[2].wish == (f.party[2].hopeGoal * 0.25).rounded(.down), "half of the progress (125/250) is handed on")

        // Old relics become the closest one, twice the same is kept once.
        precondition(JourneyState.current(["k_pot", "k_dice", "k_bell", "cc_vanguard", "gone"]) == ["k_dice", "k_bell", "k_front"])

        precondition(JourneyState.offers(["k_pot", "c_blade", "cc_purse", "k_dice"], owned: ["k_cushion"]) == ["k_dice", "c_blade"])

        // docs/game/04 §1 등불: old saves turn their 평판 into 등불; every longer night costs 등불 and nothing else opens one.
        var m = try! JSONDecoder().decode(MetaProgress.self, from: Data("{\"reputation\":190,\"journeys\":3}".utf8))
        precondition(m.lanterns == 190 && m.nextLevelPrice == 200 && !m.openLevel(), "not enough 등불")
        precondition(MetaProgress.score(nightsWon: 4, wishes: 0, cleared: false) == 32 && MetaProgress.score(nightsWon: 5, wishes: 0, cleared: false) == 55 && MetaProgress.score(nightsWon: 14, wishes: 0, cleared: false) == 213)
        m.firstClears = [0]
        precondition(m.record(nightsWon: 15, wishes: 1, cleared: true) == 360)
        precondition(m.lanterns == 550 && m.maxLevel == 0, "a clear must not open a stage: that is what 등불 are for")
        precondition(m.openLevel() && m.lanterns == 350 && m.maxLevel == 1 && m.nextLevelPrice == 300)
        m.lanterns = 9999
        while m.openLevel() {}
        precondition(m.maxLevel == 5 && m.lanterns == 9999 - 1800 && m.nextLevelPrice == nil)

        // docs/game/05 §1 난이도: only the enemies change, each level keeps the rules of the ones before.
        let den = JourneyState.doorTable[.wolfDen]!
        func night(_ n: Int, _ l: Int) -> Encounter { JourneyState.encounter(night: n, door: n == 15 ? JourneyState.doorTable[.dawn]! : den, level: l) }
        for n in 1...15 {
            let plain = JourneyState.encounter(night: n, door: n == 15 ? JourneyState.doorTable[.dawn]! : den), boss = JourneyState.isBossNight(n)
            for l in 0...5 {
                let e = night(n, l)
                let t = NightLevel.tough[l], k = n == 1 ? 1 : (n < 6 ? 1 + (t - 1) * NightLevel.early : t)
                precondition(abs(e.foeHp / plain.foeHp - k) < 0.001 && abs(e.foeAtk / plain.foeAtk - k.squareRoot()) < 0.001, "every foe a little tougher")
                precondition(e.strong == (n <= 2 || boss || l == 0 ? 0 : (l == 5 ? 2 : 1)), "강화 몬스터")
                precondition(e.bossHp == plain.bossHp && e.bossAtk == plain.bossAtk && (!boss || n == 1 || plain.waves.count == 2), "문지기")
                precondition(e.waves[0].count == plain.waves[0].count + (l >= 4 && n >= NightLevel.extraFrom ? 1 : 0) && e.waves.dropFirst().elementsEqual(plain.waves.dropFirst()) && e.waves[0].count <= 5, "불청객")
            }
        }
        for l in 0...5 {
            let j = JourneyState(); j.level = l
            j.party = ["innkeeper", "hunter", "witch", "tailor"].map { PartyMember(id: $0, hpFrac: 1) }
            for n in [3, 5, 10] {
                j.night = n; j.door = den
                precondition(j.rewardCount == (l >= 2 ? 4 : 3), "candidates")
                let before = j.gold
                j.fightEnded(win: true, hp: ["innkeeper": 0.1, "hunter": 0.1, "witch": 0.1, "tailor": 0.1])
                precondition(j.gold - before == JourneyState.goldGain(night: n, wishes: 0) + (l >= 3 && n != 3 ? 30 : 0), "boss gold")
                let want = l >= 4 && n != 3 ? 2 : 1
                for k in 1...want {
                    precondition(j.step == .reward && j.picksDone == k - 1 && j.rewardOptions.count == j.rewardCount, "pick \(k) of \(want)")
                    if k > 1 { precondition(j.rewardOptions.allSatisfy { ShopData.card($0) != nil }, "extra picks are cards") }
                    j.pickReward(j.rewardOptions.first { ["c_blade", "c_coat", "c_gear"].contains($0) }!)
                }
                precondition(j.step == .maintenance && abs(j.party[1].hpFrac - (l >= 5 ? 0.55 : l >= 2 ? 0.6 : 0.7)) < 0.001, "heal between the nights")
            }
        }
        var h = MetaProgress()
        precondition(h.record(nightsWon: 14, wishes: 3, cleared: false, level: 5) == 632 && h.honour == nil)
        precondition(h.record(nightsWon: 15, wishes: 3, cleared: true, level: 4) == 798 + 100 && h.lastNote.contains("첫 완주") && h.honour == nil && h.bestCleared == 4)
        _ = h.record(nightsWon: 15, wishes: 0, cleared: true, level: 5)
        precondition(h.honour == "새벽을 본 사람" && NightLevel.all.count == MetaProgress.levelCap + 1)

        // docs/game/04 §1-2: room rewards are dealt at random, never twice among the doors shown together, and stay in the save.
        var seen: [DoorKind: Set<RoomGift>] = [:]
        let d = JourneyState()
        for n in [2, 3, 4, 6, 7, 8, 9, 11, 12, 13] {
            for _ in 0..<200 {
                let doors = d.drawDoors(night: n, extra: 1), dealt = doors.compactMap(\.gift)
                precondition(Set(dealt).count == dealt.count, "two doors with the same reward")
                for x in doors {
                    precondition(!x.reward.isEmpty && (x.gift != nil) == (x.isFight && x.elite == nil), "wrong reward: " + x.name)
                    if let g = x.gift { seen[x.kind, default: []].insert(g) }
                }
            }
        }
        precondition(seen.count == 13 && seen.values.allSatisfy { $0.count == RoomGift.allCases.count }, "a room that cannot get every reward")
        let kept = JourneyState.dealt(JourneyState.doorTable[.abyss]!, .rare)
        let read = try! JSONDecoder().decode(JourneyDoor.self, from: JSONEncoder().encode(kept))
        precondition(read.gift == .rare && read.tip == 30 && read.reward == kept.reward, "a reward must survive a restart")
        for g in RoomGift.allCases {
            let r = JourneyState(); r.party = ["innkeeper", "hunter", "witch", "dragon"].map { PartyMember(id: $0, hpFrac: 1) }
            r.night = 9; r.door = JourneyState.dealt(JourneyState.doorTable[.plains]!, g)
            precondition(r.rewardCount == 3 + (g == .choice ? 1 : g.sure.count) && r.rerollFree == (g == .choice))
            for _ in 0..<40 {
                let o = r.makeRewardOptions()
                precondition(o.count == r.rewardCount && Set(o).count == o.count, "reward count of a room")
                if g == .relic { precondition(o.contains { ShopData.relic($0) != nil }, "no relic") }
                if g == .rare || g == .curse { precondition(o.contains { ShopData.card($0).map { $0.grade >= .rare } ?? false }, "no rare card") }
                if g == .curse { precondition(o.contains { ShopData.card($0)?.cursed == true }, "no curse") }
                if g == .fit { precondition(o.contains { ShopData.card($0)?.fits == true }, "no fitting card") }
            }
        }

        // The books: every guest has three stories, a farewell and a seat; every foe a tip; every timed boss its moves.
        for g in CodexBook.guests {
            precondition(CodexNotes.guests[g.id]?.stories.count == 3 && CodexNotes.guests[g.id]?.seat.isEmpty == false, "no story: " + g.id)
            precondition(g.id == "innkeeper" || !g.farewell.isEmpty, "no farewell: " + g.id)
        }
        for e in CodexBook.foes {
            if e.spec?.isBoss == true { precondition(!CodexNotes.moves(e.id).isEmpty, "no moves: " + e.id) }
        }
        // Lines: 100 for each of the 17, every situation covered, short enough for a bubble, never the same line twice in a row.
        let situations = ["join", "join.again", "join.old", "night", "night.easy", "night.close", "night.down", "night.self", "night.kill", "night.boss", "night.revenge", "night.old", "night.grown",
                          "fight", "fight.boss", "fight.low", "fight.down", "fight.wish", "door", "door.red", "door.rest", "door.mystery", "door.boss", "clear", "lost", "lost.near"]
        for g in CodexBook.guests {
            let rows = InnTalk.book[g.id] ?? [:]
            // docs/game/24 §6 (대사 2차): zone clues, the dawn door and 배웅 come on top of the 100.
            let extra = ["night.boss.z1", "night.boss.z2", "night.boss.z3", "door.dawn", "farewell"]
            precondition(rows.filter { !extra.contains($0.key) }.values.reduce(0) { $0 + $1.count } == 100, "not 100 lines: " + g.id)
            for k in extra.dropLast() { precondition(rows[k]?.count == 1 && rows[k]!.allSatisfy { $0.count <= 50 }, "2차 row: " + g.id + " " + k) }
            precondition(g.id == "innkeeper" ? rows["farewell"] == nil : rows["farewell"]?.count == 3, "farewell words: " + g.id)
            for s in situations { precondition(rows[s]?.isEmpty == false, "no line: " + g.id + " " + s) }
            for (k, v) in rows {
                if k.hasPrefix("fight") { precondition(v.allSatisfy { $0.count < 20 }, "bubble too long: " + g.id) }
                if k.hasPrefix("door.") { precondition(situations.contains(k) || DoorKind(rawValue: String(k.dropFirst(5))) != nil, "unknown door: " + k) }
            }
            let a = (0..<12).compactMap { _ in InnTalk.pick(g.id, "night")?.text }
            precondition(Set(a).count == 12 && InnTalk.pick(g.id, "night")?.text != a.last, "a line came back too early: " + g.id)
        }
        print("Journey rules passed: full-party swap waits for a choice; innkeeper cannot leave; cancel is safe; a guest who left never returns (500 draws); grades, farewells, 등불 and both books.")
    }
}

extension JourneyCheck {
    /// docs/game/05 §2: the relics and cards that change the journey itself.
    static func checkNewItems() {
        func inn(_ n: Int, _ ids: [String] = ["innkeeper", "tailor", "hunter", "cook"]) -> JourneyState {
            let j = JourneyState(); j.party = ids.map { PartyMember(id: $0, hpFrac: 0.5) }; j.night = n; j.gold = 100; j.door = JourneyState.doorTable[.wolfDen]; return j
        }
        func after(_ j: JourneyState) -> [String: CGFloat] { Dictionary(uniqueKeysWithValues: j.ids.map { ($0, CGFloat(0.5)) }) }
        // 되감는 태엽: the lost night starts again once, then it is gone.
        let s = inn(5); s.relics = ["k_spring"]; s.step = .fight
        s.fightEnded(win: false, hp: [:])
        precondition(s.step == .fight && s.retries == 1 && s.relics.isEmpty && s.party.allSatisfy { $0.hpFrac == 0.5 }, "spring must give the night back")
        // 난로, 빈 의자, 영수증, 지팡이
        let h = inn(5); h.relics = ["k_stove"]; h.enterMaintenance()
        precondition(h.party.allSatisfy { $0.hpFrac == 1 }, "stove")
        let e = inn(5, ["innkeeper", "hunter"]), base = e.effectiveBuffs.attack; e.ruleCards = ["e_chair"]
        precondition(abs(e.effectiveBuffs.attack - base - 0.2 * CGFloat(e.partyCap - 2)) < 0.001, "empty chairs")
        func gain(_ cards: [String], _ relics: [String], red: Bool = false, down: Bool = false) -> Int {
            let j = inn(5); j.ruleCards = cards; j.relics = relics; if red { j.door?.elite = "rage" }
            var hp = after(j); if down { hp["cook"] = 0 }
            j.fightEnded(win: true, hp: hp); return j.lastGain
        }
        precondition(gain(["cu_receipt"], []) == gain([], []) + 12 && gain(["cu_receipt"], [], down: true) == gain([], []), "receipt")
        precondition(gain([], ["k_cane"], red: true) == gain([], [], red: true) + 20 && gain([], ["k_cane"]) == gain([], []), "cane")
        // 보온병: the candle room offers three 고급 cards and then the doors.
        let f = inn(5); f.relics = ["k_flask"]; f.choose(JourneyState.doorTable[.rest]!)
        precondition(f.step == .reward && f.rewardOptions.count == 3 && f.rewardOptions.allSatisfy { ShopData.card($0)?.grade == .uncommon }, "flask")
        f.pickReward(f.rewardOptions[0]); precondition(f.step == .doors, "after the flask come the doors")
        // 두 개의 열쇠: one more pick, once in a zone.
        let k = inn(5); k.relics = ["k_twokeys"]; k.fightEnded(win: true, hp: after(k))
        precondition(k.canUseKeys && k.picks == 1); k.useKeys(); precondition(k.picks == 2 && !k.canUseKeys)
        k.pickReward(k.rewardOptions[0]); precondition(k.step == .reward); k.pickReward(k.rewardOptions[0]); precondition(k.step == .maintenance, "two picks, no more")
        // 로벨의 명함, 별이 보이는 창
        let c = inn(5); c.relics = ["k_card"]; c.enterMaintenance()
        precondition(c.shopOpen && c.canRestock); c.restock(); precondition(!c.canRestock && c.stock.contains("heal"), "one free change a shop")
        let w = inn(5); w.relics = ["k_window"]
        for _ in 0..<50 { for d in w.drawDoors(night: 6) where d.gift != nil { precondition(d.gift2 != nil && d.gift2 != d.gift, "two gifts") } }
        // No 에픽 relic before the first guardian, and pairs do come up.
        var pairs = 0
        for n in [2, 6] { for _ in 0..<400 {
            let j = inn(n, ["innkeeper", "hunter", "witch", "giant"]), o = j.makeRewardOptions()
            if n < 5 { precondition(!o.contains { ShopData.relic($0)?.grade == .epic }, "epic relic too early") }
            if o.contains("pc_fan") { pairs += 1 }
        } }
        precondition(pairs > 0, "a pair card never came up")
    }
}
