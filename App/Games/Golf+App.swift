import CoreGraphics
import SolitaireCore

extension Golf: PlayableGame {
    static var name: String { String(localized: "Golf") }

    static var howToPlay: HowToPlay {
        HowToPlay(
            goal: "Clear all seven columns by moving every card onto the waste, below them.",
            layout: [
                "Seven columns of five cards, all face up, across the top.",
                "Below them, in the middle, are the stock, with the other 16 cards face down, and the waste, which starts with one card.",
            ],
            moves: [
                "Tap the last card of a column to move it onto the waste.",
                HowToPlay.fitsOnWaste,
                HowToPlay.drawWhenStuck,
                HowToPlay.stockOnce,
            ],
            options: [
                "Wrap King and Ace (in Settings): when on, a King and an Ace count as neighbours, so either can go on the other. Off by default.",
            ],
            words: [.column, .stock, .clearingWaste, .rank]
        )
    }

    static var ruleSettings: [RuleSetting] {
        [.toggle("Wrap King and Ace", \GolfOptions.wrapsKingAndAce, key: "wrap")]
    }

    /// Seven columns with the stock and the waste centred below them. Only the waste takes drops.
    var board: BoardSpec {
        BoardSpec(
            columns: Self.tableauCount,
            heightInCards: 4.2,
            spots: [
                PileSpot(.stock, x: 2.5, y: 2.6, isDropTarget: false),
                PileSpot(.waste, x: 3.5, y: 2.6),
            ] + (0..<Self.tableauCount).map { PileSpot(.tableau($0), x: CGFloat($0), y: 0, fan: .down, slot: nil, isDropTarget: false) }
        )
    }
}
