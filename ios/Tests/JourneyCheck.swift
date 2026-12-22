import Foundation

/// Rule checks for the full-party recruit flow (docs/26). Built with Mac Catalyst by verify-journey.sh.
@main
enum JourneyCheck {
    static func main() {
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
        // docs/31: tables are complete and every guest belongs to exactly one synergy with four members.
        for id in JourneyState.guestPool {
            precondition(SkillBook.skill(id, front: true) != nil && SkillBook.wishes[id] != nil && SkillBook.bonds[id] != nil, "missing skill, wish or bond: " + id)
            precondition(SkillBook.theme(id, front: true) != nil && SkillBook.theme(id, front: true) == SkillBook.theme(id, front: false), "synergy must not depend on the row: " + id)
        }
        for t in InnTheme.allCases { precondition(SkillBook.members(of: t).count == 4, "four guests per synergy") }

        // Lumière counts as 방벽 and 온기 in front, as 불씨 and 발걸음 in the back.
        precondition(JourneyState.has("온기", ["innkeeper", "cook", "hunter"]) && JourneyState.synergies(for: ["tailor", "cook", "innkeeper", "rabbit"]).map(\.name) == ["발걸음"])
        precondition(JourneyState.synergies(for: ["innkeeper", "tailor", "cook", "hunter"]).map(\.name) == ["방벽", "온기"], "she must bridge two groups at once")
        // A crest adds one member to a group that is there, and does nothing for a group that is not.
        precondition(JourneyState.synergies(for: ["innkeeper", "tailor", "hunter"], cards: ["e_wall", "e_step"]).map(\.count) == [3])
        precondition(JourneyState.has("방벽", ["innkeeper", "tailor", "hunter"]) && !JourneyState.has("불씨", ["innkeeper", "tailor", "hunter"]))
        precondition(JourneyState.has("불씨", ["tailor", "cook", "innkeeper", "hunter"]) && !JourneyState.has("방벽", ["tailor", "cook", "innkeeper", "hunter"]))

        // The player picks two of the four for her: always two different ones, the older choice leaves, the row no longer matters.
        let kp = JourneyState(); kp.reset()
        precondition(kp.keeperPick == nil && SkillBook.themes("innkeeper", front: true) == [.wall, .warm])
        kp.pickKeeper(.wall, front: true); precondition(kp.keeperPick == nil, "already hers")
        kp.pickKeeper(.ember, front: true); precondition(kp.keeperPick == [.warm, .ember])
        kp.pickKeeper(.step, front: true); precondition(kp.keeperPick == [.ember, .step] && SkillBook.themes("innkeeper", front: true) == [.ember, .step])
        precondition(JourneyState.synergies(for: ["innkeeper", "hunter", "witch", "rabbit"]).map(\.count) == [3, 2], "3 and 2 at once")
        kp.reset(); precondition(SkillBook.keeperPick == nil, "a new journey starts without a choice")

        // The giant may stand in the back row now.
        let g = JourneyState()
        g.party = ["innkeeper", "tailor", "giant", "cook"].map { PartyMember(id: $0, hpFrac: 1) }
        g.picking = 1; g.tapSlot(3)
        precondition(g.party.map(\.id) == ["innkeeper", "cook", "giant", "tailor"], "nobody is moved to the front")

        // docs/31 §11: 작은 소망 adds up between nights, then the 소원 opens the bond once.
        let w = JourneyState()
        w.party = [PartyMember(id: "innkeeper", hpFrac: 1), PartyMember(id: "hunter", hpFrac: 1)]
        w.fightEnded(win: true, hp: [:], progress: ["hunter": 3])
        precondition(w.party[1].wish == 3 && !w.party[1].hoped && JourneyState.wishProgress(w.party[1]) == "소망 3/6", "progress must be kept")
        precondition(JourneyState.wishNote(w.party[1]) == "소망 · 스킬 3/6" && JourneyState.wishNote(w.party[0]) == nil, "screens must say what is counted")
        w.fightEnded(win: true, hp: [:], hopes: ["hunter"], progress: ["hunter": 6])
        precondition(w.party[1].hoped && !w.party[1].grown && w.newHopes == ["hunter"] && w.newWishes.isEmpty, "소망 must not open the bond")
        precondition(JourneyState.wishProgress(w.party[1]) == "소원 도전" && w.lastGain == JourneyState.goldGain(night: 1, wishes: 0), "소망 gives no gold")
        w.fightEnded(win: true, hp: [:], wishes: ["hunter"])
        precondition(w.party[1].grown && w.newWishes == ["hunter"] && w.newHopes.isEmpty && JourneyState.wishProgress(w.party[1]) == nil, "bond must open")
        precondition(w.lastGain == JourneyState.goldGain(night: 1, wishes: 1), "소원 gives gold")
        // Nothing opens on a lost night.
        let lost = JourneyState()
        lost.party = [PartyMember(id: "innkeeper", hpFrac: 1), PartyMember(id: "cook", hpFrac: 1, hope: true)]
        lost.fightEnded(win: false, hp: [:], wishes: ["cook"])
        precondition(!lost.party[1].grown && lost.newWishes.isEmpty, "a lost night opens no bond")
        // Late guests have a smaller goal (60% from night 5, 40% from night 9, at least 1).
        precondition([1, 4, 5, 8, 9, 12].map { SkillBook.hopeGoal("hunter", since: $0) } == [6, 6, 4, 4, 2, 2])
        precondition(SkillBook.hopeGoal("ferryman", since: 9) == 1 && SkillBook.hopeText("witch", since: 5) == "한 폭발로 2마리 이상을 2번 맞힌다")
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

        // docs/39 §3: grades, no two cards with the same text, epics at most twice, no epic on the first nights.
        precondition(Set(ShopData.allCards.map(\.text)).count == ShopData.allCards.count && Set(ShopData.allRelics.map(\.text)).count == ShopData.allRelics.count, "two items do the same")
        precondition(ShopData.epics.count == 8 && ShopData.epics.allSatisfy { $0.grade == .epic } && ShopData.allRelics.count == 30)
        for n in 1...12 { precondition(ShopData.odds(night: n).reduce(0, +) == 100, "odds must add up") }
        let full = ["e_bell", "e_table"]
        precondition(!ShopData.offerable(ShopData.card("e_keys")!, guests: [], synergyNames: [], owned: full) && ShopData.offerable(ShopData.card("e_keys")!, guests: [], synergyNames: [], owned: ["e_bell"]))
        let c = JourneyState()
        c.party = ["innkeeper", "tailor", "hunter", "cook"].map { PartyMember(id: $0, hpFrac: 1) }
        for n in 1...11 {
            c.night = n
            for _ in 0..<200 {
                let o = c.makeRewardOptions()
                precondition(o.count == c.rewardCount && Set(o).count == o.count, "reward count")
                precondition(o.contains { ["c_blade", "c_coat", "c_gear"].contains($0) }, "one plain card is always there")
                precondition(o.allSatisfy { ShopData.card($0) != nil || ShopData.relic($0) != nil }, "unknown reward")
                if n <= 3 { precondition(!o.contains { ShopData.card($0)?.grade == .epic }, "epic too early") }
                if n == 4 || n == 8 { precondition(o.contains { (ShopData.card($0)?.grade ?? .common) >= .rare }, "boss night without a 희귀") }
            }
        }

        // docs/39 §4 배웅: gift for the rest of the journey, the newcomer's 소망 is met. Without a bond: half of the progress.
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

        // docs/39 §1 등불: as many as the reputation, spent on longer nights only after the first clear.
        var m = try! JSONDecoder().decode(MetaProgress.self, from: Data("{\"reputation\":340,\"journeys\":3}".utf8))
        precondition(m.lanterns == 340 && !m.openLevel(), "no early stage before the first clear")
        m.record(nightsWon: 12, wishes: 3, cleared: true)
        precondition(m.lanterns == 635 && m.reputation == 635 && m.maxLevel == 1 && m.nextLevelPrice == 300)
        precondition(m.openLevel() && m.lanterns == 335 && m.reputation == 635 && m.maxLevel == 2 && !m.openLevel(), "reputation must not shrink")

        // The books: every guest has three stories, a farewell and a seat; every foe a tip; every timed boss its moves.
        for g in CodexBook.guests {
            precondition(CodexNotes.guests[g.id]?.stories.count == 3 && CodexNotes.guests[g.id]?.seat.isEmpty == false, "no story: " + g.id)
            precondition(g.id == "innkeeper" || !g.farewell.isEmpty, "no farewell: " + g.id)
        }
        for e in CodexBook.foes {
            precondition(!CodexNotes.tip(e).isEmpty, "no tip: " + e.id)
            if e.spec?.isBoss == true { precondition(!CodexNotes.moves(e.id).isEmpty, "no moves: " + e.id) }
        }
        // Lines: 100 for each of the 17, every situation covered, short enough for a bubble, never the same line twice in a row.
        let situations = ["join", "join.again", "join.old", "night", "night.easy", "night.close", "night.down", "night.self", "night.kill", "night.boss", "night.revenge", "night.old", "night.grown",
                          "fight", "fight.boss", "fight.low", "fight.down", "fight.wish", "door", "door.red", "door.rest", "door.mystery", "door.boss", "clear", "lost", "lost.near"]
        for g in CodexBook.guests {
            let rows = InnTalk.book[g.id] ?? [:]
            precondition(rows.values.reduce(0) { $0 + $1.count } == 100, "not 100 lines: " + g.id)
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
