# Spec Delta

## Purpose

Defines the move choices of the shared heuristic that Mate plays and that Captain and Admiral search on top of, and how a change to those choices is justified and checked.

## ADDED Requirements

### Requirement: A development card is not bought with cards a close goal needs

In the main phase, when the seat's nearest build goal is one or two cards short, the heuristic SHALL NOT buy a development card if the cards left over after that goal's cost do not pay for the development card.

#### Scenario: Cards a city needs

- **GIVEN** Mate in the main phase holding 2 ore, 2 grain and 1 wool, with a settlement it can upgrade, a non-empty development deck, and buying a development card legal
- **WHEN** Mate chooses a move
- **THEN** it does not buy a development card

#### Scenario: Cards no close goal needs

- **GIVEN** Mate in the main phase with a nearest goal one or two cards short, and a hand whose cards beyond that goal's cost include 1 wool, 1 grain and 1 ore
- **WHEN** Mate chooses a move and nothing it prefers to a development card is legal
- **THEN** it buys a development card

#### Scenario: No close goal

- **GIVEN** Mate in the main phase whose nearest goal is three or more cards short, or with no available goal
- **WHEN** buying a development card is legal and nothing it prefers is legal
- **THEN** it buys a development card, as it does today

### Requirement: A heuristic change comes from a position the owner called wrong

Each change to the heuristic's move choices, other than the development-card rule above, SHALL be justified by a logged game position the owner has flagged and confirmed as a bad move. That position SHALL be kept as a test fixture, and a test named for the move SHALL fail before the change and pass after it.

#### Scenario: A confirmed finding

- **GIVEN** a game log the owner pasted at a move they called wrong, and the owner confirmed it is a bug after seeing why the heuristic chose it
- **WHEN** the fix lands
- **THEN** the log is kept under the AI test fixtures and a test rebuilt from it asserts the move the owner expects

### Requirement: The level order holds after any heuristic change

After any change to the heuristic, Mate SHALL still beat Sailor, Sailor SHALL still beat Deckhand, Mate SHALL still beat Deckhand, and Captain and Admiral SHALL still beat Mate, by the existing dial and benchmark criteria.

#### Scenario: Dial and benchmark after a fix

- **WHEN** a heuristic change is made
- **THEN** the package tests, the release dial tests and the benchmark all pass their existing thresholds
