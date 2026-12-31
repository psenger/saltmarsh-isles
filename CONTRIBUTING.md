# Contributing to Saltmarsh Isles

Thanks for your interest. Bug reports, rule corrections, screen polish, and new features are all
welcome. This guide is the operational contract for both **human developers** and **AI coding
agents** — from raising an issue to shipping a signed Mac release.

- Project overview and install: [README.md](./README.md)
- Release history: [CHANGELOG.md](./CHANGELOG.md)
- Mac release runbook: [docs/how-to-deploy-dmg.md](./docs/how-to-deploy-dmg.md)
- Security disclosures: [SECURITY.md](./SECURITY.md)
- Community expectations: [CODE_OF_CONDUCT.md](./CODE_OF_CONDUCT.md)
- License: [LICENSE](./LICENSE) (MIT)

`.github/CODEOWNERS` is intentionally not used in this repository. `AGENTS.md` and
`.github/PULL_REQUEST_TEMPLATE.md` are not currently configured (tracked in
[issue #11](https://github.com/psenger/saltmarsh-isles/issues/11)).

## Raising issues and logging bugs

Use the repository's issue forms in [`.github/ISSUE_TEMPLATE/`](./.github/ISSUE_TEMPLATE/). Do not
report security vulnerabilities in a public issue — follow [SECURITY.md](./SECURITY.md).

### Logging a bug

Use [`.github/ISSUE_TEMPLATE/bug_report.yml`](./.github/ISSUE_TEMPLATE/bug_report.yml). Include:

- What happened and what you expected
- Minimal steps to reproduce (name seats by colour: Crimson, Cobalt, Amber, Ivory)
- Game setup (player count, AI seats, and turn phase)
- Platform (iPhone, iPad, Mac, `swift test`, or Xcode build), OS/Xcode versions, and commit hash
- Game log lines from the Log tab (tick **Turn on logs**, then tap **Copy log**), screenshots, or a
  saved game

If the bug involves a rule, check [docs/saltmarsh-isles-spec.md](./docs/saltmarsh-isles-spec.md) first — it is
the source of truth for how the game plays.

### Requesting a new feature

Open a feature request with
[`.github/ISSUE_TEMPLATE/feature_request.yml`](./.github/ISSUE_TEMPLATE/feature_request.yml) before
implementing rule changes or larger features. Include:

- Problem statement (what is awkward, missing, or slow at the table)
- Proposed behaviour or change
- Game area, affected platforms, and whether the rules change
- Alternatives or workarounds considered

## Feature and bug workflow

```mermaid
flowchart LR
  A["Open issue (feature or bug)"] --> B["Agree on scope and rules"]
  B --> C["Cut branch from main"]
  C --> D["Spec / failing test + change"]
  D --> E["Local tests pass"]
  E --> F["Open PR linking issue"]
  F --> G["1 approving review"]
  G --> H["Merge & release via make"]
```

### New feature or rule change

1. Open an issue describing the problem and expected behaviour so we can agree before code, spec,
   and scenarios all move together.
2. Branch from an up-to-date `main` (see [Branching strategy](#branching-strategy)).
3. Update [docs/saltmarsh-isles-spec.md](./docs/saltmarsh-isles-spec.md),
   [docs/saltmarsh-isles.feature](./docs/saltmarsh-isles.feature), tests, and code together.
4. Run local verification, update [CHANGELOG.md](./CHANGELOG.md) under **Unreleased** for
   player-facing changes, and open a PR linking the issue (`Closes #<n>` or `Refs #<n>`).
5. Address review feedback and wait for the required approval before merging.

### Bug fix

1. Confirm a bug issue exists (or open one with reproduction steps and game logs).
2. Reproduce the failure — preferably with a failing unit test or Gherkin scenario first.
3. Branch from `main`, apply the minimal fix, and verify the full test suite passes.
4. Open a PR linking the issue (`Fixes #<n>`). Small fixes (typos, a wrong cost in a label, a
   missing accessibility label) can go straight to a PR, though all changes still merge through a
   reviewed PR because `main` is protected by a ruleset.

Note: `.github/CODEOWNERS` is intentionally not used; PR reviews currently require 1 approving
review from a repository contributor (repository admins can bypass the ruleset).

## Branching strategy

**Model:** **GitHub Flow** — `main` is the single long-lived branch. All changes land through
short-lived topic branches and pull requests. There are no `develop` or long-lived release branches.

These settings match the live GitHub repository and the active `default-branch-protection` ruleset
(ID `26669899`):

| Setting | Value |
|---|---|
| Default branch | `main` |
| Direct pushes / force-pushes | Blocked on `main` (`non_fast_forward`, `deletion` rules) |
| Pull request required | Yes — `1` approving review required |
| Dismiss stale reviews on push | Yes |
| Extra approval for unattributed changes | Yes |
| Require CODEOWNERS review | No (`.github/CODEOWNERS` not used) |
| Required status checks | `Swift package tests` ([`.github/workflows/ci.yml`](./.github/workflows/ci.yml)) |
| Allowed merge methods | `merge`, `squash`, `rebase` (all enabled) |
| Delete branch on merge | Yes (`deleteBranchOnMerge: true`) |
| Bypass actors | Repository Admin role (`always`) |

### How to cut a branch

Always branch from an up-to-date `main`:

```bash
git checkout main
git pull origin main
git checkout -b fix/42-short-slug
```

Include the issue number when one exists. GitHub deletes head branches automatically on merge.

### Branch naming

Observed prefixes in repository history:

| Prefix | Use for | Example |
|---|---|---|
| `feature/` | New features | `feature/3-click-sounds-signed-dmg` |
| `fix/` | Bug fixes | `fix/6-macos-apps-discovery` |
| `hotfix/` | Urgent fixes | `hotfix/1-ai-play-quality` |
| `chore/` | Tooling, release automation, maintenance | `chore/mac-release-automation` |
| `docs/` | Documentation only | `docs/11-update-contributing` |

### Commit conventions

Follow the Conventional Commits format used in the history:

```text
feat(app): animate rolls and payouts, show awards, and explain a grey Offer
fix(app): grey the Give and Get labels on a disabled trade row
test(gherkin): feature file parser and step registry
docs: rewrite the README for the native app
build: automate signed Mac releases
chore: ignore the superpowers working files
```

- **Types:** `feat`, `fix`, `test`, `docs`, `chore`, `build`
- **Scopes (optional):** `engine`, `ai`, `game`, `app`, `gherkin`, `ui`
- Write the subject in the imperative, lower case, with no trailing full stop. Say what changed for
  the player or reader, not which files moved.

## Getting started with development

### Prerequisites

- macOS with **Xcode 26 or later** (the app icon uses the `.icon` format). Tested with Xcode 27.2.
- Swift 6 (bundled with Xcode; strict concurrency is set to `complete`).
- [XcodeGen](https://github.com/yonaskolb/XcodeGen) (`brew install xcodegen`) — only needed when
  adding/moving/deleting files under `App/` or `AppUITests/`, or editing `project.yml`.
- iOS 17.5 simulator runtime with iPhone 15 Pro (for `make ios` and UI tests).
- GitHub CLI (`gh`) and an Apple Developer ID certificate — only needed for publishing signed Mac
  releases.

### Local setup

```bash
git clone https://github.com/psenger/saltmarsh-isles.git
cd saltmarsh-isles
swift test                      # engine, AI, game, and Gherkin tests (no Xcode project needed)
open SaltmarshIsles.xcodeproj   # run the app from Xcode
make help                       # list every make target
```

Two extra setup notes:

- **Real iPhone or iPad:** add your signing team in `Config/Local.xcconfig` (gitignored). See
  [README.md — iPhone and iPad](./README.md#iphone-and-ipad).
- **Xcode project regeneration:** run `make project` and commit the updated
  `SaltmarshIsles.xcodeproj` after changing `project.yml` or adding/moving/deleting files under
  `App/` or `AppUITests/`. Files under `Sources/` and `Tests/` are picked up by Swift Package
  Manager automatically.
- **Help book:** after editing rules text in `Sources/SaltmarshGame/Help.swift`, run
  `make helpbook` to rebuild `App/SaltmarshIsles.help` and its search indexes.

### Build outputs

Each Make target prints where it wrote its output as its last line:

| Target | Output |
|---|---|
| `make mac` | Debug app in `~/Library/Developer/Xcode/DerivedData/SaltmarshIsles-<hash>/Build/Products/Debug/` |
| `make ios` | Debug app in the same DerivedData folder, under `Build/Products/Debug-iphonesimulator/` |
| `make build` | Release app in `build/Build/Products/Release/` |
| `make run` | `make build` app copied to `~/Applications/SaltmarshIslesDev/` and opened |
| `make dmg` | Ad hoc signed Release DMG at `build/SaltmarshIsles-<version>.dmg` |
| `swift test`, `make dial`, `make bench` | Swift Package Manager's `.build/` |

`make clean` removes `build/`, `.build/`, and this project's DerivedData (not
`~/Applications/SaltmarshIslesDev/`).

## Agentic SDLC

This repository uses [OpenSpec](./openspec/config.yaml) for structured AI-assisted planning and
change tracking. No root `AGENTS.md` or `CLAUDE.md` file exists yet (tracked in
[issue #11](https://github.com/psenger/saltmarsh-isles/issues/11)).

- **Committed OpenSpec files:** `openspec/config.yaml`, `openspec/specs/`, and
  `openspec/changes/<change>/` (e.g. `openspec/changes/ai-play-quality/`).
- **Local agent working files (gitignored):** `.claude/`, `.agents/`, `.superpowers/`, and
  `docs/superpowers/`.
- **Workflow phases:** Open/align issue → explore/propose/design in `openspec/changes/` (for larger
  changes) → implement with tests → run verification gates → open PR → human review & merge.
- **Autonomous actions:** reading the repo, drafting specs or OpenSpec proposals, writing tests and
  code on a topic branch, running local test suites, opening issues/PRs.
- **Human-gated actions:** agreeing on rule changes, adding package dependencies, changing release
  signing/notarization configuration, approving/merging PRs, and publishing GitHub Releases.
  Contributors and AI agents must **stop after `make release-draft`**. Wait for the repository owner
  to review the draft release notes and assets on GitHub and either publish in the GitHub UI or
  explicitly approve running `make release`. AI agents must never publish on their own.

## Specs and artifacts

| Artifact type | Location | Naming convention | Committed? |
|---|---|---|---|
| Game rules & build spec | `docs/saltmarsh-isles-spec.md` | `kebab-case.md` | Yes |
| Gherkin acceptance scenarios | `docs/saltmarsh-isles.feature` | `kebab-case.feature` | Yes |
| OpenSpec change proposals & tasks | `openspec/changes/<slug>/` | `kebab-case` directory | Yes |
| Archived OpenSpec changes | `openspec/changes/archive/` | OpenSpec archive layout | Yes |
| Game log replay contract | `docs/game-log.md` | `kebab-case.md` | Yes |
| Mac release runbook | `docs/how-to-deploy-dmg.md` | `kebab-case.md` | Yes |
| README screenshots | `docs/images/` | `kebab-case.png` | Yes |
| Local agent plans & handoffs | `docs/superpowers/`, `.superpowers/`, `.claude/`, `.agents/` | Tool-managed | No (gitignored) |
| Build, test, and DMG outputs | `build/`, `.build/`, `TestResults/`, `*.xcresult`, `*.dmg` | Tool-managed | No (gitignored) |
| Local signing config | `Config/Local.xcconfig` | Fixed filename | No (gitignored) |

**Lifecycle:** draft (in an issue or `openspec/changes/<slug>/`) → agreed/approved → implemented
(code, tests, and `docs/saltmarsh-isles-spec.md` updated in the same PR) → archived
(`openspec/changes/archive/`).

## Documentation layout and naming conventions

| Path | Purpose | Naming rule |
|---|---|---|
| `README.md` | Project overview, install, rules summary, architecture map | Fixed root filename |
| `CONTRIBUTING.md` | Contributor and AI agent workflow (this file) | Fixed root filename |
| `CHANGELOG.md` | Player-facing release notes (`## [Unreleased]` → `## [x.y.z]`) | Fixed root filename |
| `docs/*.md` | Deep reference docs and operational runbooks | `kebab-case.md` |
| `docs/images/` | Screenshots embedded in `README.md` | `kebab-case.png` |

Keep each topic in a single source of truth — link to `README.md`, `CHANGELOG.md`,
`docs/game-log.md`, or `docs/how-to-deploy-dmg.md` instead of duplicating them here. Write headings
in sentence case and use plain words over jargon. If a stanza in `CONTRIBUTING.md` grows beyond a
short summary (~40–60 lines), extract it to `docs/<topic>.md` and link to it.

## Architecture rules that affect changes

The [README architecture section](./README.md#architecture) maps the modules. Keep these rules in
mind:

- **The engine has no UI code.** `Sources/SaltmarshEngine/` is pure Swift. Put SwiftUI changes in
  `SaltmarshGame` or `App/`.
- **The engine is the only place rules live.** Screens and AI opponents ask the engine what is
  legal; they never compute legality themselves.
- **Opponents see only their own seat.** An AI receives a `PlayerView`, never the full `GameState`.
- **The spec is the source of truth for the rules.** Update `docs/saltmarsh-isles-spec.md` in the same
  PR when gameplay changes.
- **The log is a replay contract.** A game must rebuild from its log alone (`LogReplayTests`). When
  changing a log line, update the scenario that pins its wording and [docs/game-log.md](./docs/game-log.md).
- **UI copy and accessibility:** keep status, header, and button strings in
  `Sources/SaltmarshGame/Strings.swift`, matching `docs/saltmarsh-isles.feature` word for word. Respect
  Reduce Motion in animations.
- **No new dependencies without an issue first.** The Swift package currently has none.

## Testing, quality gates, and Definition of Done

### Testing approach

Every behaviour change needs a test:

- **Unit tests (Swift Testing: `@Test`, `#expect`)** live in `Tests/EngineTests`, `Tests/AITests`,
  and `Tests/GameTests`. Reuse seeded boards and helpers in `Sources/SaltmarshTestSupport/` before
  hand-building a `GameState`.
- **BDD acceptance scenarios** live in [docs/saltmarsh-isles.feature](./docs/saltmarsh-isles.feature) under
  `Rule:` blocks. Use seat colours Crimson, Cobalt, Amber, and Ivory, and write "taps" for clicks
  or taps. Run `swift test --filter GherkinTests`; register new steps in `Tests/GherkinTests/Steps/`
  (and add any new `Steps/*.swift` file's `register…` function to `StepLibrary.groups`). Tag a
  scenario `@ui` only when it needs the running app.
- **UI tests (XCUITest)** live in `AppUITests/` and run on the iOS simulator or Mac.

### Quality gates

| Gate | Local command | Enforced in CI? |
|---|---|---|
| Package tests (engine, AI, game, Gherkin) | `swift test` | Required — [`.github/workflows/ci.yml`](./.github/workflows/ci.yml) (`Swift package tests` on `macos-latest`) |
| AI search dial test (release build) | `make dial` | No (local only — manual pre-PR check for AI search/evaluator changes) |
| AI benchmark (optional spot check) | `make bench BENCH_ARGS="--fast --games 4"` | No (local only — manual pre-PR check for AI tuning) |
| iOS UI tests (when touching screens) | See command below | Not yet |
| Full package + Mac Xcode test scheme | `make test` | Not yet |
| Warning-free Swift 6 strict concurrency build | `swift test` / `make mac` | Built as part of `swift test` in CI |

Run the iOS UI tests when you touch a screen:

```bash
xcodebuild test -project SaltmarshIsles.xcodeproj -scheme SaltmarshIsles \
  -destination 'platform=iOS Simulator,name=iPhone 15 Pro,OS=17.5' \
  -only-testing:AppUITests
```

Note: `make test` runs `swift test` then the full scheme on macOS. The Mac UI test runner can stop
with `"Authentication cancelled"` unless someone is present to approve its prompt. Long-running AI
simulations, benchmarks, and release-mode tournaments (`make dial`, `make bench`) are strictly local
and intentionally excluded from CI; run `make dial` manually before opening a PR when touching AI
search or evaluation.

### Definition of Done (DoD)

Before requesting review or merging:

- [ ] Linked issue describes the problem/acceptance criteria (for features or rule changes)
- [ ] Changes are surgical and scoped strictly to the linked issue (no unrelated edits)
- [ ] **All** test suites pass — `swift test` (plus UI tests for screen changes and `make dial` for
      AI search/evaluator changes), with a failing test/scenario reproducing bugs first where possible
- [ ] Zero new warnings under Swift 6 strict concurrency (`complete`)
- [ ] `docs/saltmarsh-isles-spec.md`, `docs/saltmarsh-isles.feature`, `README.md`, `docs/game-log.md`, and
      `CHANGELOG.md` (**Unreleased**) are updated where behaviour, copy, or interfaces changed
- [ ] Screen changes include screenshots from both an iPhone and a Mac
- [ ] Regenerated `SaltmarshIsles.xcodeproj` committed if `make project` was run, and help book
      rebuilt if `Sources/SaltmarshGame/Help.swift` changed
- [ ] No unintended files, secrets, or gitignored scratch artifacts included
- [ ] Required approving review obtained

## Deployment, artifact storage, and distribution

Releases are built, signed, notarized, and published from a Mac using Make targets backed by
`scripts/prepare-release.sh` and `scripts/release-mac.sh`. There is no automated GitHub Actions
release pipeline.

Full setup (Developer ID Application certificate, `saltmarsh-notary` Keychain profile, verification
checklist) lives in [docs/how-to-deploy-dmg.md](./docs/how-to-deploy-dmg.md).

### Summary workflow

1. Add player-facing entries under `## [Unreleased]` in [CHANGELOG.md](./CHANGELOG.md).
2. Run `make release-prepare RELEASE_BUMP=patch|minor|major` (or `RELEASE_VERSION=x.y.z`) to update
   `VERSION`, sync `MARKETING_VERSION` in `project.yml`, regenerate `SaltmarshIsles.xcodeproj`, and
   cut the changelog section (auto-generating entries from `git log` if `## [Unreleased]` is empty).
   Review, test, and merge to `main`.
3. Run `make release-draft` from `origin/main` to build, sign, notarize, and upload the DMG
   (requires `gh` auth and Keychain signing credentials). **Stop here.**
4. The repository owner reviews the draft release notes and assets (DMG and `appcast.xml`) on
   [GitHub Releases](https://github.com/psenger/saltmarsh-isles/releases). The owner either publishes
   in the GitHub UI or explicitly approves running `make release` for that draft. Contributors and
   AI agents must not run `make release` without that approval.

| Command | Result |
|---|---|
| `make release-dmg` | Builds universal (`arm64` + `x86_64`) app, signs app and DMG, notarizes, staples, and verifies locally |
| `make release-draft` | Builds and verifies the DMG, then attaches it and `appcast.xml` to a draft for owner review |
| `make release` | With explicit owner approval, verifies the draft download, publishes the release and `v<version>` tag, and re-verifies the published DMG |

### Artifact storage and distribution

| Artifact | Built by | Stored in | Distributed via |
|---|---|---|---|
| `SaltmarshIsles-<version>.dmg` (signed, notarized, universal macOS 14+) | `scripts/release-mac.sh` | GitHub Releases (`psenger/saltmarsh-isles`) | Direct download from [Releases](https://github.com/psenger/saltmarsh-isles/releases) |
| Local release working artifacts & notary receipt | `scripts/release-mac.sh` | `build/distribution/v<version>/<commit>/` (gitignored) | Local only |
| iOS / iPadOS app | Xcode | Not distributed centrally | Build from source with Xcode (see [README.md](./README.md#iphone-and-ipad)) |

## License

By contributing, you agree that your work is released under the [MIT License](./LICENSE) that covers
the rest of the project.
