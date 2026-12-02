/// A game whose own hint is a rule of thumb: quick, and good at picking the move that helps most, but it leaves
/// some legal moves out on purpose (splitting a run, parking a card in the last free cell, taking a card back
/// off a foundation, …) so that following it doesn't go round in circles. So "no quick hint" doesn't mean
/// "no way on".
///
/// Such a game gets `hint` and `isStuck` from here. When the quick hint gets nowhere, a search over every legal
/// move (draws included) looks for a position that makes progress; the game is stuck only when every position
/// the search can reach has been looked at and none does.
public protocol QuickHinting: SolitaireGame {
    /// The most useful move by the game's rules of thumb, `.draw` when only the stock can help, or `nil` when
    /// none of the moves it considers helps.
    var quickHint: Hint? { get }

    /// Whether a card can come back off a foundation onto a column (Klondike, Yukon). Default: `false`.
    static var foundationCardsComeBack: Bool { get }

    /// Whether it makes no difference which column holds which cards, so that two positions that only swap
    /// columns play the same. Default: `true`.
    var columnsAreInterchangeable: Bool { get }

    /// What trying one move costs the search, against its budget (`lookaheadBudget`), for a game whose
    /// `canMove` is slower than most. Default: 1.
    static var costOfTryingAMove: Int { get }
}

extension QuickHinting {
    public static var foundationCardsComeBack: Bool { false }
    public var columnsAreInterchangeable: Bool { true }
    public static var costOfTryingAMove: Int { 1 }

    /// The quick hint, while following it gets somewhere. Otherwise the first step towards progress found by
    /// searching every legal move: there the quick hint has nothing to say, would only shuffle cards around, or
    /// would undo the step the search took a move ago. When the search finds no progress either, it is the quick
    /// hint all the same. `nil` only when the game is won or stuck.
    ///
    /// So following the hint doesn't go round in circles: a quick hint followed here gets to progress, and the
    /// search steps head for the nearest position that makes progress, one step closer each time. The exception
    /// is a search that runs out of positions to look at first: then the hint is the quick hint, or else just a
    /// legal move.
    public var hint: Hint? {
        guard !isWon else { return nil }
        let quick = quickHint
        if quick != nil, quickHintMakesHeadway { return quick }
        let search = lookahead()
        if case .wayOn(let step) = search { return step }
        return quick ?? search.step
    }

    /// No quick hint, and nothing the legal moves can reach makes progress. When the search runs out of positions
    /// to look at before it can tell, the game counts as not stuck: a missed dead end costs the player a tap on
    /// New Game, a false one costs them a game they could have won.
    public var isStuck: Bool {
        !isWon && quickHint == nil && lookahead() == .deadEnd
    }

    /// Whether following the quick hint from here wins or makes progress (see `Progress`) within `quickHintReach`
    /// moves, without coming back to a position it has been in. When it is still going after that many moves,
    /// it is trusted.
    var quickHintMakesHeadway: Bool {
        let start = Progress(self)
        var game = self
        var seen: Set<[UInt8]> = [stateKey]
        for _ in 0..<quickHintReach {
            guard let quick = game.quickHint, let next = game.after(quick) else { return false }
            if next.isWon || Progress(next).isAhead(of: start) { return true }
            guard seen.insert(next.stateKey).inserted else { return false }
            game = next
        }
        return true
    }

    /// The position after a step, or `nil` if it isn't legal.
    func after(_ step: Hint) -> Self? {
        var next = self
        switch step {
        case .move(let move): return next.apply(move) ? next : nil
        case .draw: return next.draw() ? next : nil
        }
    }
}

extension Hint {
    var isFromFoundation: Bool {
        if case .move(let move) = self { move.from.isFoundation } else { false }
    }
}

/// What a search over every legal move found.
enum Lookahead: Equatable {
    /// A position that makes progress is in reach, and this is the first step towards it.
    case wayOn(Hint)
    /// Every position in reach was looked at and none makes progress, so the game can't be won.
    case deadEnd
    /// The search gave up before it could tell; this is a legal step.
    case undecided(Hint)

    var step: Hint? {
        switch self {
        case .wayOn(let step), .undecided(let step): step
        case .deadEnd: nil
        }
    }
}

/// How much work the search may do before it gives up: `costOfTryingAMove` per move it tries, legal or not, and
/// `lookaheadCostPerPosition` more per position a legal one leads to. Spent in full, that takes 10 to 20 ms in a
/// release build on a Mac (`LookaheadTimingTests` prints it).
let lookaheadBudget = 300_000
let lookaheadCostPerPosition = 30

/// How many moves of the quick hint `hint` plays ahead to see whether it gets anywhere.
let quickHintReach = 50

