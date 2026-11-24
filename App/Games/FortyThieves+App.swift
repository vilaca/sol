import CoreGraphics
import SolitaireCore

extension FortyThieves: PlayableGame {
    static var name: String { String(localized: "Forty Thieves") }

    static var howToPlay: HowToPlay {
        HowToPlay(
            goal: "Move all 104 cards from two decks onto the eight foundations, building each suit up from Ace to King.",
            rules: [
                "Ten columns start with four face-up cards each. The rest of the cards wait in the stock.",
                "Only the top card of a column or of the waste can be moved. Move one card at a time.",
                "Build columns down in the same suit, for example the 6 of hearts on the 7 of hearts.",
                "An empty column accepts any card.",
                "Aces start the eight foundations. Build each one up in its suit, from Ace to King.",
                "Tap the stock to turn one card onto the waste. You go through the stock only once, so the waste is never turned over again.",
            ]
        )
    }

    /// The stock and the waste at the top left, the eight foundations beside them, then ten columns.
    var board: BoardSpec {
        BoardSpec(
            columns: Self.tableauCount,
            heightInCards: 6,
            spots: [
                PileSpot(.stock, x: 0, y: 0, isDropTarget: false),
                PileSpot(.waste, x: 1, y: 0, isDropTarget: false),
            ] + (0..<Self.foundationCount).map { PileSpot(.foundation($0), x: CGFloat(2 + $0), y: 0, slot: .text("A")) }
                + (0..<Self.tableauCount).map { PileSpot(.tableau($0), x: CGFloat($0), y: 1, fan: .down) }
        )
    }
}
