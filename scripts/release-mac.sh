#!/bin/bash
set -euo pipefail

die() {
  printf '%s\n' "$*" >&2
  exit 1
}

action=${1:-}
case "$action" in
  dmg|draft|publish) ;;
  *) die 'Use make release-dmg, make release-draft, or make release.' ;;
esac

repo=psenger/saltmarsh-isles
ref=${RELEASE_REF:-origin/main}
bundle_id=dev.psenger.SaltmarshIsles
root=$(git rev-parse --show-toplevel)
cd "$root"
if [[ $action != dmg ]]; then
  git fetch --no-tags origin main
fi
commit=$(git rev-parse --verify --end-of-options "$ref^{commit}")
if [[ $action != dmg ]]; then
  git merge-base --is-ancestor "$commit" origin/main || die "Release commit $commit has not been merged to origin/main."
fi
version=$(git show "$commit:VERSION" | tr -d '[:space:]')
[[ $version =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]] || die "Invalid VERSION at $commit."
project_version=$(git show "$commit:project.yml" | sed -n 's/^[[:space:]]*MARKETING_VERSION: "\([^"]*\)"[[:space:]]*$/\1/p')
[[ $project_version == "$version" ]] || die "project.yml MARKETING_VERSION ($project_version) does not match VERSION ($version) at $commit."
tag=v$version
asset=SaltmarshIsles-$version.dmg
appcast_asset=appcast.xml
release_dir="$root/build/distribution/$tag/$commit"
dmg="$release_dir/$asset"
appcast="$release_dir/$appcast_asset"
receipt="$release_dir/notary-submission.plist"
build_number=$(git rev-list --count "$commit")
sparkle_key_account=${SPARKLE_KEY_ACCOUNT:-saltmarsh-isles}
profile=(--keychain-profile "${NOTARY_PROFILE:-saltmarsh-notary}")
if [[ -n ${NOTARY_KEYCHAIN:-} ]]; then
  profile+=(--keychain "$NOTARY_KEYCHAIN")
fi

remote_tag_commit() {
  git ls-remote --tags origin "refs/tags/$tag" "refs/tags/$tag^{}" | awk -v tag="refs/tags/$tag" '
    $2 == tag { direct = $1 }
    $2 == tag "^{}" { peeled = $1 }
    END { if (peeled != "") print peeled; else if (direct != "") print direct }
  '
}

release_metadata() {
  gh api --paginate "repos/$repo/releases?per_page=100" \
    --jq ".[] | select(.tag_name == \"$tag\") | [.draft, .target_commitish, .html_url] | @tsv"
}

verify_dmg() {
  codesign --verify --verbose=2 "$1"
  xcrun stapler validate "$1"
  spctl --assess --type open --context context:primary-signature --verbose "$1"
}

download_asset() {
  local output=$1
  gh release download "$tag" --repo "$repo" --pattern "$asset" --output "$output"
  verify_dmg "$output"
  if [[ -f $dmg ]]; then
    cmp -s "$dmg" "$output" || die "GitHub's $asset differs from the local release artifact."
  fi
}

check_remote_release() {
  local current_tag_commit draft target url
  current_tag_commit=$(remote_tag_commit)
  [[ -z $current_tag_commit || $current_tag_commit == "$commit" ]] || die "$tag already points to $current_tag_commit."

  existing=$(release_metadata)
  if [[ -n $existing ]]; then
    IFS=$'\t' read -r draft target url <<< "$existing"
    if [[ $draft == false ]]; then
      [[ $current_tag_commit == "$commit" ]] || die "The published release tag does not resolve to $commit."
      download_asset "$scratch/published.dmg"
      printf '%s is already published and verified.\n%s\n' "$tag" "$url"
      exit 0
    fi
    [[ $target == "$commit" || $current_tag_commit == "$commit" ]] || \
      die "The $tag draft targets $target. To resume it, use RELEASE_REF=$target."
  fi
}

mkdir -p "$release_dir"
lock="$release_dir/.lock"
mkdir "$lock" || die "A release task is already using $release_dir."
scratch=''
cleanup() {
  if [[ -n $scratch ]]; then rm -rf "$scratch"; fi
  rmdir "$lock"
}
trap cleanup EXIT
trap 'exit 130' INT
trap 'exit 143' TERM
scratch=$(mktemp -d "$release_dir/work.XXXXXX")

existing=''
if [[ $action != dmg ]]; then
  remote_commit=$(gh api "repos/$repo/commits/$commit" --jq .sha)
  [[ $commit == "$remote_commit" ]] || die "GitHub does not have release commit $commit."
  check_remote_release
fi

