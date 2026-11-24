import CoreGraphics
import SolitaireCore

extension BakersDozen: PlayableGame {
    static var name: String { "Baker's Dozen" }

    static var howToPlay: HowToPlay {
        HowToPlay(
            goal: "Move all 52 cards to the four foundations, building each up from Ace to King in one suit.",
            rules: [
                "All 52 cards are dealt face up into thirteen columns of four. Kings start at the bottom of their column.",
                "Only the top card of a column can move, one card at a time.",
                "Build columns down in rank, in any suit. A 7 can go on any 8.",
                "Foundations start with an Ace and build up in the same suit.",
                "An empty column stays empty. Nothing can be placed in it.",
                "There is no stock and no redeal, so plan ahead to free the cards you need.",
            ]
        )
    }

    /// The four foundations above thirteen columns, laid out as two rows (7 + 6) so the cards stay big enough.
    /// Empty columns draw nothing: they stay empty.
    var board: BoardSpec {
        BoardSpec(
            columns: 7,
            heightInCards: 6.5,
            spots: (0..<Self.foundationCount).map { PileSpot(.foundation($0), x: CGFloat(1.5 + Double($0)), y: 0, slot: .text("A")) }
                + (0..<7).map { PileSpot(.tableau($0), x: CGFloat($0), y: 1, fan: .down, slot: nil) }
                + (7..<Self.tableauCount).map { PileSpot(.tableau($0), x: CGFloat($0 - 7) + 0.5, y: 2.6, fan: .down, slot: nil) }
        )
    }
}
