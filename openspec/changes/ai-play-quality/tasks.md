# Tasks

Run inline and test-first, one commit per group unless a task says otherwise. Commit messages are plain conventional with no `Co-Authored-By` trailer. Nothing is pushed without the owner's word. Never run `make clean` or delete `build/` or `.build/`. The AI receives only `PlayerView`; `GameState` stays under `Search/` and `Bench/` (`BoundaryTests`).

## 1. Show that a starved search does worse than Mate

- [x] 1.1 In `Tests/AITests/SearchDialTests.swift`, add `static let starvedBudget: SearchBudget`, built from `LevelProfile.forLevel(.admiral).search!` with `samples = 14`, `playouts = 60`, `timeCap = nil`; verify it compiles with `swift build --build-tests`
- [x] 1.2 Add the release-only test `aStarvedSearchIsNeverWorseThanMate`: 40 seeds (`3000 + g`), seat `g % 2`; a baseline run with `[.mate, .mate]` counts that seat's wins, then a run with `SearchOpponent(level: .admiral, seed:, budget: Self.starvedBudget)` in that seat; `#expect(searchWins >= mateWins, "starved search won \(searchWins), Mate in the same seat \(mateWins)")`. Verify with `make dial` that it fails and `captainAtASmallBudgetBeatsMate` passes. If the new test passes, stop and report both counts to the owner before group 3
- [x] 1.3 Commit the failing test: `test(ai): a search starved of time must never play worse than Mate (fails today)`; verify with `git log -1`

## 2. Measure a real Admiral decision in Debug and Release

- [x] 2.1 Ask the owner to copy one of the two 20:09 Admiral saves into the repo (`! cp "$HOME/Library/Application Support/SaltmarshIsles/saves/<one>.json" Tests/AITests/Fixtures/admiral-slow-2026-11-07.json`); verify the file exists and decodes with `SavedGameRegressionTests.fixture(_:)`
- [x] 2.2 In `Tests/AITests/SavedGameRegressionTests.swift`, add `measuresAnAdmiralDecisionOnTheSavedPosition` (every build): decode the fixture, take `Engine.actingPlayer(s)`, make one decision with `SearchOpponent(level: .admiral, seed: 1)` at the shipped budget, print `PROBE <debug|release> samples=… playouts=… elapsed=… outOfTime=…` from `lastThought()`, and `#expect(Engine.isLegal(move, in: s))`; verify it passes with `swift test --filter measuresAnAdmiralDecision`
- [x] 2.3 Run it in Debug (`swift test --filter measuresAnAdmiralDecision`) and Release (`swift test -c release -Xswiftc -enable-testing --filter measuresAnAdmiralDecision`); verify Debug shows about 14 samples and is out of time, Release well above that, and record both PROBE lines for the owner
- [x] 2.4 Commit: `test(ai): measure one Admiral decision on the owner's slow position`; verify with `git log -1`

## 3. The noise guard

- [x] 3.1 In `Tests/AITests/RolloutSearchTests.swift`, add `starvedSearchKeepsTheHeuristicsChoice` (search `TestGames.midGame(seed: n, moves: 70)` for n in 1...30 for the first position where the unguarded 14-hand, 60-playout, `holdBack: 4` budget changes its mind, `#require` one exists, then expect the guarded budget with the same rng seed to return `candidates[0]` with `changedMind == false`), `aCertainWinStillOverrulesUnderTheGuard` (the `prefersTheWinningMove` position at 30 samples, 200 playouts, guard on), `guardWithNoPairsKeepsTheHeuristicsChoice` (the `aCandidateIllegalInASampleIsSkipped` position, guard on, expect `.steal(from: 1)`), and `aZeroSpreadGapStillOverrules`; verify `swift test --filter RolloutSearchTests` fails to compile on `minPlayouts`
- [x] 3.2 Add `minPlayouts: Int = 0` and `noiseMultiple: Double = 0` to `SearchBudget`, and in `RolloutSearch.choose` keep per-sample margins and apply the paired rule from design.md when either field is non-zero, the old unpaired rule otherwise; verify `swift test --filter "RolloutSearchTests|SearchOpponentTests|LogReplayAITests|SavedGameRegressionTests"` is all green, including the five existing `RolloutSearchTests`
- [x] 3.3 Set `minPlayouts: 24, noiseMultiple: 2` on the Captain and Admiral budgets in `LevelProfile.forLevel`, and add a test that both shipped budgets have the guard on; verify `swift test` is all green and the search log wording tests still pass
- [x] 3.4 Run `make dial`; verify `aStarvedSearchIsNeverWorseThanMate` and `captainAtASmallBudgetBeatsMate` both pass. If the Captain dial drops below 26 of 40, record the count and stop for the owner
- [x] 3.5 Commit: `fix(ai): the search keeps the heuristic's move unless an alternative is clear of the noise`, naming any test that pinned the old unpaired rule; verify with `git log -1`