if [[ ! -f $dmg ]]; then
  if ! xcrun notarytool history "${profile[@]}" --output-format plist >/dev/null; then
    die 'Set up the Apple notarization profile first. See docs/how-to-deploy-dmg.md.'
  fi
  identity_list=$(security find-identity -v -p codesigning)
  identities=$(awk '/"Developer ID Application:/ { print $2 }' <<< "$identity_list")
  identity=${SIGNING_IDENTITY:-$identities}
  [[ $identity =~ ^[[:xdigit:]]{40}$ ]] && grep -Fxiq "$identity" <<< "$identities" || \
    die 'Install a Developer ID Application identity. If there are several, set SIGNING_IDENTITY to its fingerprint.'

  source_dir="$scratch/source"
  package_dir="$scratch/package"
  mkdir "$source_dir" "$package_dir"
  git archive "$commit" | tar -xf - -C "$source_dir"
  (
    cd "$source_dir"
    SALTMARSH_BUILD_NUMBER="$build_number" \
    xcodebuild -project SaltmarshIsles.xcodeproj -scheme SaltmarshIsles \
      -configuration Release -destination 'generic/platform=macOS' \
      -derivedDataPath "$release_dir/DerivedData" \
      ARCHS='arm64 x86_64' ONLY_ACTIVE_ARCH=NO CODE_SIGNING_ALLOWED=NO \
      "PRODUCT_BUNDLE_IDENTIFIER=$bundle_id" \
      "MARKETING_VERSION=$version" \
      "CURRENT_PROJECT_VERSION=$build_number" build
  )
  app="$package_dir/SaltmarshIsles.app"
  ditto "$release_dir/DerivedData/Build/Products/Release/SaltmarshIsles.app" "$app"
  plist="$app/Contents/Info.plist"
  [[ $(plutil -extract CFBundleShortVersionString raw "$plist") == "$version" ]] || die 'Built app version does not match VERSION. Run make project before committing a version change.'
  [[ $(plutil -extract CFBundleIdentifier raw "$plist") == "$bundle_id" ]] || die 'Built app has an unexpected bundle ID.'
  executable="$app/Contents/MacOS/SaltmarshIsles"
  sparkle_fw="$app/Contents/Frameworks/Sparkle.framework"
  mac_rpath='@executable_path/../Frameworks'
  [[ -d $sparkle_fw ]] || die "Missing embedded framework at $sparkle_fw."
  for arch in arm64 x86_64; do
    lipo "$executable" -verify_arch "$arch" || die "Missing $arch slice in $executable."
    otool -arch "$arch" -l "$executable" | awk -v expected="$mac_rpath" '
      $1 == "cmd" { rpath = ($2 == "LC_RPATH") }
      rpath && $1 == "path" && $2 == expected && (NF == 2 || $3 == "(offset") { found = 1 }
      END { exit !found }
    ' || die "Could not verify $mac_rpath in $arch LC_RPATH for $executable."
  done

  sign_item() { codesign --force --options runtime --timestamp --sign "$identity" "$@"; }
  while IFS= read -r -d '' nested; do sign_item "$nested"; done < <(find "$sparkle_fw" -name "*.xpc" -print0)
  while IFS= read -r -d '' nested; do sign_item "$nested"; done < <(find "$sparkle_fw" -name "Updater.app" -print0)
  while IFS= read -r -d '' nested; do sign_item "$nested"; done < <(find "$sparkle_fw" -name "Autoupdate" -type f -print0)
  sign_item "$sparkle_fw"
  sign_item "$app"
  codesign --verify --deep --strict --verbose=2 "$app"
  ln -s /Applications "$package_dir/Applications"
  hdiutil create -volname 'Saltmarsh Isles' -srcfolder "$package_dir" -format UDZO "$scratch/$asset"
  codesign --timestamp --sign "$identity" --identifier "$bundle_id.dmg" "$scratch/$asset"
  mv "$scratch/$asset" "$dmg"
fi

codesign --verify --verbose=2 "$dmg"
if ! xcrun stapler validate "$dmg" >/dev/null 2>&1; then
  digest=$(shasum -a 256 "$dmg" | awk '{print $1}')
  if [[ ! -f $receipt ]]; then
    printf 'Submitting %s to Apple.\n' "$asset"
    xcrun notarytool submit "$dmg" "${profile[@]}" --output-format plist > "$scratch/notary-submission.plist"
    plutil -insert sha256 -string "$digest" "$scratch/notary-submission.plist"
    mv "$scratch/notary-submission.plist" "$receipt"
  fi
  [[ $(plutil -extract sha256 raw -o - "$receipt") == "$digest" ]] || die 'The signed DMG changed after it was submitted to Apple.'
  submission_id=$(plutil -extract id raw -o - "$receipt")
  printf 'Waiting for Apple notarization %s.\n' "$submission_id"
  xcrun notarytool wait "$submission_id" "${profile[@]}" --timeout 15m --output-format plist > "$scratch/notary-result.plist"
  status=$(plutil -extract status raw -o - "$scratch/notary-result.plist")
  if [[ $status != Accepted ]]; then
    xcrun notarytool log "$submission_id" "${profile[@]}" "$release_dir/notary-log.json"
    die "Apple returned $status. See $release_dir/notary-log.json."
  fi
  xcrun stapler staple "$dmg"
