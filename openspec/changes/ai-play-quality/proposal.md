# Proposal

## Why

The owner has played every level and reports that the AIs play badly: the Admiral "felt like an idiot" while Mate beat them, and setup placements, builds, robber moves and trades looked wrong. The recorded benchmark says the Admiral beats Mate 90% of the time, so the game the owner plays and the benchmark disagree (GitHub issue 1).

The owner's Admiral saves show why. Every search decision ran out of time at 1.5 s after 13 to 34 guessed hands and 50 to 68 playouts, against a budget of 96 hands and 1,500 playouts. That rate fits a Debug build. On so few samples the search's overrule margin is mostly noise, so a starved Admiral plays Mate's move with random overrides, which is worse than Mate. Separately, every level from Mate up shares one heuristic, and that heuristic buys a development card with the cards a nearly finished city or settlement needs.

## What Changes

- The rollout search keeps the heuristic's move unless an alternative wins over enough paired playouts, by a margin clear of the measured noise. The guard is set per level budget and is on for Captain and Admiral. With the guard off, the current rule applies unchanged.
- A search given little time (about 14 hands and 60 playouts) plays at least as well as Mate in the same seat over a fixed set of seeded games. A release-only dial test enforces this.
- The engine and AI libraries compile optimized in Debug builds too, so running the app from Xcode gives the search its real budget.
- A diagnostic test measures one Admiral decision on the owner's saved slow position and prints the hands, playouts and time used, in Debug and Release.
- The shared heuristic no longer buys a development card with cards that a goal one or two cards short needs. It still buys one from cards that goal does not need.
- Further heuristic fixes come from an audit of real games: the owner plays on a Release build with logs on and flags wrong-looking moves; each flaw the owner confirms becomes a test built from that logged position, then a fix.
- The benchmark is rerun after the guard, and the result is recorded beside the old one.

No public API changes. `Decision`, its `changedMind` flag and the existing search log wording stay as they are.

## Capabilities

### New Capabilities

- `ai-search`: how Captain and Admiral choose between the heuristic's move and the alternatives they play out, including how they behave when time is short.
- `ai-heuristic`: the move choices of the shared heuristic that every level from Mate up plays, starting with how it spends cards in the main phase and how a change to it is justified.

### Modified Capabilities

None. The project has no specs yet.

## Impact

- `Sources/SaltmarshAI/Search/RolloutSearch.swift`: `SearchBudget` gains two guard fields with defaults that keep today's rule; `choose` keeps per-sample margins and applies the paired guard.
- `Sources/SaltmarshAI/LevelProfile.swift`: Captain and Admiral budgets turn the guard on.
- `Sources/SaltmarshAI/HeuristicPolicy.swift`: the development-card line in `mainMove` checks the nearest goal first. Later audit fixes may touch `BoardFacts.swift`, `Goals.swift` and `HeuristicPolicy+Trades.swift`.
- `Package.swift`: `-O` for the `SaltmarshEngine` and `SaltmarshAI` targets in the Debug configuration, through `unsafeFlags`. This is allowed for a root or local path package; it would block publishing the package as a remote dependency, which the project does not do.
- Tests: `SearchDialTests`, `SavedGameRegressionTests` (with a new fixture the owner copies from their saves), `RolloutSearchTests`, `PolicyTests`, and new log fixtures from the audit.
- Benchmark numbers in the master plan (`docs/superpowers/plans/2026-11-02-saltmarsh-native-plan.md`, git-ignored) are updated.
