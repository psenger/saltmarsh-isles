# Publish Saltmarsh Isles for macOS

This guide produces `SaltmarshIsles-<version>.dmg` for macOS 14 or later on Apple silicon and Intel Macs. Publish the signed and notarized image on [Saltmarsh Isles Releases](https://github.com/psenger/saltmarsh-isles/releases).

Use a Mac with Xcode 26 or later, an Apple Developer Program team, and GitHub CLI (`gh`) signed in to an account that can publish releases in `psenger/saltmarsh-isles`. [Build requirements](../README.md#build-from-source) · [Apple’s packaging guide](https://developer.apple.com/documentation/xcode/packaging-mac-software-for-distribution)

`make dmg` creates a local test image at `build/SaltmarshIsles-<version>.dmg` with an ad hoc signed app. The release targets build the distribution image in `build/distribution/v<version>/<commit>/` and attach it to GitHub Releases.

## 1. Create the signing certificate

Check that **Developer ID Application** is available for your Apple Developer Program team. The identity appears when Keychain has the certificate and its private key.

```bash
security find-identity -v -p codesigning
```

If you need a certificate, sign in to Xcode as the team’s Account Holder. In **Settings → Accounts**, select the team, open **Manage Certificates**, click **+**, and select **Developer ID Application**. Run the command again to check that it appears. When several Developer ID identities are installed, pass the intended fingerprint with `SIGNING_IDENTITY=<fingerprint>`. [Apple’s certificate instructions](https://developer.apple.com/help/account/certificates/create-developer-id-certificates)

Keep the private signing key and notarization credentials in Keychain. [Apple’s signing identity guide](https://developer.apple.com/documentation/xcode/sharing-your-teams-signing-certificates)

## 2. Store the notarization credentials

Set up the `saltmarsh-notary` Keychain profile once on the Mac that submits the builds. Use the Team ID for the same Apple Developer Program team as the signing identity.

Generate an app-specific password for your Apple Account. Replace `you@example.com` and `YOUR_TEAM_ID` with your Apple Account email and Developer Team ID. [Apple’s password instructions](https://support.apple.com/en-us/102654)

```bash
xcrun notarytool store-credentials "saltmarsh-notary" \
  --apple-id "you@example.com" \
  --team-id "YOUR_TEAM_ID"
```

Enter the app-specific password at the secure prompt. `notarytool` stores the credentials in Keychain. [Apple’s notarization guide](https://developer.apple.com/documentation/security/customizing-the-notarization-workflow)

## Prepare a version

The root `VERSION` file is the single source of truth for the release version (`X.Y.Z`, no `v` prefix).

Add player-facing changes under `## [Unreleased]` as they land. To prepare the next version, run `make release-prepare` with either a SemVer bump (`RELEASE_BUMP=patch|minor|major`) or an explicit version (`RELEASE_VERSION=x.y.z`). It updates `VERSION`, syncs `MARKETING_VERSION` in `project.yml`, regenerates `SaltmarshIsles.xcodeproj`, and cuts the changelog section (auto-generating bullet entries from `git log` since the previous `v*` tag when `## [Unreleased]` is empty). Review, test, and merge those changes to `main` before publishing. [Changelog](../CHANGELOG.md) · [Contributing](../CONTRIBUTING.md#summary-workflow)

```bash
make release-prepare RELEASE_BUMP=patch
swift test
```

Or set an explicit version:

```bash
make release-prepare RELEASE_VERSION=0.2.0
```

Version `0.1.1` is already set in `VERSION`, `project.yml`, and `CHANGELOG.md`. Publish targets fetch `origin/main` by default. Set `RELEASE_REF` to the exact commit SHA to resume a draft from an earlier commit.

## Build and publish the Mac release

Sign in with `gh auth login` if needed, then create the draft.

```bash
make release-draft
```

**Stop after `make release-draft`.** Contributors and AI agents must wait for the repository owner to review the draft release notes and assets (the DMG and `appcast.xml`) on [GitHub Releases](https://github.com/psenger/saltmarsh-isles/releases).

The owner can publish in the GitHub UI or explicitly approve running `make release` for that draft. Do not run `make release` without that approval. AI agents must never publish on their own.

| Command | Result |
| --- | --- |
| `make release-dmg` | Build a universal app, sign the app and DMG, then notarize, staple, and verify the DMG locally. |
| `make release-draft` | Build and verify the DMG, then attach it and `appcast.xml` to a draft for owner review. |
| `make release` | With explicit owner approval, verify the draft download, publish it and its `v<version>` tag, then verify the tagged commit and the published download. |

The release script builds from the selected Git commit using the `SaltmarshIsles` scheme and bundle ID `dev.psenger.SaltmarshIsles`. It reads the matching changelog section from that commit. Older commits predating the changelog use GitHub-generated notes. Existing tags and drafts are checked against the selected commit before publishing.

A retry reuses a matching signed DMG and its saved Apple submission ID. If Apple is still processing the image when the wait times out, rerun the same target. A rejected submission leaves `notary-log.json` beside the DMG. [Apple’s notarization status documentation](https://developer.apple.com/documentation/security/customizing-the-notarization-workflow)

If the profile is stored in a specific Keychain, pass its path to the target. Use `NOTARY_PROFILE` to select a profile with a different name.

```bash
make release-draft NOTARY_KEYCHAIN="$HOME/Library/Keychains/login.keychain-db"
```

## Verify the published download

Download the DMG from the published release in a browser. Open it, drag **Saltmarsh Isles** to **Applications**, and launch it. Confirm Gatekeeper allows it to open and **About Saltmarsh Isles** shows the release version. [Apple’s distribution testing guide](https://developer.apple.com/documentation/xcode/packaging-mac-software-for-distribution) · [GitHub Releases](https://github.com/psenger/saltmarsh-isles/releases)