fi
verify_dmg "$dmg"
printf 'Verified DMG from %s\n' "$commit"
shasum -a 256 "$dmg"
if [[ $action == dmg ]]; then exit 0; fi

notes="$scratch/notes.md"
notes_option=(--generate-notes)
if git cat-file -e "$commit:CHANGELOG.md" 2>/dev/null; then
  git show "$commit:CHANGELOG.md" | awk -v heading="## [$version]" '
    index($0, heading) == 1 { active = 1; next }
    active && /^## / { exit }
    active { print }
  ' > "$notes"
  grep -q '[^[:space:]]' "$notes" || die "Add a [$version] section with release notes to CHANGELOG.md."
  notes_option=(--notes-file "$notes")
fi

# Generate and validate Sparkle appcast.xml after DMG is signed, notarized, and stapled.
generate_appcast_bin="$release_dir/DerivedData/SourcePackages/artifacts/sparkle/Sparkle/bin/generate_appcast"
if [[ ! -x $generate_appcast_bin ]]; then
  die "Sparkle generate_appcast not found at $generate_appcast_bin. Rebuild the release DMG first."
fi
appcast_dir="$scratch/appcast"
mkdir -p "$appcast_dir"
cp "$dmg" "$appcast_dir/$asset"
if [[ -s $notes ]]; then
  cp "$notes" "$appcast_dir/SaltmarshIsles-$version.md"
fi
appcast_args=(
  --download-url-prefix "https://github.com/$repo/releases/download/$tag/"
  --link "https://github.com/$repo/releases/tag/$tag"
  --full-release-notes-url "https://github.com/$repo/blob/$tag/CHANGELOG.md"
  --embed-release-notes
)
if [[ -n ${SPARKLE_ED_PRIVATE_KEY:-} ]]; then
  key_file="$scratch/sparkle_ed_private"
  printf '%s' "$SPARKLE_ED_PRIVATE_KEY" > "$key_file"
  chmod 600 "$key_file"
  appcast_args+=(--ed-key-file "$key_file")
else
  appcast_args+=(--account "$sparkle_key_account")
fi
"$generate_appcast_bin" "${appcast_args[@]}" "$appcast_dir"
mv "$appcast_dir/$appcast_asset" "$appcast"

escaped_version=${version//./\\.}
for pattern in \
  'sparkle:edSignature="[^"]' \
  "<sparkle:shortVersionString>${escaped_version}</sparkle:shortVersionString>" \
  "/releases/download/v${escaped_version}/SaltmarshIsles-${escaped_version}\\.dmg\""; do
  grep -qE "$pattern" "$appcast" || die "Generated $appcast_asset is missing expected pattern: $pattern"
done

check_remote_release
if [[ -z $existing ]]; then
  gh release create "$tag" --repo "$repo" --target "$commit" --title "Saltmarsh Isles $version" --draft "${notes_option[@]}"
elif [[ -s $notes ]]; then
  gh release edit "$tag" --repo "$repo" --notes-file "$notes"
fi

uploaded=$(gh release view "$tag" --repo "$repo" --json assets \
  --jq ".assets[] | select(.name == \"$asset\") | .name")
if [[ -z $uploaded ]]; then
  gh release upload "$tag" "$dmg" --repo "$repo"
fi
uploaded_appcast=$(gh release view "$tag" --repo "$repo" --json assets \
  --jq ".assets[] | select(.name == \"$appcast_asset\") | .name")
if [[ -z $uploaded_appcast ]]; then
  gh release upload "$tag" "$appcast" --repo "$repo"
fi
download_asset "$scratch/draft.dmg"
if [[ $action == publish ]]; then
  check_remote_release
  [[ -n $existing ]] || die "$tag no longer has a GitHub draft."
  gh release edit "$tag" --repo "$repo" --target "$commit" --draft=false --latest
  [[ $(remote_tag_commit) == "$commit" ]] || die "GitHub has not resolved $tag to $commit."
  published=$(gh release view "$tag" --repo "$repo" --json isDraft --jq .isDraft)
  [[ $published == false ]] || die "$tag is still a draft."
  download_asset "$scratch/published.dmg"
fi
gh release view "$tag" --repo "$repo" --json url --jq .url
