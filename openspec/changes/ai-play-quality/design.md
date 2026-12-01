# Design

## Context

See proposal.md (Why) for the evidence. The parts of the code that shape the approach:

- `RolloutSearch.choose` draws a guessed full state per sample, forces the same dice for every candidate in that sample, plays each candidate out with `HeuristicPolicy.fallback` for every seat, and sums `Evaluator.margin` per candidate. It then compares unpaired means, and `holdBack` (4, where a point is 10) is the only guard. Because the dice and the guessed hand are shared within a sample, the per-sample margins of two candidates are paired, and the code discards that pairing.
- `SearchBudget` is a value type set per level in `LevelProfile.forLevel`. Captain is 32 hands, 300 playouts, 750 ms; Admiral is 96 hands, 1,500 playouts, 1.5 s. Tests build their own budgets with `timeCap: nil` so results replay from a seed.
- `SearchOpponent` already exposes the last decision's hands, playouts, seconds and out-of-time flag through `lastThought()`, so the slow-position probe needs no new API.
- `HeuristicPolicy.mainMove` tries, in order: knight, bumper harvest, road crew, corner market, city, settlement, road, development card, trade to complete, end turn. `Goals.nearest` and `Goals.surplus(of:over:)` already compute the nearest goal and the cards beyond its cost.
- `Package.swift` sets no `swiftSettings` today. `SaltmarshEngine` and `SaltmarshAI` contain no `assert(` calls. `#if DEBUG` appears only in the test target (`isDebugBuild` in `SearchDialTests.swift`).
- Release-only tests live in `SearchDialTests` behind `.enabled(if: !isDebugBuild, ...)` and run through `make dial`.

## Goals / Non-Goals

**Goals:**

- A guard that a starved search cannot get past on noise alone, while a clear win still gets through.
- Debug runs that measure the same search the owner would get in Release.
- One heuristic fix with no owner-flagged position (the development-card rule), and a repeatable path from a flagged position to a tested fix.

**Non-Goals:**

- Changing the rollout policy. Modelling a human opponent better than `HeuristicPolicy.fallback` would make the benchmark more honest, but it is a separate change.
- Raising the time caps or the budgets.
- Guarding road purchases. A road is often how a settlement goal becomes reachable, so road waste waits for an owner-flagged position.
- Changing the log wording, `Decision`, or the `Thought` the game layer reads.

## Decisions

### Paired differences with a standard-error margin

Keep each candidate's margin per sample (`margins[i][k]`, nil when the engine refused the move in sample k). For each alternative i, pair it with the heuristic's move over the samples where both have a margin. With n pairs, mean gain d̄ and sample standard deviation s, se = s / √n (0 when n < 2). The alternative is eligible when n ≥ `minPlayouts`, n ≥ 1, and d̄ ≥ `holdBack` + `noiseMultiple` × se. The eligible alternative with the largest d̄ wins, ties to the lower index; with none eligible, `candidates[0]`. `changedMind` stays `best != 0`.

Alternatives considered:

- *A minimum playout count alone.* Simpler, but a count says nothing about spread: 24 playouts in a quiet late-game position and 24 in an early swingy one get the same trust.
- *Raising `holdBack`.* It would also block real gains when the budget is full, and the right value would depend on the budget.
- *A formal test (a t-test with a p-value).* No clearer to read than "mean gain beats hold-back plus two standard errors", and the threshold is a tuning knob either way.

Pairing is the right comparison because the search already gives both moves the same hand and dice in a sample; the paired spread is much smaller than the unpaired one.

### Guard fields default off

`SearchBudget` gains `minPlayouts: Int = 0` and `noiseMultiple: Double = 0`. With both at 0 the eligibility test reduces to n ≥ 1 and d̄ ≥ holdBack, which is close to today's rule but not identical, because today compares unpaired means over each candidate's own runs. To keep "off" exactly equal to today, `choose` uses the old unpaired rule when both fields are 0 and the paired rule otherwise. Existing tests and the existing dial test budget are then unaffected. Captain and Admiral set `minPlayouts: 24, noiseMultiple: 2`.

