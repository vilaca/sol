import CoreGraphics
import SolitaireCore

extension Golf: PlayableGame {
    static var name: String { String(localized: "Golf") }

    static var howToPlay: HowToPlay {
        HowToPlay(
            goal: "Clear all seven columns by moving every card to the waste.",
            rules: [
                "Seven columns of five cards are dealt face up. One card starts the waste and the rest form the stock.",
                "Only the top card of a column can be played.",
                "Move a top card to the waste when it is one rank higher or lower than the waste’s top card. Suit does not matter.",
                "When nothing fits, turn a card from the stock onto the waste.",
                "The stock goes through once, with no redeal. You are stuck when no card fits and the stock is empty.",
                "Wrap King and Ace is off by default. Turn it on to let a King and an Ace count as neighbours.",
            ]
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
