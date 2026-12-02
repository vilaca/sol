import Foundation
import Testing
@testable import SolitaireCore

private func up(_ suit: Suit, _ rank: Int) -> Card { Card(suit: suit, rank: rank, isFaceUp: true) }
private func down(_ suit: Suit, _ rank: Int) -> Card { Card(suit: suit, rank: rank, isFaceUp: false) }

/// A suit from ace up to `rank`, for a foundation.
private func suit(_ suit: Suit, upTo rank: Int = 13) -> [Card] {
    rank == 0 ? [] : (1...rank).map { up(suit, $0) }
}

/// A suit from `high` down to `low`, for a column.
private func run(_ suit: Suit, from high: Int = 13, to low: Int) -> [Card] {
    stride(from: high, through: low, by: -1).map { up(suit, $0) }
}

extension QuickHinting {
    /// The quick hint gets nowhere and the search gave up, so the hint is only a legal move. Tests that follow
    /// the hint to check that it doesn't go round in circles stop here.
    var hintIsAGuess: Bool {
        guard !isWon, quickHint == nil || !quickHintMakesHeadway else { return false }
        if case .undecided = lookahead() { return true }
        return false
    }
}

// MARK: - An independent solver, to check the search against

/// Every position one legal move or draw away, found the plain way: every card that can be picked up, onto
/// every pile.
private func legalSteps<G: SolitaireGame>(_ game: G) -> [G] {
    var result: [G] = []
    for source in game.piles where source != .stock {
        for index in game.cards(in: source).indices where game.canPickUp(from: source, at: index) {
            for destination in game.piles {
                var next = game
                if next.move(from: source, at: index, to: destination) { result.append(next) }
            }
        }
    }
    var drawn = game
    if drawn.draw() { result.append(drawn) }
    return result
}

/// Whether the game can be won, by depth-first search over every legal move; `nil` when the budget runs out first.
private func canWin<G: QuickHinting>(_ start: G, budget: Int = 100_000) -> Bool? {
    var seen: Set<[UInt8]> = [start.stateKey]
    var stack = [start]
    while let game = stack.popLast() {
        if game.isWon { return true }
        if seen.count > budget { return nil }
        for next in legalSteps(game) where seen.insert(next.stateKey).inserted { stack.append(next) }
    }
    return false
}

/// Plays the hint (and Finish, once it is offered) until the game is won or the hint has nothing.
private func followingTheHintWins<G: QuickHinting>(_ start: G, limit: Int = 300) -> Bool {
    var game = start
    for _ in 0..<limit {
        if game.isWon { return true }
        if game.canAutoComplete, let move = game.nextAutoMove() {
            game.apply(move)
        } else if let hint = game.hint, let next = game.after(hint) {
            game = next
        } else {
            return false
        }
    }
    return game.isWon
}

/// Follows the quick hint from a deal until it has nothing more to say.
private func playQuickHint<G: QuickHinting>(_ start: G) -> G {
    var game = start
    for _ in 0..<400 {
        guard let quick = game.quickHint, let next = game.after(quick) else { break }
        game = next
    }
    return game
}

/// A position the quick hint gives up on but that can still be won: the search has to find the way.
private func expectWayOn<G: QuickHinting>(_ game: G, sourceLocation: SourceLocation = #_sourceLocation) {
    #expect(game.quickHint == nil, "the quick hint misses the way on", sourceLocation: sourceLocation)
    #expect(!game.isStuck, sourceLocation: sourceLocation)
    #expect(game.hint != nil, sourceLocation: sourceLocation)
    #expect(followingTheHintWins(game), "the hint leads to the win", sourceLocation: sourceLocation)
}

/// A deal the quick hint, followed from the start, gives up on while a way on remains.
private func expectWayOnAfterQuickHints<G: QuickHinting>(_ deal: G, sourceLocation: SourceLocation = #_sourceLocation) {
    let game = playQuickHint(deal)
    #expect(!game.isWon, sourceLocation: sourceLocation)
    #expect(game.quickHint == nil, sourceLocation: sourceLocation)
    #expect(!game.isStuck, "seed \(deal.seed)", sourceLocation: sourceLocation)
    #expect(game.hint != nil, "seed \(deal.seed)", sourceLocation: sourceLocation)
}

