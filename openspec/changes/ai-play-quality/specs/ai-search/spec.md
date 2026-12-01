# Spec Delta

## Purpose

Defines how the searching levels (Captain and Admiral) choose between the heuristic's own move and the alternatives they play out, so that searching never makes them weaker than the heuristic they are built on.

## ADDED Requirements

### Requirement: Search never plays worse than the heuristic when starved of time

A searching level given a small budget SHALL win at least as many games as Mate playing the same seat, over the same seeded games and seat order. The small budget is the Admiral's shipped budget cut to 14 guessed hands and 60 playouts with no time cap. This is checked on a release build.

#### Scenario: Starved search against Mate in the same seat

- **GIVEN** 40 seeded two-player games, each played once with Mate in both seats and once with the starved search in one seat
- **WHEN** the wins of that seat are counted in both runs
- **THEN** the starved search's win count is greater than or equal to Mate's win count in that seat

### Requirement: The heuristic's move stands unless an alternative is clear of the noise

When the guard is on, the search SHALL keep the heuristic's move unless an alternative has at least a minimum number of playouts paired with it (same guessed hand, same dice) and its mean paired margin gain is at least the hold-back plus a set multiple of that gain's standard error.

#### Scenario: Noise does not overrule the heuristic

- **GIVEN** a position where the unguarded search, on 14 hands and 60 playouts, changes its mind
- **WHEN** the same position and seed are searched with the guard on
- **THEN** the search returns the heuristic's move and does not report a change of mind

#### Scenario: A clear win still overrules

- **GIVEN** a position where one alternative wins the game outright and the heuristic's move does not
- **WHEN** it is searched with the guard on and enough playouts to meet the minimum
- **THEN** the search returns the winning alternative

#### Scenario: Identical gaps in every sample

- **GIVEN** an alternative whose margin gain over the heuristic's move is the same in every paired sample, so the standard error is zero
- **WHEN** that gain meets the hold-back and the pair count meets the minimum
- **THEN** the alternative is chosen; a zero spread neither blocks it nor causes an error

#### Scenario: No paired playouts

- **GIVEN** a position where no alternative ever pairs with the heuristic's move, because one of them is refused in every guessed hand
- **WHEN** it is searched with the guard on
- **THEN** the search returns the heuristic's move without error

### Requirement: Among eligible alternatives the largest gain wins

When several alternatives pass the guard, the search SHALL choose the one with the largest mean paired gain, and on a tie the one the heuristic listed first.

#### Scenario: Two alternatives pass

- **GIVEN** two alternatives that both pass the guard with different mean gains
- **WHEN** the search decides
- **THEN** it returns the alternative with the larger mean gain

### Requirement: The guard is set per level

The guard SHALL be configured per search budget and be off by default; with it off, the search SHALL choose exactly as it did before this change. The shipped Captain and Admiral budgets SHALL have it on.

#### Scenario: Existing budgets without the guard

- **GIVEN** a budget that does not set the guard
- **WHEN** any existing search test position is searched
- **THEN** the decision is the same as before this change

#### Scenario: Shipped levels

- **WHEN** the Captain or Admiral level profile is loaded
- **THEN** its search budget has the guard on

### Requirement: Search reporting is unchanged

The search SHALL keep reporting a decision's move, playouts, hands, elapsed time, out-of-time flag and change-of-mind flag, and the game log SHALL keep its existing wording for a search that kept its first instinct or changed its mind.

#### Scenario: Log line after a guarded decision

- **WHEN** a guarded search keeps the heuristic's move
- **THEN** the log says it "weighed" the moves "and stuck with its first instinct.", as it does today

### Requirement: A Debug build gives the search its real budget

A Debug build of the app SHALL run the engine and AI optimized, so that an Admiral decision in Debug reaches within a small factor of the hands and playouts the same decision reaches in Release. Debug-only code paths and checks SHALL still treat the build as Debug.

#### Scenario: Admiral decision on the owner's slow position

- **GIVEN** the owner's saved Admiral position from 2026-11-07
- **WHEN** one Admiral decision is made at the shipped budget in a Debug build and in a Release build
- **THEN** the Debug decision uses within a few times the hands and playouts of the Release one, not the 14 hands seen before this change

#### Scenario: Debug detection still works

- **WHEN** the test suite runs in a Debug build
- **THEN** the release-only tests are skipped exactly as before
