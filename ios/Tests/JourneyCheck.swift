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
        print("Journey rules passed: full-party swap waits for a choice; innkeeper cannot leave; cancel is safe; a guest who left never returns (500 draws).")
    }
}
