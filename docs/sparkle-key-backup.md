# Backing up and restoring the Sparkle 2 signing key

Sparkle 2 signs every appcast update with an Ed25519 private key stored in macOS Keychain.
Losing this key prevents existing installs from accepting future auto-updates.

This guide uses generic placeholders:

- `<keychain-account>`: the Keychain account name used when generating the key
- `<App Name>`: the application name
- `<owner>/<repo>`: the GitHub repository slug

Never print, commit, or paste the private key into an issue, pull request, or chat message.

## Prerequisites

- macOS with **Strongbox** installed
- Sparkle's `generate_keys` binary from the resolved Swift Package Manager artifacts (for example,
  inside `DerivedData/SourcePackages/artifacts/sparkle/Sparkle/bin/generate_keys`)

Set a variable pointing to `generate_keys`:

```bash
SPARKLE_GENERATE_KEYS="/path/to/DerivedData/SourcePackages/artifacts/sparkle/Sparkle/bin/generate_keys"
```

## 1. Export the private key safely

Use a restrictive `umask` and a temporary file created with `mktemp`. Do not print the contents of
the file to your terminal.

```bash
(
  umask 077
  tmp_key="$(mktemp -t sparkle-ed-key)"
  "$SPARKLE_GENERATE_KEYS" --account "<keychain-account>" -x "$tmp_key"
  pbcopy < "$tmp_key"
  rm -f "$tmp_key"
  unset tmp_key
)
```

Running inside a subshell ensures `umask 077` and `tmp_key` do not leak into your main shell.

## 2. Save the key in Strongbox

1. Open your Strongbox database and create a new entry titled `<App Name> — Sparkle Ed25519 Key`.
2. Paste the key from the clipboard into the entry's **Password** (or a concealed custom field).
3. Save the entry.
4. Clear the clipboard immediately:

```bash
printf '' | pbcopy
```

Also record the matching `SUPublicEDKey` value from `Info.plist` in a non-secret note on the same
entry so you can confirm which key pair it belongs to later.

## 3. Verify the backup

Copy the private key back from Strongbox into a temporary file, derive its public key, and confirm
it matches `SUPublicEDKey` in `Info.plist`:

```bash
(
  umask 077
  verify_key="$(mktemp -t sparkle-ed-verify)"
  pbpaste > "$verify_key"
  printf '' | pbcopy
  "$SPARKLE_GENERATE_KEYS" -f "$verify_key" -p
  rm -f "$verify_key"
  unset verify_key
)
```

Compare the printed public key character for character against `SUPublicEDKey` in `Info.plist`.
If they match, the backup is valid.

## 4. Restore the key on a new Mac

Copy the private key from Strongbox, import it into macOS Keychain under the same account name,
and clean up both the clipboard and temporary file:

```bash
(
  umask 077
  restore_key="$(mktemp -t sparkle-ed-restore)"
  pbpaste > "$restore_key"
  printf '' | pbcopy
  "$SPARKLE_GENERATE_KEYS" --account "<keychain-account>" -f "$restore_key"
  rm -f "$restore_key"
  unset restore_key
)
```

Verify the imported key matches `SUPublicEDKey`:

```bash
"$SPARKLE_GENERATE_KEYS" --account "<keychain-account>" -p
```

## 5. Optional: store the key for CI releases

If you generate and sign `appcast.xml` in CI for `<owner>/<repo>`:

1. Store the private key as an encrypted repository or environment secret named
   `SPARKLE_ED_PRIVATE_KEY` (prefer a dedicated `release` environment restricted to protected
   release branches or version tags).
2. In your workflow, write the secret to a temporary file with `umask 077` inside `$RUNNER_TEMP`,
   pass it to `generate_appcast --ed-key-file ...`, and never echo it to logs.
3. Delete the temporary key file when the step or job finishes.