/// A position that really is lost.
private func expectDeadEnd<G: QuickHinting>(_ game: G, sourceLocation: SourceLocation = #_sourceLocation) {
    #expect(canWin(game) == false, "the position really is lost", sourceLocation: sourceLocation)
    #expect(game.isStuck, sourceLocation: sourceLocation)
    #expect(game.hint == nil, sourceLocation: sourceLocation)
}

private func allCards<G: SolitaireGame>(_ game: G) -> [Card] { game.piles.flatMap { game.cards(in: $0) } }

#if DEBUG
private let isReleaseBuild = false
#else
private let isReleaseBuild = true
#endif

// MARK: - Positions the quick hint gives up on, though they can be won

@Suite struct LookaheadWayOnTests {
    @Test func freeCellLoneCardOntoACardOverAnAce() {
        // Every cell full. The lone 8 of spades fits on the 9 of hearts, which sits on the ace of spades:
        // that buries the ace a little more, but empties a column.
        let foundations = [[], [], suit(.diamonds), suit(.clubs)]
        let columns: [[Card]] = [
            [up(.spades, 8)],
            [up(.spades, 1), up(.hearts, 9)],
            [up(.hearts, 1), up(.spades, 13)],
            [up(.spades, 12), up(.hearts, 3), up(.spades, 6), up(.hearts, 13)],
            [up(.hearts, 12), up(.spades, 4), up(.spades, 2)],
            [up(.spades, 7), up(.hearts, 4), up(.hearts, 2)],
            [up(.hearts, 6), up(.spades, 9), up(.spades, 5)],
            [up(.spades, 3), up(.hearts, 7), up(.hearts, 8), up(.hearts, 5)],
        ]
        let cells: [[Card]] = [[up(.spades, 11)], [up(.spades, 10)], [up(.hearts, 11)], [up(.hearts, 10)]]
        let game = FreeCell(cells: cells, foundations: foundations, tableau: columns)
        #expect(Set(allCards(game).map(\.id)).count == 52)
        expectWayOn(game)
    }

    @Test func freeCellDealsWhereOnlySplittingARunHelps() {
        for seed: UInt64 in [22, 37, 46] { expectWayOnAfterQuickHints(FreeCell(seed: seed)) }
    }

    @Test func eightOffLastFreeCellFreesAnAce() {
        // Seven cells full. Parking the 5 of hearts in the last one frees the ace of spades under it.
        let foundations = [[], [], suit(.diamonds), suit(.clubs)]
        let columns: [[Card]] = [
            [up(.spades, 1), up(.hearts, 5)],
            [up(.hearts, 1), up(.spades, 13)],
            [up(.hearts, 10), up(.hearts, 7), up(.spades, 6), up(.spades, 11)],
            [up(.hearts, 12), up(.spades, 2)],
            [up(.spades, 8), up(.hearts, 13)],
            [up(.hearts, 4), up(.hearts, 11)],
            [up(.spades, 10), up(.hearts, 2)],
            [up(.spades, 12), up(.hearts, 6), up(.hearts, 8)],
        ]
        let cells: [[Card]] = [[up(.spades, 3)], [up(.spades, 5)], [up(.spades, 7)], [up(.spades, 9)],
                               [up(.hearts, 3)], [up(.hearts, 9)], [up(.spades, 4)], []]
        let game = EightOff(cells: cells, foundations: foundations, tableau: columns)
        #expect(Set(allCards(game).map(\.id)).count == 52)
        expectWayOn(game)
    }

    @Test func eightOffDealsWhereOnlyTheLastCellHelps() {
        for seed: UInt64 in [1, 2, 3] { expectWayOnAfterQuickHints(EightOff(seed: seed)) }
    }