extension QuickHinting {
    /// A breadth-first search over every legal move, draws included, for a position that makes progress (see
    /// `Progress`) or wins. Positions already seen are skipped, so shuffling cards back and forth costs nothing.
    ///
    /// A dead end is sound however progress is defined: a game that can still be won can reach the win, which
    /// always counts, and a dead end is reported only after every reachable position was looked at. (The moves
    /// `steps` leaves out and the positions `stateKey` takes for the same make no difference to that.) Progress
    /// only lets the search stop early.
    func lookahead(budget: Int = lookaheadBudget) -> Lookahead {
        let start = Progress(self)
        var seen: Set<[UInt8]> = [stateKey]
        var queue: [(game: Self, first: Hint)] = []
        var head = 0
        var work = 0
        func isGoal(_ game: Self) -> Bool {
            game.isWon || Progress(game).isAhead(of: start)
        }

        let firstSteps = steps(work: &work)
        for (step, next) in firstSteps where seen.insert(next.stateKey).inserted {
            if isGoal(next) { return .wayOn(step) }
            queue.append((next, step))
        }
        // Should the search give up, a step that doesn't take a card off a foundation, if there is one.
        guard let fallback = (firstSteps.first { !$0.step.isFromFoundation } ?? firstSteps.first)?.step else { return .deadEnd }
        while head < queue.count {
            if work > budget { return .undecided(fallback) }
            let (game, first) = queue[head]
            head += 1
            for (_, next) in game.steps(work: &work) where seen.insert(next.stateKey).inserted {
                if isGoal(next) { return .wayOn(first) }
                queue.append((next, first))
            }
        }
        return .deadEnd
    }

    /// Every legal move and draw from here, with the position it leads to. Moves that can't change anything
    /// that matters are left out: a card between free cells or between foundations, a whole column into an empty
    /// one, and the same card into a second empty column or cell. Adds the work done to `work`.
    func steps(work: inout Int) -> [(step: Hint, next: Self)] {
        var result: [(step: Hint, next: Self)] = []
        let piles = piles
        for source in piles where source != .stock {
            for index in cards(in: source).indices where canPickUp(from: source, at: index) {
                var triedEmptyColumn = false
                var triedEmptyCell = false
                for destination in piles where destination != source {
                    if source.isFoundation && destination.isFoundation || source.isCell && destination.isCell { continue }
                    let isEmpty = cards(in: destination).isEmpty
                    if isEmpty, destination.isTableau, triedEmptyColumn || (source.isTableau && index == 0) { continue }
                    if isEmpty, destination.isCell, triedEmptyCell { continue }
                    work += Self.costOfTryingAMove
                    var next = self
                    guard next.move(from: source, at: index, to: destination) else { continue }
                    if isEmpty, destination.isTableau { triedEmptyColumn = true }
                    if isEmpty, destination.isCell { triedEmptyCell = true }
                    result.append((.move(Move(from: source, index: index, to: destination)), next))
                }
            }
        }
        var drawn = self
        if drawn.draw() { result.append((.draw, drawn)) }
        work += (result.count + 1) * lookaheadCostPerPosition
        return result
    }

    /// The position as bytes, for telling positions apart: every card's suit, rank and whether it is face up,
    /// pile by pile. Free cells are sorted, since which cell holds a card makes no difference, and so are the
    /// columns when `columnsAreInterchangeable`. Copies of a card (two decks) look the same, as the rules can't
    /// tell them apart either.
    var stateKey: [UInt8] {
        var key: [UInt8] = []
        key.reserveCapacity(160)
        var cells: [UInt8] = []
        var columns: [[UInt8]] = []
        for pile in piles {
            let cards = cards(in: pile)
            if pile.isCell {
                cells.append(cards.last.map(Self.byte) ?? 0xFE)
            } else if pile.isTableau {
                columns.append(cards.map(Self.byte))
            } else {
                for card in cards { key.append(Self.byte(card)) }
                key.append(0xFF)
            }
        }
        if columnsAreInterchangeable { columns.sort { $0.lexicographicallyPrecedes($1) } }
        for column in columns {
            key.append(contentsOf: column)
            key.append(0xFF)
        }
        return key + cells.sorted()
    }

    private static func byte(_ card: Card) -> UInt8 {
        UInt8(card.suit.rawValue * 13 + card.rank - 1) | (card.isFaceUp ? 0x40 : 0)
    }
}

/// How far a game has got: cards settled on the foundations, face-down cards left in the columns, cards left in
/// the stock and waste. No move turns a card face down or puts one back in the stock.
///
/// Where cards can come back off the foundations, a card there counts only once no column could want it back:
/// once both suits of the other colour are up to one rank below it (themselves counted the same way). Else a
/// search that takes a card down on purpose, to put another on it, would see putting it straight back up as
/// progress, and the hint would go back and forth.
struct Progress {
    var home = 0
    var hidden = 0
    var unplayed = 0

    init<G: QuickHinting>(_ game: G) {
        var heights = [0, 0, 0, 0]
        for pile in game.piles {
            let cards = game.cards(in: pile)
            switch pile {
            case .foundation:
                home += cards.count
                for card in cards { heights[card.suit.rawValue] += 1 }
            case .tableau: for card in cards where !card.isFaceUp { hidden += 1 }
            case .stock, .waste: unplayed += cards.count
            case .cell: break
            }
        }
        if G.foundationCardsComeBack { home = Self.settled(heights) }
    }

    /// How many foundation cards no column can want back, from how high each suit is (indexed by `Suit.rawValue`).
    static func settled(_ heights: [Int]) -> Int {
        var settled = heights
        var changed = true
        while changed {
            changed = false
            for suit in Suit.allCases {
                let others = Suit.allCases.filter { $0.isRed != suit.isRed }.map { settled[$0.rawValue] }
                let height = min(heights[suit.rawValue], (others.min() ?? 0) + 1)
                if height != settled[suit.rawValue] {
                    settled[suit.rawValue] = height
                    changed = true
                }
            }
        }
        return settled.reduce(0, +)
    }

    func isAhead(of other: Progress) -> Bool {
        home > other.home || hidden < other.hidden || unplayed < other.unplayed
    }
}
