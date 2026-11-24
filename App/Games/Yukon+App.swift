import CoreGraphics
import SolitaireCore

extension Yukon: PlayableGame {
    static var name: String { "Yukon" }

    static var howToPlay: HowToPlay {
        HowToPlay(
            goal: "Move all 52 cards to the four foundations, building each up from Ace to King in one suit.",
            rules: [
                "Seven columns are dealt, with no stock. The first holds one face-up card. Each other column holds some face-down cards, then five face-up cards.",
                "Build columns down in alternating colours, for example a red 6 on a black 7.",
                "Move any face-up card, together with every card on top of it, onto a card one rank higher in the opposite colour. The cards you move do not need to form a run.",
                "Only a King can go into an empty column.",
                "Turning up a face-down card is automatic.",
                "Foundations start with an Ace. Add the next card up in the same suit, one card at a time.",
            ]
        )
    }

    /// The four foundations above seven columns.
    var board: BoardSpec {
        BoardSpec(columns: Self.tableauCount, spots: (0..<Self.foundationCount).map { PileSpot(.foundation($0), x: CGFloat(3 + $0), y: 0, slot: .text("A")) }
            + (0..<Self.tableauCount).map { PileSpot(.tableau($0), x: CGFloat($0), y: 1, fan: .down, slot: .text("K")) })
    }
}