    @Test func bakersDozenSettledCardMovesToTheOtherSix() {
        // The 5 of spades sits on the 6 of hearts, which the foundations need. Its only other home is the
        // 6 of spades, on a column over the king of clubs (also needed).
        let foundations = [suit(.spades, upTo: 3), suit(.hearts, upTo: 5), suit(.diamonds, upTo: 12), suit(.clubs, upTo: 12)]
        let columns: [[Card]] = [
            [up(.hearts, 6), up(.spades, 5)],
            [up(.clubs, 13), up(.spades, 7), up(.spades, 6)],
            [up(.diamonds, 13), up(.hearts, 8), up(.hearts, 7)],
            [up(.spades, 4), up(.spades, 8), up(.spades, 9)],
            [up(.spades, 12), up(.spades, 11)],
            [up(.hearts, 11)],
            [up(.spades, 13)],
            [up(.hearts, 13), up(.hearts, 12)],
            [up(.spades, 10), up(.hearts, 10), up(.hearts, 9)],
        ]
        let game = BakersDozen(foundations: foundations, tableau: columns + Array(repeating: [], count: 4))
        #expect(Set(allCards(game).map(\.id)).count == 52)
        expectWayOn(game)
    }

    @Test func bakersDozenDealsWhereOnlyASettledCardCanMove() {
        for seed: UInt64 in [23, 40] { expectWayOnAfterQuickHints(BakersDozen(seed: seed)) }
    }

    /// Hearts up to 6 on the foundations; the 5 of clubs over the last face-down cards needs a red 6 to go on.
    private let foundationsUpToSixOfHearts = [suit(.spades), suit(.hearts, upTo: 6), suit(.diamonds), suit(.clubs, upTo: 3)]
    private let columnsWaitingForTheSixOfHearts: [[Card]] = [
        [down(.hearts, 7), down(.clubs, 6), down(.clubs, 4), up(.clubs, 5)],
        [up(.clubs, 13), up(.hearts, 12), up(.clubs, 11), up(.hearts, 10), up(.clubs, 9), up(.hearts, 8), up(.clubs, 7)],
        [up(.hearts, 13), up(.clubs, 12), up(.hearts, 11), up(.clubs, 10), up(.hearts, 9), up(.clubs, 8)],
        [], [], [], [],
    ]

    @Test func klondikeTakesACardBackOffAFoundation() {
        // The 6 of hearts comes down onto the 7 of clubs, the 5 of clubs goes on it, and the 4 turns up.
        let game = Klondike(stock: [], waste: [], foundations: foundationsUpToSixOfHearts, tableau: columnsWaitingForTheSixOfHearts)
        #expect(Set(allCards(game).map(\.id)).count == 52)
        expectWayOn(game)
        #expect(game.hint == .move(Move(from: .foundation(1), index: 5, to: .tableau(1))))
    }

    @Test func yukonTakesACardBackOffAFoundation() {
        let game = Yukon(foundations: foundationsUpToSixOfHearts, tableau: columnsWaitingForTheSixOfHearts)
        expectWayOn(game)
        #expect(game.hint == .move(Move(from: .foundation(1), index: 5, to: .tableau(1))))
    }

    @Test func spiderParksARunInAnEmptyColumn() {
        // Stock empty, six runs done. The spade run on the 5 of hearts goes to an empty column; then the 5 of
        // hearts joins its suit and both runs complete.
        var options = SpiderOptions()
        options.suits = 4
        let done = [suit(.hearts), suit(.spades), suit(.diamonds), suit(.diamonds), suit(.clubs), suit(.clubs), [], []]
        let columns: [[Card]] = [
            run(.hearts, to: 6),
            [up(.spades, 5), up(.hearts, 5)] + run(.spades, from: 4, to: 1),
            run(.hearts, from: 4, to: 1),
            run(.spades, to: 6),
        ]
        expectWayOn(Spider(stock: [], foundations: done, tableau: columns + Array(repeating: [], count: 6), options: options))
    }

    @Test func fortyThievesParksACardSoTheOneUnderItCanMove() {
        // Stock and waste empty. The 4 of spades goes to an empty column, the 7 of hearts onto the 8, and the
        // rest goes up.
        let foundations = [suit(.hearts, upTo: 5), suit(.spades, upTo: 2), suit(.hearts), suit(.spades),
                           suit(.diamonds), suit(.diamonds), suit(.clubs), suit(.clubs)]
        let columns: [[Card]] = [
            [up(.spades, 3)] + run(.hearts, to: 8),
            run(.spades, to: 5) + [up(.hearts, 6), up(.hearts, 7), up(.spades, 4)],
        ]
        let game = FortyThieves(stock: [], waste: [], foundations: foundations, tableau: columns + Array(repeating: [], count: 8))
        #expect(allCards(game).count == 104)
        expectWayOn(game)
    }
}

