import CoreGraphics
import SolitaireCore

extension FreeCell: PlayableGame {
    static var name: String { "FreeCell" }

    static var howToPlay: HowToPlay {
        HowToPlay(
            goal: "Move all 52 cards to the four foundations, building each up from Ace to King in one suit.",
            rules: [
                "All cards are dealt face up into eight columns.",
                "Build columns down in alternating colours, for example a red 6 on a black 7.",
                "The four free cells each hold one card. Park a card there to get it out of the way, and take it back whenever it fits.",
                "You can move several cards at once if they form a run down in alternating colours. The longer run you can move, the more free cells and empty columns you have.",
                "Any card or run can go into an empty column.",
                "Foundations start with an Ace. Add the next card up in the same suit, one card at a time. A card on a foundation stays there.",
            ]
        )
    }

    // No rule options yet. One would be a stored property in `FreeCellOptions` plus a line here, e.g.
    // `[.toggle("Empty columns take kings only", \FreeCellOptions.kingsOnly, key: "kings")]`.

    /// Four free cells and four foundations above eight columns.
    var board: BoardSpec {
        BoardSpec(columns: Self.tableauCount, spots: (0..<Self.cellCount).map { PileSpot(.cell($0), x: CGFloat($0), y: 0) }
            + (0..<Self.foundationCount).map { PileSpot(.foundation($0), x: CGFloat(4 + $0), y: 0, slot: .text("A")) }
            + (0..<Self.tableauCount).map { PileSpot(.tableau($0), x: CGFloat($0), y: 1, fan: .down) })
    }
}
