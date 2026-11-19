import CoreGraphics
import SolitaireCore

extension Klondike: PlayableGame {
    static var name: String { "Klondike" }

    static var howToPlay: HowToPlay {
        HowToPlay(
            goal: HowToPlay.goalFoundationsTopRight,
            layout: [
                "Seven columns: the first has one card, the second two, and so on up to seven. Only the last card of each column is face up.",
                "The other 24 cards wait face down in the stock at the top left. The waste is next to it.",
            ],
            moves: [
                HowToPlay.dragOrTap,
                HowToPlay.alternatingColours,
                "You can move a face-up card together with all the cards below it.",
                HowToPlay.kingsOnly,
                HowToPlay.aceToKing,
                "Tap the stock to turn cards onto the waste. When the stock is empty, tap it to turn the waste back over and go through again, as often as you like.",
                HowToPlay.turnsFaceUp,
            ],
            options: [
                "Draw 1 or Draw 3 (in New): how many cards a tap on the stock turns over. Draw 3 is harder. Draw 1 is the default.",
            ],
            words: [.column, .stock, .waste, .foundation, .rank]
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
        var spots: [PileSpot] = [
            PileSpot(.stock, x: 0, y: 0, slot: .symbol("arrow.counterclockwise"), isDropTarget: false),
            PileSpot(.waste, x: 1, y: 0, fan: .right(visible: drawCount), slot: nil, isDropTarget: false),
        ]
        for i in 0..<Self.foundationCount { spots.append(PileSpot(.foundation(i), x: CGFloat(3 + i), y: 0, slot: .text("A"))) }
        for i in 0..<Self.tableauCount { spots.append(PileSpot(.tableau(i), x: CGFloat(i), y: 1, fan: .down, slot: .text("K"))) }
        return BoardSpec(columns: Self.tableauCount, spots: spots)
    }
}
