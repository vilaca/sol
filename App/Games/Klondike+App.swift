import CoreGraphics
import SolitaireCore

extension Klondike: PlayableGame {
    static var name: String { "Klondike" }

    static var howToPlay: HowToPlay {
        HowToPlay(
            goal: "Move all 52 cards to the four foundations, building each up from Ace to King in one suit.",
            rules: [
                "Seven columns are dealt with one card in the first, two in the second, and so on. Only the top card of each column starts face up.",
                "Build columns down in alternating colours, for example a red 6 on a black 7.",
                "Move a face-up card, together with every card on top of it, onto another column. Turning up a face-down card is automatic.",
                "Only a King can go into an empty column.",
                "Tap the stock to turn cards onto the waste. Only the top waste card can be played. When the stock runs out, tap it to turn the waste over and go again, with no limit.",
                "Deal chooses Draw 1 or Draw 3: how many cards the stock turns over at a time.",
                "Foundations start with an Ace. Add the next card up in the same suit, one card at a time.",
            ]
        )
    }

    static var ruleSettings: [RuleSetting] {
        [
            .picker("Deal", \KlondikeOptions.drawCount, key: "draw", isVariant: true, choices: [
                (1, "Draw 1", "1"),
                (3, "Draw 3", "3"),
            ]),
        ]
    }

    /// Stock, waste and the four foundations above seven columns.
    var board: BoardSpec {
        BoardSpec(columns: Self.tableauCount, spots: [
            PileSpot(.stock, x: 0, y: 0, slot: .symbol("arrow.counterclockwise"), isDropTarget: false),
            PileSpot(.waste, x: 1, y: 0, fan: .right(visible: drawCount), slot: nil, isDropTarget: false),
        ] + (0..<Self.foundationCount).map { PileSpot(.foundation($0), x: CGFloat(3 + $0), y: 0, slot: .text("A")) }
            + (0..<Self.tableauCount).map { PileSpot(.tableau($0), x: CGFloat($0), y: 1, fan: .down, slot: .text("K")) })
    }
}