// MARK: - Positions that really are lost

@Suite struct LookaheadDeadEndTests {
    @Test func freeCell() {
        // Every cell full, no column empty, spades on top of every column: nothing can move.
        let columns: [[Card]] = [
            [up(.spades, 1), up(.hearts, 1), up(.spades, 6)],
            [up(.hearts, 2), up(.hearts, 3), up(.spades, 7)],
            [up(.hearts, 4), up(.hearts, 5), up(.spades, 8)],
            [up(.hearts, 6), up(.hearts, 7), up(.spades, 9)],
            [up(.hearts, 8), up(.hearts, 9), up(.spades, 10)],
            [up(.hearts, 10), up(.hearts, 11), up(.spades, 11)],
            [up(.hearts, 12), up(.spades, 12)],
            [up(.hearts, 13), up(.spades, 13)],
        ]
        let cells = (2...5).map { [up(.spades, $0)] }
        let game = FreeCell(cells: cells, foundations: [[], [], suit(.diamonds), suit(.clubs)], tableau: columns)
        #expect(Set(allCards(game).map(\.id)).count == 52)
        expectDeadEnd(game)
    }

    @Test func eightOff() {
        // Every cell full; no card fits on another, the aces are buried and no king can reach the empty columns.
        let columns: [[Card]] = [
            [up(.spades, 11), up(.spades, 13), up(.spades, 1), up(.spades, 10)],
            [up(.hearts, 11), up(.hearts, 13), up(.hearts, 1), up(.hearts, 10)],
            [up(.spades, 7), up(.spades, 9), up(.spades, 3), up(.spades, 5), up(.spades, 12)],
            [up(.hearts, 7), up(.hearts, 9), up(.hearts, 3), up(.hearts, 5), up(.hearts, 12)],
            [], [], [], [],
        ]
        let cells = [2, 4, 6, 8].map { [up(.spades, $0)] } + [2, 4, 6, 8].map { [up(.hearts, $0)] }
        let game = EightOff(cells: cells, foundations: [[], [], suit(.diamonds), suit(.clubs)], tableau: columns)
        #expect(Set(allCards(game).map(\.id)).count == 52)
        expectDeadEnd(game)
    }

    @Test func bakersDozen() {
        // The top cards are fours, sevens, tens and kings: none goes on another, and the aces are buried.
        let columns: [[Card]] = [
            [up(.spades, 5), up(.spades, 1), up(.spades, 4)],
            [up(.hearts, 5), up(.hearts, 1), up(.hearts, 4)],
            [up(.spades, 2), up(.spades, 3), up(.spades, 7)],
            [up(.hearts, 2), up(.hearts, 3), up(.hearts, 7)],
            [up(.spades, 6), up(.spades, 8), up(.spades, 10)],
            [up(.hearts, 6), up(.hearts, 8), up(.hearts, 10)],
            [up(.spades, 9), up(.spades, 11), up(.spades, 12), up(.spades, 13)],
            [up(.hearts, 9), up(.hearts, 11), up(.hearts, 12), up(.hearts, 13)],
        ]
        let game = BakersDozen(foundations: [[], [], suit(.diamonds), suit(.clubs)], tableau: columns + Array(repeating: [], count: 5))
        #expect(Set(allCards(game).map(\.id)).count == 52)
        expectDeadEnd(game)
    }

    /// Seven columns, each a black card face up over face-down hearts and spades: nothing goes anywhere.
    private let blackOverHidden: [[Card]] = {
        let hidden = (1...13).map { down(.hearts, $0) } + [down(.spades, 1)] + (9...13).map { down(.spades, $0) }
        return (0..<7).map { column in
            Array(hidden[(column * 19 / 7)..<((column + 1) * 19 / 7)]) + [up(.spades, column + 2)]
        }
    }()

