import CoreGraphics
import SolitaireCore

extension Yukon: PlayableGame {
    static var name: String { "Yukon" }

    static var howToPlay: HowToPlay {
        HowToPlay(
            goal: HowToPlay.goalFoundationsTopRight,
            layout: [
                "Seven columns hold all 52 cards. There is no stock.",
                "The first column has one card, face up. The others have one to six face-down cards, then five face-up cards below them.",
            ],
            moves: [
                HowToPlay.dragOrTap,
                HowToPlay.alternatingColours,
                HowToPlay.withCardsBelow,
                HowToPlay.kingsOnly,
                HowToPlay.aceToKing,
                HowToPlay.turnsFaceUp,
            ],
            words: [.column, .foundation, .rank]
        )
    }

    /// The four foundations above seven columns.
    var board: BoardSpec {
        BoardSpec(columns: Self.tableauCount, spots: (0..<Self.foundationCount).map { PileSpot(.foundation($0), x: CGFloat(3 + $0), y: 0, slot: .text("A")) }
            + (0..<Self.tableauCount).map { PileSpot(.tableau($0), x: CGFloat($0), y: 1, fan: .down, slot: .text("K")) })
    }
}
