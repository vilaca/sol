import CoreGraphics
import SolitaireCore

extension EightOff: PlayableGame {
    static var name: String { "Eight Off" }

    static var howToPlay: HowToPlay {
        HowToPlay(
            goal: "Move all 52 cards to the four foundations, building each up from Ace to King in one suit.",
            rules: [
                "Cards are dealt face up: six in each of eight columns, and four in the eight free cells.",
                "Each free cell holds one card. Park a card there to free the card beneath it.",
                "Build columns down in rank and in the same suit.",
                "You can move a run of cards in the same suit together, as far as your free cells and empty columns allow.",
                "Foundations start with an Ace and build up in the same suit.",
                "In the Empty columns setting, Kings only lets just a King or a run led by a King into an empty column. Any card lets any card or run in.",
            ]
        )
    }

    static var ruleSettings: [RuleSetting] {
        [.picker("Empty columns", \EightOffOptions.anyCardInEmptyColumn, key: "empty", choices: [(false, "Kings only", "kings"), (true, "Any card", "any")])]
    }

    /// Eight free cells in the top row, the four foundations centred below them, then eight columns.
    var board: BoardSpec {
        BoardSpec(
            columns: Self.tableauCount,
            heightInCards: 6.5,
            spots: (0..<Self.cellCount).map { PileSpot(.cell($0), x: CGFloat($0), y: 0) }
                + (0..<Self.foundationCount).map { PileSpot(.foundation($0), x: CGFloat(2 + $0), y: 1, slot: .text("A")) }
                + (0..<Self.tableauCount).map { PileSpot(.tableau($0), x: CGFloat($0), y: 2, fan: .down) }
        )
    }
}
