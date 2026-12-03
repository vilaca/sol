import Foundation
import Testing
@testable import SolitaireCore

/// The hint button's long search (`deepSuggestion`): it plays as the app does, with the positions played so far
/// and the plan it handed back.
@Suite struct DeepHintTests {
    /// Plays the deep hint (and Finish, once offered) for up to `limit` moves.
    private func play<G: QuickHinting>(_ start: G, limit: Int, budget: Int = 1_000_000) -> (positions: [G], searches: Int) {
        var positions = [start]
        var plan: HintPlan?
        var searches = 0
        while positions.count <= limit, var game = positions.last, !game.isWon {
            if game.canAutoComplete, let move = game.nextAutoMove() {
                game.apply(move)
                positions.append(game)
                continue
            }
            let before = plan
            let result = game.deepSuggestion(avoiding: Array(positions.dropLast()), cached: plan, budget: budget, deadline: nil)
            plan = result.plan
            if before == nil || result.plan?.count != before?.count { searches += 1 }
            guard let hint = result.suggestion.hint, let next = game.after(hint) else { break }
            positions.append(next)
        }
        return (positions, searches)
    }

    /// FreeCell seed 0 ends in "No useful move found" when following the quick hint, and is won by the long search,
    /// which plans the whole way once and then only follows its plan.
    @Test func winsAFreeCellDealTheQuickHintGivesUpOn() {
        #expect(FreeCell(seed: 0).suggestion(avoiding: []).hint != nil)
        let played = play(FreeCell(seed: 0), limit: 400)
        #expect(played.positions.last?.isWon == true || played.positions.last?.canAutoComplete == true)
        #expect(played.searches < 10, "the plan is followed, not searched for again at every step")
    }

    @Test func neverComesBackToAPosition() {
        func check<G: QuickHinting>(_ name: String, _ deals: [G]) {
            for deal in deals {
                var seen: Set<[UInt8]> = []
                var repeats = 0
                for game in play(deal, limit: 60).positions where !seen.insert(game.stateKey).inserted { repeats += 1 }
                #expect(repeats == 0, "\(name) seed \(deal.seed)")
            }
        }
        check("FreeCell", (0..<3).map { FreeCell(seed: $0) })
        check("Scorpion", (0..<3).map { Scorpion(seed: $0) })
        check("Baker's Dozen", (0..<3).map { BakersDozen(seed: $0) })
        var fourSuits = SpiderOptions()
        fourSuits.suits = 4
        check("Spider", (0..<2).map { Spider(seed: $0, options: fourSuits) })
    }

    @Test func aPlanOnlyAnswersForThePositionsOnIt() {
        let game = FreeCell(seed: 0)
        let result = game.deepSuggestion(avoiding: [], cached: nil, budget: 1_000_000, deadline: nil)
        guard let plan = result.plan, let first = result.suggestion.hint else {
            Issue.record("FreeCell seed 0 has a plan")
            return
        }
        #expect(plan.step(for: game) == first)
        let next = game.after(first)!
        #expect(plan.step(for: next) != nil || plan.finishesGame, "the plan goes on from the position its first step leads to")
        // Any other position is not on the plan.
        #expect(plan.step(for: FreeCell(seed: 1)) == nil)
    }

    @Test func withNoBudgetItFallsBackToTheQuickHint() {
        let result = FreeCell(seed: 0).deepSuggestion(avoiding: [], cached: nil, budget: 0, deadline: nil)
        #expect(result.suggestion.hint != nil, "a zero budget falls back to the quick hint")
    }
}
