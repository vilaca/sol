import CoreGraphics
import SolitaireCore

extension Spider: PlayableGame {
    static var name: String { String(localized: "Spider") }

    static var howToPlay: HowToPlay {
        HowToPlay(
            goal: "Build ten columns down from King to Ace, and clear all eight runs of one suit.",
            rules: [
                "The game uses two decks of cards in ten columns. Only the last card of each column starts face up.",
                "Suits: choose 1, 2 or 4 suits. With fewer suits the game is easier. Each choice has its own statistics.",
                "Place a card on a card of the next higher rank, in any suit. A face-down card turns up when it is uncovered.",
                "You can move several cards at once only when they are in the same suit and in order, going down.",
                "An empty column accepts any card or run. A full run of one suit from King down to Ace leaves the board by itself.",
                "Tap the stock to deal one card face up onto every column. You cannot deal while a column is empty.",
                "You win when all eight runs have been removed.",
            ]
        )
    }

    /// One, two or four suits: a variant, so each gets its own New-menu entry and statistics.
    static var ruleSettings: [RuleSetting] {
        [.picker("Suits", \SpiderOptions.suits, key: "suits", isVariant: true, choices: [(1, "1 suit", "1"), (2, "2 suits", "2"), (4, "4 suits", "4")])]
    }

    /// The stock at the top left and the eight foundations along the top right, above ten columns.
    var board: BoardSpec {
        BoardSpec(
            columns: Self.tableauCount,
            heightInCards: 6,
            spots: [PileSpot(.stock, x: 0, y: 0, isDropTarget: false)]
                + (0..<Self.foundationCount).map { PileSpot(.foundation($0), x: CGFloat(2 + $0), y: 0, slot: .text("K"), isDropTarget: false) }
                + (0..<Self.tableauCount).map { PileSpot(.tableau($0), x: CGFloat($0), y: 1, fan: .down) }
        )
    }
}
