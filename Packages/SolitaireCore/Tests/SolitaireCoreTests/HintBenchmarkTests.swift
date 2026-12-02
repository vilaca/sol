import Foundation
import Testing
@testable import SolitaireCore

/// How far following the Hint button gets, game by game, printed as a table. Off by default (it takes minutes);
/// run it in release, where the search is fast enough:
///
///     SOL_BENCHMARK=1 swift test -c release -Xswiftc -enable-testing --package-path Packages/SolitaireCore --filter HintBenchmark
///
/// Set `SOL_BENCHMARK_DEEP=0` for the baseline (the cheap hint alone), and `SOL_BENCHMARK_ONLY=FreeCell,Spider`
/// to run some rows. Each deal is played as the app does: the hint is given every position played before, a
/// cached plan is followed while the player is on it, and Finish is played once offered.
@Suite(.serialized, .enabled(if: ProcessInfo.processInfo.environment["SOL_BENCHMARK"] != nil))
struct HintBenchmarkTests {
    struct Row {
        var name: String
        var deals = 0
        var wins = 0
        var noUsefulMove = 0
        var stuck = 0
        var cutOff = 0
        var moves: [Int] = []
        var seconds = 0.0
        var slowest = 0.0
    }

    private static let deep = ProcessInfo.processInfo.environment["SOL_BENCHMARK_DEEP"] != "0"
    private static let only = ProcessInfo.processInfo.environment["SOL_BENCHMARK_ONLY"]?.split(separator: ",").map(String.init)

    private func play<G: QuickHinting>(_ start: G, limit: Int = 600, into row: inout Row) {
        var positions = [start]
        var plan: HintPlan?
        var outcome: Suggestion?
        row.deals += 1
        while positions.count <= limit, var game = positions.last, !game.isWon {
            if game.canAutoComplete, let move = game.nextAutoMove() {
                game.apply(move)
                positions.append(game)
                continue
            }
            let earlier = Array(positions.dropLast())
            let began = Date()
            let answer: Suggestion
            if Self.deep {
                let result = game.deepSuggestion(avoiding: earlier, cached: plan)
                plan = result.plan
                answer = result.suggestion
            } else {
                answer = game.suggestion(avoiding: earlier)
            }
            let took = Date().timeIntervalSince(began)
            row.seconds += took
            row.slowest = max(row.slowest, took)
            guard let hint = answer.hint, let next = game.after(hint) else { outcome = answer; break }
            positions.append(next)
        }
        if positions.last?.isWon == true {
            row.wins += 1
        } else if outcome == .noUsefulMove {
            row.noUsefulMove += 1
        } else if outcome == .stuck {
            row.stuck += 1
        } else {
            row.cutOff += 1
        }
        row.moves.append(positions.count - 1)
    }

    private func run<G: QuickHinting>(_ name: String, seeds: Range<UInt64>, make: (UInt64) -> G) {
        if let only = Self.only, !only.contains(where: { name.hasPrefix($0) }) { return }
        var row = Row(name: name)
        for seed in seeds { play(make(seed), into: &row) }
        let median = row.moves.sorted()[row.moves.count / 2]
        print(String(
            format: "%@ %@: wins %d/%d, no useful move %d, stuck %d, cut off %d, median moves %d, hint time total %.1fs slowest %.2fs",
            Self.deep ? "deep" : "base", name, row.wins, row.deals, row.noUsefulMove, row.stuck, row.cutOff, median,
            row.seconds, row.slowest
        ))
    }

    @Test func benchmark() {
        run("Klondike", seeds: 0..<20) { Klondike(seed: $0) }
        run("FreeCell", seeds: 0..<30) { FreeCell(seed: $0) }
        run("Eight Off", seeds: 0..<20) { EightOff(seed: $0) }
        run("Baker's Dozen", seeds: 0..<20) { BakersDozen(seed: $0) }
        run("Yukon", seeds: 0..<20) { Yukon(seed: $0) }
        var fourSuits = SpiderOptions()
        fourSuits.suits = 4
        run("Spider 4 suits", seeds: 0..<10) { Spider(seed: $0, options: fourSuits) }
        run("Forty Thieves", seeds: 0..<20) { FortyThieves(seed: $0) }
        run("Scorpion", seeds: 0..<20) { Scorpion(seed: $0) }
    }
}
