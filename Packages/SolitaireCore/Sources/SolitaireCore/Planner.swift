import Foundation

/// A way on found by searching a long way ahead (`deepSuggestion`): the moves from one position to a better one,
/// or to a position where the game plays itself out. Kept by the caller while the player follows it, so the
/// next taps need no search.
public struct HintPlan: Sendable {
    /// One step: the position it is made from (`stateKey`) and the hint that leaves it.
    struct Step: Sendable {
        let key: [UInt8]
        let hint: Hint
    }

    let steps: [Step]
    /// Whether the plan ends where the game can finish by itself (or is won), rather than just in a better position.
    public let finishesGame: Bool

    public var count: Int { steps.count }

    /// The step to make from this position, if the plan passes through it.
    public func step<G: QuickHinting>(for game: G) -> Hint? {
        let key = game.stateKey
        return steps.first { $0.key == key }?.hint
    }
}

/// How much work the long search may do by default: 20 times `lookaheadBudget`, which takes up to half a second
/// in a release build and under 100 MB for most games.
public let deepLookaheadBudget = 6_000_000

extension QuickHinting {
    /// What the hint button says when it may think for a while. Follows `cached` while the player is on it;
    /// otherwise searches (best-first, see `plan`) for a way to win or to a clearly better position and returns
    /// it as the new plan. When that finds nothing, falls back to `suggestion(avoiding:)`, which also answers
    /// `.stuck`: this search never decides that, as it gives up on positions it has not looked at.
    ///
    /// Like `suggestion`, it never leads back to a position in `earlier` (bar a draw).
    public func deepSuggestion(avoiding earlier: [Self], cached: HintPlan?, deadline: Date?) -> (suggestion: Suggestion, plan: HintPlan?) {
        deepSuggestion(avoiding: earlier, cached: cached, budget: Self.longSearchBudget, deadline: deadline)
    }

    func deepSuggestion(
        avoiding earlier: [Self],
        cached: HintPlan? = nil,
        budget: Int = Self.longSearchBudget,
        deadline: Date? = nil
    ) -> (suggestion: Suggestion, plan: HintPlan?) {
        guard !isWon, !canAutoComplete else { return (suggestion(avoiding: earlier), nil) }
        if let step = cached?.step(for: self) { return (.hint(step), cached) }
        if let found = plan(avoiding: Set(earlier.map(\.stateKey)), budget: budget, deadline: deadline),
           let first = found.steps.first {
            return (.hint(first.hint), found)
        }
        return (suggestion(avoiding: earlier), nil)
    }

    /// A best-first search over every legal move, draws included, always going on from the position that
    /// `positionScore` likes best. Returns the moves to a position where the game wins or plays itself out, or when
    /// the budget (or `deadline`) runs out first, to the best-scoring position seen, if that beats the start.
    /// Moves (not draws) back to a position in `earlier` (`stateKey`s) are left out.
    func plan(avoiding earlier: Set<[UInt8]> = [], budget: Int = Self.longSearchBudget, deadline: Date? = nil) -> HintPlan? {
        var nodes = [PlanNode(game: self, parent: -1, step: nil, depth: 0, score: positionScore)]
        var seen: Set<[UInt8]> = [stateKey]
        var heap = PlanHeap()
        heap.push(priority: nodes[0].priority, node: 0)
        var best = 0
        var work = 0
        var expanded = 0

        func path(to node: Int, finishes: Bool) -> HintPlan {
            var steps: [HintPlan.Step] = []
            var index = node
            while nodes[index].parent >= 0, let hint = nodes[index].step {
                let parent = nodes[index].parent
                steps.append(.init(key: nodes[parent].game.stateKey, hint: hint))
                index = parent
            }
            return HintPlan(steps: steps.reversed(), finishesGame: finishes)
        }

        while let index = heap.pop() {
            if work > budget { break }
            expanded += 1
            if let deadline, expanded % 32 == 0, Date() > deadline { break }
            let node = nodes[index]
            for (step, next) in node.game.steps(work: &work) {
                let key = next.stateKey
                if step != .draw, earlier.contains(key) { continue }
                guard seen.insert(key).inserted else { continue }
                nodes.append(PlanNode(game: next, parent: index, step: step, depth: node.depth + 1, score: next.positionScore))
                let child = nodes.count - 1
                if next.isWon || next.canAutoComplete { return path(to: child, finishes: true) }
                if nodes[child].score > nodes[best].score
                    || (nodes[child].score == nodes[best].score && nodes[child].depth < nodes[best].depth) {
                    best = child
                }
                heap.push(priority: nodes[child].priority, node: child)
            }
        }
        guard nodes[best].score > nodes[0].score else { return nil }
        return path(to: best, finishes: false)
    }
}

/// How much one move of depth costs a position in the search, against `positionScore`: the search prefers a
/// shorter way to the same score.
let planDepthWeight = 1

private struct PlanNode<Game> {
    let game: Game
    let parent: Int
    let step: Hint?
    let depth: Int
    let score: Int

    var priority: Int { score - depth * planDepthWeight }
}

/// A binary max-heap of node indexes by priority.
private struct PlanHeap {
    private var items: [(priority: Int, node: Int)] = []

    mutating func push(priority: Int, node: Int) {
        items.append((priority, node))
        var child = items.count - 1
        while child > 0 {
            let parent = (child - 1) / 2
            guard items[child].priority > items[parent].priority else { break }
            items.swapAt(child, parent)
            child = parent
        }
    }

    mutating func pop() -> Int? {
        guard let top = items.first else { return nil }
        let last = items.removeLast()
        if !items.isEmpty {
            items[0] = last
            var parent = 0
            while true {
                let left = 2 * parent + 1, right = left + 1
                var largest = parent
                if left < items.count, items[left].priority > items[largest].priority { largest = left }
                if right < items.count, items[right].priority > items[largest].priority { largest = right }
                if largest == parent { break }
                items.swapAt(parent, largest)
                parent = largest
            }
        }
        return top.node
    }
}

extension QuickHinting {
    /// How good a position looks for the long search: higher is better. Games override this with what they
    /// know; the default counts only `Progress`.
    public var positionScore: Int {
        let progress = Progress(self)
        return progress.home * 100 - progress.hidden * 40 - progress.unplayed * 10
    }
}
