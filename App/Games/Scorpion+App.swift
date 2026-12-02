import CoreGraphics
import SolitaireCore

extension Scorpion: PlayableGame {
    static var name: String { String(localized: "Scorpion") }

    static var howToPlay: HowToPlay {
        HowToPlay(
            goal: "Build four complete runs, each from King down to Ace in one suit. Each finished run moves to a foundation at the top right by itself.",
            layout: [
                "Seven columns of seven cards. In the first four columns, the first three cards are face down. All the other cards are face up.",
                "The last three cards wait face down in the reserve at the top left.",
            ],
            moves: [
                HowToPlay.dragOrTap,
                HowToPlay.sameSuit,
                HowToPlay.withCardsBelow,
                HowToPlay.kingsOnly,
                "Tap the reserve to deal its three cards face up, one onto each of the first three columns, even an empty one.",
                HowToPlay.turnsFaceUp,
            ],
            words: [
                .column,
                .run,
                .runFoundation,
                HowToPlay.Word(term: "Reserve", meaning: "Cards kept aside face down at the start, to be dealt later."),
                .rank,
            ]
        )
    }

    /// The reserve (the stock) and the four foundations above seven columns.
    var board: BoardSpec {
        var spots: [PileSpot] = [PileSpot(.stock, x: 0, y: 0, slot: .blank, isDropTarget: false)]
        for i in 0..<Self.foundationCount { spots.append(PileSpot(.foundation(i), x: CGFloat(3 + i), y: 0, slot: .text("K"), isDropTarget: false)) }
        for i in 0..<Self.tableauCount { spots.append(PileSpot(.tableau(i), x: CGFloat(i), y: 1, fan: .down, slot: .text("K"))) }
        return BoardSpec(columns: Self.tableauCount, spots: spots)
    }
}