## 4. Optimize the engine and AI in Debug builds

- [x] 4.1 Pre-check: verify `grep -rn "assert(" Sources/SaltmarshEngine Sources/SaltmarshAI` prints nothing, and note the Debug PROBE line from 2.3
- [x] 4.2 Add `swiftSettings: [.unsafeFlags(["-O"], .when(configuration: .debug))]` to the `SaltmarshEngine` and `SaltmarshAI` targets in `Package.swift`; verify the Debug probe (`swift test --filter measuresAnAdmiralDecision`) now reports within a few times the Release figures, not 14 samples
- [x] 4.3 Verify `swift test` is all green with the same release-only skips as before, and the app builds: `xcodebuild -project SaltmarshIsles.xcodeproj -scheme SaltmarshIsles -destination 'platform=macOS' -derivedDataPath <scratchpad>/dd build` reports BUILD SUCCEEDED
- [x] 4.4 Commit: `build: compile the engine and AI optimized in Debug, so an Xcode run gives the search its real budget`; verify with `git log -1`

## 5. The benchmark still passes

- [x] 5.1 Run `make bench` in the background (about 15 minutes); verify both criteria report PASS. If the Admiral's margin over Mate falls noticeably, report the table to the owner before changing `noiseMultiple`
- [x] 5.2 Paste the table into `docs/superpowers/plans/2026-11-02-saltmarsh-native-plan.md` as "Benchmark, <date>, after the noise guard", beside the 2026-11-07 one; verify the file shows both tables (git-ignored, nothing to commit)

## 6. Mate keeps the cards a close goal needs

- [x] 6.1 In `Tests/AITests/PolicyTests.swift`, add `keepsCityCardsInsteadOfBuyingACard` (`TestGames.afterSetup(seed: 1)`, seat 0 current, rolled, main phase, hands cleared, seat 0 holds `[.ore: 2, .grain: 2, .wool: 1]`, deck non-empty; `#require(Engine.legalMoves(s).contains(.buyDevCard))`, `#expect(decide(s) != .buyDevCard)`) and `buysACardWithCardsNoCloseGoalNeeds` (seat 0 holds `[.ore: 1, .grain: 2, .wool: 2, .timber: 1]`; `#require` that `Goals.nearest` is a settlement missing 1 clay, `#expect(decide(s) == .buyDevCard)`; if the board makes another goal nearer, choose a hand whose surplus over the nearest goal covers 1 wool, 1 grain and 1 ore); verify `swift test --filter PolicyTests` fails only on `keepsCityCardsInsteadOfBuyingACard`
- [x] 6.2 Add `HeuristicPolicy.spendsGoalCards(_:hand:plan:)` and guard the development-card line in `mainMove` with it, leaving roads unguarded; verify `swift test --filter PolicyTests` is green
- [x] 6.3 Verify `swift test` is all green including `DialTests`, and `make dial` passes both release dials
- [x] 6.4 Commit: `fix(ai): don't buy a development card with the cards a nearly-built city or settlement needs`; verify with `git log -1`

## 7. Audit real positions with the owner

This group repeats once per finding and runs while the owner plays.

- [x] 7.1 The owner plays one game against Mate and one against Admiral on the Release build (`make run`) with "Turn on logs" ticked, and pastes Copy log with a one-line note at each wrong-looking move; verify each paste is saved as `Tests/AITests/Fixtures/<short-name>.txt`
- [x] 7.2 For each paste, rebuild the game with `LogReplay.replay(LogReplay.lines(ofFile:))` up to the line before the move, and show the owner the legal moves, the heuristic's scores (`spotScore`, `cornerPips`, robber `weight`, `Goals.nearest`, `tradeToComplete`) and why it chose that move; verify the owner has ruled bug or not-a-bug on every paste
- [x] 7.3 For each confirmed bug, write a test named for the move (for example `secondSettlementPrefersNumberSpread`) that loads the fixture and asserts the owner's expected move, watch it fail, make the smallest fix in `BoardFacts.swift`, `Goals.swift`, `HeuristicPolicy.swift` or `HeuristicPolicy+Trades.swift`, and verify `swift test` is green; commit each as `fix(ai): <the move, in words>`
- [x] 7.4 After each batch of fixes, verify `swift test`, `make dial` and `make bench` all pass and the level order holds (Mate over Sailor over Deckhand; Captain and Admiral over Mate)

## 8. End to end

- [x] 8.1 Verify `swift test`, `make dial` (including the starved-search test) and `make bench` (both criteria PASS) all pass on the final tree
- [ ] 8.2 The owner plays one Admiral game on the Release build and one from an Xcode Debug run; verify the search log lines show full or near-full budgets with few or no "out of time" marks

## Workflow follow-up

- Close GitHub issue 1 once the owner accepts the result.
- Archive the change with `/opsx:archive` after the owner's review.
