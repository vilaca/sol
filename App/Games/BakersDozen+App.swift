import CoreGraphics
import SolitaireCore

extension BakersDozen: PlayableGame {
    static var name: String { "Baker's Dozen" }

    static var howToPlay: HowToPlay {
        HowToPlay(
            goal: "Move all 52 cards onto the four foundations at the top, one suit on each, from Ace up to King.",
            layout: [
                "All 52 cards are dealt face up into thirteen columns of four: seven columns in the upper row and six in the lower row.",
                "Kings are always dealt first in their column, so they never cover another card.",
            ],
            moves: [
                HowToPlay.dragOrTap,
                HowToPlay.anySuit,
                HowToPlay.oneCardAtATime,
                "An empty column stays empty: no card can go into it.",
                HowToPlay.aceToKing,
                "There is no stock, so plan ahead to free the cards you need.",
            ],
            words: [.column, .foundation, .rank]
        )
    }

    /// The four foundations above thirteen columns, laid out as two rows (7 + 6) so the cards stay big enough.
    /// Empty columns draw nothing: they stay empty.
    var board: BoardSpec {
        var spots: [PileSpot] = []
        for i in 0..<Self.foundationCount { spots.append(PileSpot(.foundation(i), x: CGFloat(1.5 + Double(i)), y: 0, slot: .text("A"))) }
        for i in 0..<7 { spots.append(PileSpot(.tableau(i), x: CGFloat(i), y: 1, fan: .down, slot: nil)) }
        for i in 7..<Self.tableauCount { spots.append(PileSpot(.tableau(i), x: CGFloat(i - 7) + 0.5, y: 2.6, fan: .down, slot: nil)) }
        return BoardSpec(columns: 7, heightInCards: 6.5, spots: spots)
    }
}
