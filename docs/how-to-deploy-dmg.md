# Publish Saltmarsh Isles for macOS

This guide produces `SaltmarshIsles-<version>.dmg` for macOS 14 or later on Apple silicon and Intel Macs. Publish the signed and notarized image on [Saltmarsh Isles Releases](https://github.com/psenger/saltmarsh-isles/releases).

Use a Mac with Xcode 26 or later, an Apple Developer Program team, and GitHub CLI (`gh`) signed in to an account that can publish releases in `psenger/saltmarsh-isles`. [Build requirements](../README.md#build-from-source) · [Apple’s packaging guide](https://developer.apple.com/documentation/xcode/packaging-mac-software-for-distribution)

`make dmg` creates a local test image at `build/SaltmarshIsles-<version>.dmg` with an ad hoc signed app. The release steps below put the Developer ID signed image in `build/distribution/v<version>/`.

## 1. Create the signing certificate

Copy the fingerprint next to the **Developer ID Application** entry for your Apple Developer Program team. The identity appears when Keychain has the certificate and its private key.

```bash
security find-identity -v -p codesigning
```

If you need a certificate, sign in to Xcode as the team’s Account Holder. In **Settings → Accounts**, select the team, open **Manage Certificates**, click **+**, and select **Developer ID Application**. Run the command again and copy the fingerprint from the team’s entry. [Apple’s certificate instructions](https://developer.apple.com/help/account/certificates/create-developer-id-certificates)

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

## 3. Build and sign the DMG

Start at the root of a clean checkout of the release commit. The app version comes from `MARKETING_VERSION` in `project.yml`. If you change it, run `make project` and commit `project.yml` and the regenerated `SaltmarshIsles.xcodeproj` together before building. [How this repo generates the Xcode project](../CONTRIBUTING.md#setting-up)

Run `gh auth login` if GitHub CLI needs you to sign in. Run these commands from the repo root and keep the same Terminal session for the rest of the guide. `git status --short` should print nothing. The last command should print the same commit hash as `git rev-parse HEAD`.

```bash
git status --short
gh auth status
repo="psenger/saltmarsh-isles"
version="$(sed -n 's/^[[:space:]]*MARKETING_VERSION: "\([^"]*\)"[[:space:]]*$/\1/p' project.yml)"
tag="v$version"
release_commit="$(git rev-parse HEAD)"
release_dir="build/distribution/$tag"
dmg="$release_dir/SaltmarshIsles-$version.dmg"
gh api "repos/$repo/commits/$release_commit" --jq .sha
```

Replace the fingerprint placeholder with the value from step 1. This command builds the checked-in `SaltmarshIsles` scheme for both Mac architectures and sets the release bundle ID to `dev.psenger.SaltmarshIsles`, even when `Config/Local.xcconfig` supplies a different ID for iPhone development.

```bash
(
  set -e
  identity="PASTE_DEVELOPER_ID_APPLICATION_FINGERPRINT"
  bundle_id="dev.psenger.SaltmarshIsles"
  derived_data="build/distribution/DerivedData"

  test -n "$version"
  test -z "$(git status --porcelain)"
  test "$release_commit" = "$(git rev-parse HEAD)"
  xcodebuild -project SaltmarshIsles.xcodeproj -scheme SaltmarshIsles \
    -configuration Release -destination 'generic/platform=macOS' \
    -derivedDataPath "$derived_data" \
    ARCHS='arm64 x86_64' ONLY_ACTIVE_ARCH=NO CODE_SIGNING_ALLOWED=NO \
    "PRODUCT_BUNDLE_IDENTIFIER=$bundle_id" build

  mkdir -p "$release_dir"
  staging="$(mktemp -d "$release_dir/staging.XXXXXX")"
  app="$staging/SaltmarshIsles.app"
  ditto "$derived_data/Build/Products/Release/SaltmarshIsles.app" "$app"
  plist="$app/Contents/Info.plist"
  test "$(plutil -extract CFBundleShortVersionString raw "$plist")" = "$version"
  test "$(plutil -extract CFBundleIdentifier raw "$plist")" = "$bundle_id"
  lipo "$app/Contents/MacOS/SaltmarshIsles" -verify_arch arm64
  lipo "$app/Contents/MacOS/SaltmarshIsles" -verify_arch x86_64
  codesign --force --options runtime --timestamp --sign "$identity" "$app"
  codesign --verify --deep --strict --verbose=2 "$app"

  ln -s /Applications "$staging/Applications"
  hdiutil create -volname "Saltmarsh Isles" -srcfolder "$staging" \
    -ov -format UDZO "$dmg"
  codesign --timestamp --sign "$identity" --identifier "$bundle_id.dmg" "$dmg"
  codesign --verify --verbose=2 "$dmg"
)
```

If the block fails, correct the error and run it again. Continue once both signatures verify. The app uses the hardened runtime and a secure timestamp. [Apple’s signing requirements](https://developer.apple.com/documentation/security/notarizing-macos-software-before-distribution)

## 4. Notarize the DMG

1. Submit the DMG to Apple.

   ```bash
   xcrun notarytool submit "$dmg" --keychain-profile "saltmarsh-notary" --wait
   ```

2. Check that the status is **Accepted**. If Apple rejects the DMG, use the submission ID to read the log. Correct the errors before you submit the DMG again. [Apple’s log instructions](https://developer.apple.com/documentation/security/customizing-the-notarization-workflow#Check-the-status-of-your-request)

   ```bash
   xcrun notarytool log SUBMISSION_ID --keychain-profile "saltmarsh-notary"
   ```

3. Attach the notarization ticket to the DMG. Apple calls this step *stapling*.

   ```bash
   xcrun stapler staple "$dmg"
   ```

4. Check the notarization ticket and ask Gatekeeper to assess the disk image. Continue when both checks pass.

   ```bash
   xcrun stapler validate "$dmg"
   spctl --assess --type open --context context:primary-signature --verbose "$dmg"
   ```

   [Apple’s disk image signature check](https://developer.apple.com/library/archive/technotes/tn2206/)

## 5. Publish the GitHub release

1. Check the tag on `psenger/saltmarsh-isles`.

   ```bash
   git ls-remote --tags "https://github.com/$repo.git" "refs/tags/$tag" "refs/tags/$tag^{}"
   ```

   No output means the tag is available. If it exists, the commit must equal `$release_commit`. For an annotated tag, compare the line ending in `^{}`.

2. Create a draft release with the stapled DMG attached. GitHub uses `--target` to create the tag at `$release_commit` when the tag is new. [GitHub CLI release instructions](https://cli.github.com/manual/gh_release_create)

   ```bash
   gh release create "$tag" "$dmg" \
     --repo "$repo" \
     --target "$release_commit" \
     --title "Saltmarsh Isles $version" \
     --generate-notes --draft
   ```

3. Open the draft, check the release notes and the `SaltmarshIsles-<version>.dmg` attachment, then click **Publish release**. [GitHub Releases](https://github.com/psenger/saltmarsh-isles/releases)

## 6. Verify the published download

Download the DMG from the published release in a browser so macOS can assess the download. Open the DMG, drag **Saltmarsh Isles** to **Applications**, and launch it from there. Confirm Gatekeeper allows it to open normally and **About Saltmarsh Isles** shows the release version. [Apple’s distribution testing guide](https://developer.apple.com/documentation/xcode/packaging-mac-software-for-distribution)

After verifying the first signed release, update the Mac install section to point readers to the signed download and remove the temporary **Open Anyway** instructions. [README](../README.md#install-on-a-mac)