    @Test func klondike() {
        let game = Klondike(stock: [], waste: [], foundations: [[], [], suit(.diamonds), suit(.clubs)], tableau: blackOverHidden)
        #expect(Set(allCards(game).map(\.id)).count == 52)
        expectDeadEnd(game)
    }

    @Test func klondikeDealWithNoWayOn() {
        // Dealt for draw 3, it has no move from the start, and the stock never brings up one (the app's UI test
        // for the "No moves left" alert plays it).
        expectDeadEnd(Klondike(seed: 1510, drawCount: 3))
    }

    @Test func yukon() {
        let game = Yukon(foundations: [[], [], suit(.diamonds), suit(.clubs)], tableau: blackOverHidden)
        expectDeadEnd(game)
    }

    @Test func spider() {
        // Stock empty, six runs done. The ten top cards are odd ranks, so none goes on another, and every other
        // card is face down.
        var options = SpiderOptions()
        options.suits = 4
        let tops = [13, 11, 9, 7, 5].flatMap { [up(.spades, $0), up(.hearts, $0)] }
        let hidden = [12, 10, 8, 6, 4, 3, 2, 1].flatMap { [down(.spades, $0), down(.hearts, $0)] }
        let columns = (0..<10).map { column in hidden.enumerated().filter { $0.offset % 10 == column }.map(\.element) + [tops[column]] }
        let done = [suit(.hearts), suit(.spades), suit(.diamonds), suit(.diamonds), suit(.clubs), suit(.clubs), [], []]
        let game = Spider(stock: [], foundations: done, tableau: columns, options: options)
        #expect(allCards(game).count == 104)
        expectDeadEnd(game)
    }

    @Test func scorpion() {
        // Stock empty, two runs done. The seven top cards don't go on one another, and the rest is face down.
        let tops = [up(.spades, 13), up(.hearts, 13), up(.spades, 11), up(.hearts, 11), up(.spades, 9), up(.hearts, 9), up(.spades, 7)]
        let hidden = [12, 10, 8, 6, 5, 4, 3, 2, 1].flatMap { [down(.spades, $0), down(.hearts, $0)] } + [down(.hearts, 7)]
        let columns = (0..<7).map { column in hidden.enumerated().filter { $0.offset % 7 == column }.map(\.element) + [tops[column]] }
        let game = Scorpion(stock: [], foundations: [suit(.diamonds), suit(.clubs), [], []], tableau: columns)
        #expect(Set(allCards(game).map(\.id)).count == 52)
        expectDeadEnd(game)
    }

    @Test func fortyThieves() {
        // Stock empty, six suits home. No top card or the waste card goes on another, and the aces are buried.
        let tops = [13, 11, 9, 7, 5].flatMap { [up(.spades, $0), up(.hearts, $0)] }
        let under = [1, 2, 4, 6, 8, 10, 12].flatMap { [up(.spades, $0), up(.hearts, $0)] } + [up(.hearts, 3)]
        let columns = (0..<10).map { column in under.enumerated().filter { $0.offset % 10 == column }.map(\.element) + [tops[column]] }
        let foundations = [[], [], suit(.hearts), suit(.spades), suit(.diamonds), suit(.diamonds), suit(.clubs), suit(.clubs)]
        let game = FortyThieves(stock: [], waste: [up(.spades, 3)], foundations: foundations, tableau: columns)
        #expect(allCards(game).count == 104)
        expectDeadEnd(game)
    }
}

// MARK: - Soundness and consistency over many positions

