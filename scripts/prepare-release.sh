#!/bin/bash
set -euo pipefail

version=${RELEASE_VERSION:-}
if [[ ! $version =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]]; then
  printf '%s\n' 'Set a version with make release-prepare RELEASE_VERSION=x.y.z.' >&2
  exit 1
fi

if grep -Fq "## [$version]" CHANGELOG.md; then
  if grep -Fq "MARKETING_VERSION: \"$version\"" project.yml; then
    printf 'Version %s already has a changelog section.\n' "$version"
    exit 0
  fi
  printf 'CHANGELOG.md already has a section for %s.\n' "$version" >&2
  exit 1
fi

scratch=$(mktemp -d)
project_file=SaltmarshIsles.xcodeproj/project.pbxproj
restore=false
cleanup() {
  if $restore; then
    cp "$scratch/project.yml" project.yml
    cp "$scratch/CHANGELOG.md" CHANGELOG.md
    cp "$scratch/project.pbxproj" "$project_file"
  fi
  rm -rf "$scratch"
}
trap cleanup EXIT
trap 'exit 130' INT
trap 'exit 143' TERM

awk -v version="$version" '
  /^## \[Unreleased\]$/ {
    if (++sections > 1) exit 2
    print
    print ""
    print "## [" version "]"
    unreleased = 1
    next
  }
  /^## / { unreleased = 0 }
  unreleased && /^[[:space:]]*[-*] / { entries++ }
  { print }
  END { if (sections != 1 || entries == 0) exit 2 }
' CHANGELOG.md > "$scratch/next-changelog" || {
  printf '%s\n' 'Add at least one entry under ## [Unreleased] in CHANGELOG.md.' >&2
  exit 1
}

awk -v version="$version" '
  /^[[:space:]]*MARKETING_VERSION: "[^"]*"[[:space:]]*$/ {
    sub(/"[^"]*"/, "\"" version "\"")
    count++
  }
  { print }
  END { if (count != 1) exit 2 }
' project.yml > "$scratch/next-project" || {
  printf '%s\n' 'Expected one MARKETING_VERSION in project.yml.' >&2
  exit 1
}

cp project.yml CHANGELOG.md "$project_file" "$scratch/"
restore=true
cp "$scratch/next-project" project.yml
cp "$scratch/next-changelog" CHANGELOG.md
make project
restore=false
printf 'Prepared %s in project.yml, the Xcode project, and CHANGELOG.md.\n' "$version"
