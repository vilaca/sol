import CoreGraphics
import SolitaireCore

extension Pyramid: PlayableGame {
    static var name: String { String(localized: "Pyramid") }

    static var howToPlay: HowToPlay {
        HowToPlay(
            goal: "Clear the pyramid by removing cards in pairs that add up to 13. A King is worth 13, so it goes on its own.",
            layout: [
                "Twenty-eight cards are dealt face up in a pyramid of seven rows. Each card above the bottom row is partly covered by two cards of the row below.",
                "The other 24 cards wait face down in the stock at the bottom left, next to the waste. Removed cards go to the pile at the bottom right.",
            ],
            moves: [
                "Cards count by rank: Ace 1, Jack 11, Queen 12 and King 13.",
                "Tap two free cards that add up to 13 to remove them: a 6 and a 7, or a Jack and a 2. You can also drag one onto the other.",
                "Tap a free King to remove it.",
                "Tap the stock to turn a card onto the waste. The card on top of the waste can pair with a free card.",
            ],
            options: [
                "Recycle the waste (in Settings): how many times you can turn the waste back over into a new stock once the stock is empty: Never, Once, Twice or Always. Twice is the default.",
            ],
            words: [.freeCard, .stock, .waste, .rank]
        )
    }

    static var ruleSettings: [RuleSetting] {
        [
            .picker(
                "Recycle the waste", \PyramidOptions.recycles, key: "recycle",
                choices: [(0, "Never", "never"), (1, "Once", "once"), (2, "Twice", "twice"), (-1, "Always", "always")]
            ),
        ]
    }

    /// Seven rows overlapping by half a card, then the stock, the waste and the foundation below. Cards leave
    /// their position empty, so positions draw no outline.
    var board: BoardSpec {
        BoardSpec(
            columns: Self.rowCount,
            heightInCards: 5.2,
            spots: [
                PileSpot(.stock, x: 0.5, y: 4, isDropTarget: false),
                PileSpot(.waste, x: 1.5, y: 4),
                PileSpot(.foundation(0), x: 5, y: 4),
            ] + (0..<Self.positionCount).map { position in
                let place = Self.coordinates(of: position)
                return PileSpot(.tableau(position), x: CGFloat(place.x), y: CGFloat(place.row) * 0.5, slot: nil)
            }
        )
    }

    /// "Row 3, card 2": the row counts from the top, the card from the left.
    func spokenName(of pile: Pile) -> String {
        guard case .tableau(let position) = pile else { return Speech.pileName(pile) }
        return String(localized: "Row \(Self.row(of: position) + 1), card \(Self.column(of: position) + 1)")
    }
}
