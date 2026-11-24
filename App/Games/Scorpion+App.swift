import CoreGraphics
import SolitaireCore

extension Scorpion: PlayableGame {
    static var name: String { String(localized: "Scorpion") }

    static var howToPlay: HowToPlay {
        HowToPlay(
            goal: "Build four complete runs from King down to Ace, each in one suit. Each finished run moves to a foundation by itself.",
            rules: [
                "Seven columns of seven cards are dealt. The first four have three face-down cards, and the rest start face up. Three cards stay in the reserve.",
                "Build columns down in the same suit, for example the 6 of hearts on the 7 of hearts.",
                "Move any face-up card, together with every card on top of it, onto a card one rank higher in the same suit. The cards you move do not need to form a run.",
                "Only a King can go into an empty column.",
                "Tap the reserve once to deal one card face up onto each of the first three columns.",
                "When a column holds a King down to an Ace in one suit, it moves to a foundation automatically. Turning up a face-down card is automatic.",
            ]
        )
    }

    /// The reserve (the stock) and the four foundations above seven columns.
    var board: BoardSpec {
        BoardSpec(columns: Self.tableauCount, spots: [
            PileSpot(.stock, x: 0, y: 0, slot: .blank, isDropTarget: false),
        ] + (0..<Self.foundationCount).map { PileSpot(.foundation($0), x: CGFloat(3 + $0), y: 0, slot: .text("K"), isDropTarget: false) }
            + (0..<Self.tableauCount).map { PileSpot(.tableau($0), x: CGFloat($0), y: 1, fan: .down, slot: .text("K")) })
    }
}
