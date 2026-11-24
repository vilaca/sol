import CoreGraphics
import SolitaireCore

extension Pyramid: PlayableGame {
    static var name: String { String(localized: "Pyramid") }

    static var howToPlay: HowToPlay {
        HowToPlay(
            goal: "Remove all the cards from the pyramid by pairing cards that add up to 13.",
            rules: [
                "The pyramid has seven rows of face-up cards. A card is free once no card overlaps it from the row below.",
                "Cards count by rank: Ace 1, Jack 11, Queen 12 and King 13.",
                "Tap a free king to remove it. For any other card, drag a free card onto another free card, or onto the top card of the waste, when their ranks add up to 13.",
                "Tap the stock to turn one card onto the waste. Only the top card of the waste can be used.",
                "Recycle the waste: when the stock is empty, the waste can be turned over to make a new stock. You can choose never, once, twice or always.",
                "You win when the whole pyramid is cleared.",
            ]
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