@Suite struct LookaheadPropertyTests {
    /// Plays random legal moves from a few deals. Wherever the game says it is stuck, a full search must agree
    /// that it can't be won; and the hint has a move exactly when the game isn't stuck.
    private func check<G: QuickHinting>(_ make: (UInt64) -> G, seeds: Range<UInt64> = 0..<6, moves: Int = 80) {
        var rng = SplitMix64(seed: 7)
        for seed in seeds {
            var game = make(seed)
            for _ in 0..<moves where !game.isWon {
                let stuck = game.isStuck
                #expect(stuck == (game.hint == nil), "\(G.kind) seed \(seed)")
                if stuck { #expect(canWin(game, budget: 20_000) != true, "\(G.kind) seed \(seed) is stuck but can be won") }
                let next = legalSteps(game)
                guard !next.isEmpty else { break }
                game = next[Int(rng.next() % UInt64(next.count))]
            }
        }
    }

    @Test func klondike() { check { Klondike(seed: $0) } }
    @Test func freeCell() { check { FreeCell(seed: $0) } }
    @Test func eightOff() { check { EightOff(seed: $0) } }
    @Test func bakersDozen() { check { BakersDozen(seed: $0) } }
    @Test func yukon() { check { Yukon(seed: $0) } }
    @Test func scorpion() { check { Scorpion(seed: $0) } }
    @Test func spider() {
        var options = SpiderOptions()
        options.suits = 4
        check { Spider(seed: $0, options: options) }
    }
    @Test func fortyThieves() { check { FortyThieves(seed: $0) } }
}

// MARK: - Timing

/// `isStuck` runs on the main thread after every move, so it has to be quick. Prints how long the slowest
/// positions take. Run alone in a release build (`swift test -c release -Xswiftc -enable-testing --filter
/// LookaheadTimingTests`), each stays around 20 ms or under; the checks only catch a search grown far slower,
/// since other tests running at the same time slow these down too.
@Suite struct LookaheadTimingTests {
    private func milliseconds(_ body: () -> Void) -> Double {
        let start = Date()
        body()
        return Date().timeIntervalSince(start) * 1000
    }

    /// The slowest `isStuck` along a game played by the hint, and the time of a search that uses its whole budget.
    private func measure<G: QuickHinting>(_ name: String, _ deals: [G]) {
        var slowest = 0.0
        var fullSearch = 0.0
        for deal in deals {
            var game = deal
            for _ in 0..<150 where !game.isWon {
                slowest = max(slowest, milliseconds { _ = game.isStuck })
                if game.quickHint == nil, case .undecided = game.lookahead() {
                    fullSearch = max(fullSearch, milliseconds { _ = game.lookahead() })
                }
                guard let hint = game.hint, let next = game.after(hint) else { break }
                game = next
            }
        }
        print("isStuck timing, \(name): slowest \(String(format: "%.1f", slowest)) ms; full search \(String(format: "%.1f", fullSearch)) ms")
        #if !DEBUG
        #expect(slowest < 200, "\(name)")
        #endif
    }

    /// Slow in a debug build, where the timings mean little anyway.
    @Test(.enabled(if: isReleaseBuild)) func freshDealsAndPlayedGames() {
        let seeds = UInt64(0)..<8
        var fourSuits = SpiderOptions()
        fourSuits.suits = 4
        measure("Klondike", seeds.map { Klondike(seed: $0) })
        measure("Klondike draw 3", seeds.map { Klondike(seed: $0, drawCount: 3) })
        measure("FreeCell", seeds.map { FreeCell(seed: $0) })
        measure("Eight Off", seeds.map { EightOff(seed: $0) })
        measure("Baker's Dozen", seeds.map { BakersDozen(seed: $0) })
        measure("Yukon", seeds.map { Yukon(seed: $0) })
        measure("Scorpion", seeds.map { Scorpion(seed: $0) })
        measure("Spider", seeds.map { Spider(seed: $0) })
        measure("Spider 4 suits", seeds.map { Spider(seed: $0, options: fourSuits) })
        measure("Forty Thieves", seeds.map { FortyThieves(seed: $0) })
    }

    @Test func auditPositions() {
        func time<G: QuickHinting>(_ name: String, _ game: G) {
            let ms = milliseconds { _ = game.isStuck }
            print("isStuck timing, \(name): \(String(format: "%.1f", ms)) ms")
            #if !DEBUG
            #expect(ms < 200, "\(name)")
            #endif
        }
        for seed: UInt64 in [22, 37, 46] { time("FreeCell seed \(seed)", playQuickHint(FreeCell(seed: seed))) }
        for seed: UInt64 in [1, 2, 3] { time("Eight Off seed \(seed)", playQuickHint(EightOff(seed: seed))) }
        for seed: UInt64 in [23, 40] { time("Baker's Dozen seed \(seed)", playQuickHint(BakersDozen(seed: seed))) }
    }
}