### `-O` for the engine and AI in Debug

Add `swiftSettings: [.unsafeFlags(["-O"], .when(configuration: .debug))]` to `SaltmarshEngine` and `SaltmarshAI`. SwiftPM and Xcode still pass `-DDEBUG` in Debug, so `#if DEBUG` keeps working; the test target is not optimized, so `isDebugBuild` stays true in Debug test runs. `unsafeFlags` is accepted for a root package and for a local path package in the Xcode project.

Alternatives considered:

- *Telling the owner to use Release.* The owner runs from Xcode; a Debug Admiral that plays worse than Mate is a trap that will recur.
- *Scaling the budget by build.* It would hide the problem from tests and make Debug and Release play different games.

### Development-card guard reuses `Goals`

Add `HeuristicPolicy.spendsGoalCards(_ cost:, hand:, plan:) -> Bool`: true when `plan` is non-nil, `plan.missing.total` is 1 or 2, and `Goals.surplus(of: hand, over: plan)` does not contain `cost`. The development-card line in `mainMove` becomes `if legal.contains(.buyDevCard), !spendsGoalCards(Cost.devCard, hand: view.hand, plan: plan)`. When it is skipped, `mainMove` falls through to `tradeToComplete` and then `endTurn`, which is the "save toward the goal" behaviour.

Correction found during apply (2026-11-08, agreed by the owner): `Goals.nearest` counts the development card itself as a goal, and whenever `.buyDevCard` is legal that goal is 0 cards short, so a plan from `Goals.nearest(view:)` never lets the guard fire. `Goals.nearest` gains an `among:` parameter (default every goal), and the development-card line passes `among: [.city, .settlement, .road]`.

The issue's example hand for the "still buys" test, `[.ore: 1, .grain: 1, .wool: 3]`, does not work: its nearest goal is a settlement missing timber and clay, and the surplus over a settlement is 1 ore, 0 grain, 2 wool, which does not pay for a card. The test uses `[.ore: 1, .grain: 2, .wool: 2, .timber: 1]` instead: the nearest goal is a settlement missing 1 clay (the city is missing 2 ore), and the surplus is 1 ore, 1 grain, 1 wool. The test confirms this with `Goals.nearest` through `#require`, so a board that makes another goal nearer fails loudly rather than passing for the wrong reason.

### The audit loop

The owner plays on a Release build with logs on and pastes Copy log at each wrong-looking move. Each paste is saved as a fixture under `Tests/AITests/Fixtures/`, the game is rebuilt with `LogReplay`, and the position before the move is explained from the heuristic's own scores. The owner rules on each one. Only confirmed findings become a test and a fix, one commit each. This keeps heuristic changes tied to a position someone judged wrong, rather than to intuition.

## Risks / Trade-offs

- [The guard makes Captain and Admiral too timid at full budget, and the benchmark drops] → Task 5 reruns `make bench`; if the Admiral's margin over Mate falls, `noiseMultiple` is lowered before anything else changes, and the owner sees the numbers.
- [The starved-search test passes before the guard, so the premise is wrong] → Task 1 stops and reports both counts to the owner before any search change.
- [`-O` in Debug makes stepping through engine and AI code in the debugger harder] → Accepted; the owner debugs the UI far more than the engine. The flag is two lines to remove.
- [`-O` strips something Debug relies on] → Pre-check that the two targets contain no `assert(`; `precondition` survives `-O`.
- [The development-card guard leaves cards idle and the hand goes over 7] → `tradeToComplete` still runs after the skipped line, and the dial tests (`DialTests`, `make dial`) and the benchmark recheck the level order.
- [The audit never ends] → It is a loop the owner drives; this change can be archived once the owner says the flagged moves are dealt with, with later findings as their own changes.

## Migration Plan

No data or save-format changes. Rolling back is reverting the commits; the guard is also inert with its fields at 0.

## Open Questions

- The 2026-11-07 saves may have come from a Debug or a Release build; the owner is not sure. Task 2's Release probe answers whether Release alone was enough. It does not change the plan, since the guard and the Debug flag are both needed either way.
