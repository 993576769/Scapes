#!/bin/bash
set -euo pipefail

# Write one file with optimistic concurrency. Never copy a GitHub token to the tap.
path=repos/993576769/homebrew-tap/contents/Casks/scapes.rb
version=$(plutil -extract CFBundleShortVersionString raw Resources/Info.plist)
[[ "$version" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]]
sha() { shasum -a 256 ".build/Scapes-v$version-macOS-$1.zip" | cut -d' ' -f1; }
arm=$(sha arm64)
intel=$(sha x86_64)
current=$(gh api "$path")
revision=$(jq -r .sha <<< "$current")
cask=$(jq -r '.content | split("\n") | join("") | @base64d' <<< "$current")
previous=$(sed -nE 's/^  version "([0-9.]+)"$/\1/p' <<< "$cask")
[[ "$previous" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]]
if [[ "$previous" == "$version" ]]; then
    echo "Tap already at $version"
    exit 0
fi
if [[ "$(printf '%s\n' "$previous" "$version" | sort -V | tail -1)" != "$version" ]]; then
    echo "Skipping an older version."
    exit 0
fi
updated=$(sed -E \
    -e "s/^  version .*/  version \"$version\"/" \
    -e "s/^(  sha256 arm: +)\"[a-f0-9]{64}\"/\\1\"$arm\"/" \
    -e "s/^( +intel: +)\"[a-f0-9]{64}\"/\\1\"$intel\"/" <<< "$cask")
grep -Fq "$arm" <<< "$updated"
grep -Fq "$intel" <<< "$updated"
if [[ "${1:-}" == "--dry-run" ]]; then
    printf '%s\n' "$updated"
    exit 0
fi
release=$(gh api repos/993576769/Scapes/releases/latest)
test "$(jq -r .tag_name <<< "$release")" = "v$version"
for arch in arm64 x86_64; do
    file="Scapes-v$version-macOS-$arch.zip"
    digest=$(jq -er --arg name "$file" '.assets[] | select(.name == $name) | .digest' <<< "$release")
    test "$digest" = "sha256:$(sha "$arch")" || { echo "Mismatched release asset: $file" >&2; exit 1; }
done
gh api --method PUT "$path" \
    -f 'author[name]=993576769' -f 'author[email]=47321107+993576769@users.noreply.github.com' \
    -f 'committer[name]=993576769' -f 'committer[email]=47321107+993576769@users.noreply.github.com' \
    -f sha="$revision" -f message="Update Scapes to $version" \
    -f content="$(base64 <<< "$updated" | tr -d '\n')" --jq .commit.html_url
