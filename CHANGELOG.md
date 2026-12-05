# Changelog

Record player-facing changes under **Unreleased** as they land. The release workflow uses the version's section below for GitHub release notes. [Preparing a release](docs/how-to-deploy-dmg.md#prepare-a-version)

## [Unreleased]

## [0.1.1]

### Changed

- Build, sign, notarize, and publish the Mac release with Make targets.

### Fixed

- Display Saltmarsh Isles with spaces in macOS Apps and categorise it as a game. [#6](https://github.com/psenger/saltmarsh-isles/issues/6)

## [0.1.0]

### Added

- Play Saltmarsh Isles on Mac with two to four seats, local pass and play, and five levels of AI opponents.
- Resume an in-progress game automatically and keep up to five named saves.
- Read the rules in the in-app help and review game events in the optional log.
- Hear Tink on gameplay buttons and Pop on accepted selections. [#3](https://github.com/psenger/saltmarsh-isles/issues/3)

### Fixed

- Captain and Admiral keep the heuristic move when the search has too little evidence to override it. AI opponents save resources for nearly affordable buildings and avoid playing Corner the Market against empty hands. [#1](https://github.com/psenger/saltmarsh-isles/issues/1)
