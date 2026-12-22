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
        // The first three guests are always three different people, and never the dragon.
        for _ in 0..<500 {
            j.reset()
            precondition(j.visitors.count == 3 && Set(j.visitors).count == 3, "same first guest twice")
            precondition(!j.visitors.contains("dragon") && !j.visitors.contains("innkeeper"), "wrong first guest")
        }
        // docs/31: tables are complete and every guest belongs to exactly one synergy with four members.
        for id in JourneyState.guestPool {
            precondition(SkillBook.skill(id, front: true) != nil && SkillBook.wishes[id] != nil && SkillBook.bonds[id] != nil, "missing skill, wish or bond: " + id)
            precondition(SkillBook.theme(id, front: true) != nil && SkillBook.theme(id, front: true) == SkillBook.theme(id, front: false), "synergy must not depend on the row: " + id)
        }
        for t in InnTheme.allCases { precondition(SkillBook.members(of: t).count == 4, "four guests per synergy") }

        // Lumière counts as 방벽 in front and as 불씨 in the back.
        precondition(JourneyState.has("방벽", ["innkeeper", "tailor", "hunter"]) && !JourneyState.has("불씨", ["innkeeper", "tailor", "hunter"]))
        precondition(JourneyState.has("불씨", ["tailor", "cook", "innkeeper", "hunter"]) && !JourneyState.has("방벽", ["tailor", "cook", "innkeeper", "hunter"]))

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
        for id in JourneyState.guestPool + ["innkeeper"] { precondition(ShopData.card("gc_" + id)?.live == true, "no skill card: " + id) }
        print("Journey rules passed: full-party swap waits for a choice; innkeeper cannot leave; cancel is safe; a guest who left never returns (500 draws).")
    }
}
