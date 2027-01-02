# Changelog

Record player-facing changes under **Unreleased** as they land. The release workflow uses the version's section below for GitHub release notes. [Preparing a release](docs/how-to-deploy-dmg.md#prepare-a-version)

## [Unreleased]

## [0.2.1]

### Fixed

- Fix macOS launch crash caused by missing `@executable_path/../Frameworks` runpath for `Sparkle.framework`, and add pre-signing checks for both `arm64` and `x86_64` slices. [#20](https://github.com/psenger/saltmarsh-isles/issues/20)

### Changed

- Remove iOS/iPadOS support so Saltmarsh Isles is a macOS-only app. [#20](https://github.com/psenger/saltmarsh-isles/issues/20)

## [0.2.0]

### Added

- In-app automatic updates for macOS powered by Sparkle 2, with automatic download and install enabled by default, a **Check for Updates…** menu item, a non-modal update banner, and **Settings → Updates** controls. [#8](https://github.com/psenger/saltmarsh-isles/issues/8)

### Changed

- Adopt a root `VERSION` file and `RELEASE_BUMP` workflow for preparing releases, with Sparkle appcast generation and deepest-first helper signing. [#10](https://github.com/psenger/saltmarsh-isles/issues/10)
- Add GitHub Actions CI for Swift package tests and update contributor, security, and community docs (`CONTRIBUTING.md`, `SECURITY.md`, `CODE_OF_CONDUCT.md`, and `docs/sparkle-key-backup.md`). [#11](https://github.com/psenger/saltmarsh-isles/issues/11)
- Move `saltmarsh-isles-spec.md` and `saltmarsh-isles.feature` into `docs/`. [#9](https://github.com/psenger/saltmarsh-isles/issues/9)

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
