import CoreGraphics
import SolitaireCore

extension FortyThieves: PlayableGame {
    static var name: String { String(localized: "Forty Thieves") }

    static var howToPlay: HowToPlay {
        HowToPlay(
            goal: "Move all 104 cards onto the eight foundations at the top right, from Ace up to King. Each suit has two foundations.",
            layout: [
                "Two decks, 104 cards. Ten columns of four cards, all face up.",
                "The other 64 cards wait face down in the stock at the top left, next to the waste.",
            ],
            moves: [
                HowToPlay.dragOrTap,
                HowToPlay.sameSuit,
                HowToPlay.oneCardAtATime,
                "An empty column accepts any card.",
                HowToPlay.aceToKing,
                "Tap the stock to turn one card onto the waste. The stock goes through only once.",
            ],
            words: [.column, .stock, .waste, .foundation, .rank]
        )
    }

    /// The stock and the waste at the top left, the eight foundations beside them, then ten columns.
    var board: BoardSpec {
        var spots: [PileSpot] = [
            PileSpot(.stock, x: 0, y: 0, isDropTarget: false),
            PileSpot(.waste, x: 1, y: 0, isDropTarget: false),
        ]
        for i in 0..<Self.foundationCount { spots.append(PileSpot(.foundation(i), x: CGFloat(2 + i), y: 0, slot: .text("A"))) }
        for i in 0..<Self.tableauCount { spots.append(PileSpot(.tableau(i), x: CGFloat(i), y: 1, fan: .down)) }
        return BoardSpec(
            columns: Self.tableauCount,
            heightInCards: 6,
            spots: spots
        )
    }
}
