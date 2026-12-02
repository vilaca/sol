import CoreGraphics
import SolitaireCore

extension EightOff: PlayableGame {
    static var name: String { "Eight Off" }

    static var howToPlay: HowToPlay {
        HowToPlay(
            goal: "Move all 52 cards onto the four foundations below the free cells, one suit on each, from Ace up to King.",
            layout: [
                "All 52 cards are dealt face up: six to each of the eight columns, and one to each of the first four free cells.",
                "The eight free cells run along the top, above the foundations.",
            ],
            moves: [
                HowToPlay.dragOrTap,
                HowToPlay.sameSuit,
                HowToPlay.parkInFreeCell,
                "You can move a run in one suit together. It can have one more card than you have empty free cells. With Any card, empty columns let it be longer still.",
                "By default, only a King, or a run that starts with a King, can go into an empty column.",
                HowToPlay.aceToKing,
            ],
            options: [
                "Empty columns (in Settings): Kings only, the default, or Any card, which lets any card or run into an empty column.",
            ],
            words: [.column, .freeCell, .run, .foundation, .rank]
        )
    }

    static var ruleSettings: [RuleSetting] {
        [.picker("Empty columns", \EightOffOptions.anyCardInEmptyColumn, key: "empty", choices: [(false, "Kings only", "kings"), (true, "Any card", "any")])]
    }

    /// Eight free cells in the top row, the four foundations centred below them, then eight columns.
    var board: BoardSpec {
        var spots: [PileSpot] = []
        for i in 0..<Self.cellCount { spots.append(PileSpot(.cell(i), x: CGFloat(i), y: 0)) }
        for i in 0..<Self.foundationCount { spots.append(PileSpot(.foundation(i), x: CGFloat(2 + i), y: 1, slot: .text("A"))) }
        for i in 0..<Self.tableauCount { spots.append(PileSpot(.tableau(i), x: CGFloat(i), y: 2, fan: .down)) }
        return BoardSpec(columns: Self.tableauCount, heightInCards: 6.5, spots: spots)
    }
}
