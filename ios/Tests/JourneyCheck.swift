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
            precondition(!j.visitors.contains("innkeeper"), "innkeeper offered as a guest")
            precondition(Set(j.visitors).isDisjoint(with: Set(j.party.map(\.id))), "party member offered again")
        }
        // Pool sanity: 16 guests, innkeeper not among them.
        precondition(JourneyState.guestPool.count == 16 && !JourneyState.guestPool.contains("innkeeper"))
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

        // Wish progress is kept between nights and the bond opens once.
        let w = JourneyState()
        w.party = [PartyMember(id: "innkeeper", hpFrac: 1), PartyMember(id: "hunter", hpFrac: 1)]
        w.fightEnded(win: true, hp: [:], wishes: [], progress: ["hunter": 3])
        precondition(w.party[1].wish == 3 && !w.party[1].grown && JourneyState.wishProgress(w.party[1]) == "3/5", "progress must be kept")
        w.fightEnded(win: true, hp: [:], wishes: ["hunter"], progress: ["hunter": 5])
        precondition(w.party[1].grown && w.newWishes == ["hunter"] && JourneyState.wishProgress(w.party[1]) == nil, "bond must open")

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
