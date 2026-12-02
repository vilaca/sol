import CoreGraphics
import SolitaireCore

extension Spider: PlayableGame {
    static var name: String { String(localized: "Spider") }

    static var howToPlay: HowToPlay {
        HowToPlay(
            goal: "Build eight complete runs, each from King down to Ace in one suit. Each finished run moves to a foundation at the top right by itself.",
            layout: [
                "Two decks, 104 cards, in ten columns: six cards in each of the first four, five in the others. Only the last card of each column is face up.",
                "The other 50 cards wait face down in the stock at the top left.",
            ],
            moves: [
                HowToPlay.dragOrTap,
                HowToPlay.anySuit,
                "You can move several cards together only if they form a run in one suit: the 8, 7 and 6 of spades.",
                "Any card, or any run in one suit, can go into an empty column.",
                "Tap the stock to deal one card face up onto every column. You cannot deal while a column is empty.",
                HowToPlay.turnsFaceUp,
            ],
            options: [
                "1 suit, 2 suits or 4 suits (in New): how many suits the cards come in. 1 suit is all spades, 2 suits are spades and hearts. More suits are harder. 1 suit is the default.",
            ],
            words: [
                .column,
                .run,
                HowToPlay.Word(term: "Stock", meaning: "The face-down pile of cards not yet in play. Tap it to deal a new row, one card onto every column."),
                .runFoundation,
                .rank,
            ]
        )
    }

    /// One, two or four suits: a variant, so each gets its own New-menu entry and statistics.
    static var ruleSettings: [RuleSetting] {
        [.picker("Suits", \SpiderOptions.suits, key: "suits", isVariant: true, choices: [(1, "1 suit", "1"), (2, "2 suits", "2"), (4, "4 suits", "4")])]
    }

    /// The stock at the top left and the eight foundations along the top right, above ten columns.
    var board: BoardSpec {
        var spots: [PileSpot] = [PileSpot(.stock, x: 0, y: 0, isDropTarget: false)]
        for i in 0..<Self.foundationCount { spots.append(PileSpot(.foundation(i), x: CGFloat(2 + i), y: 0, slot: .text("K"), isDropTarget: false)) }
        for i in 0..<Self.tableauCount { spots.append(PileSpot(.tableau(i), x: CGFloat(i), y: 1, fan: .down)) }
        return BoardSpec(columns: Self.tableauCount, heightInCards: 6, spots: spots)
    }
}
