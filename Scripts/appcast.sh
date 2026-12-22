#!/bin/bash
set -euo pipefail

if [[ "${GITHUB_ACTIONS:-}" != true ]]; then
    echo "Sparkle updates are signed by GitHub Actions. Use make release for local builds." >&2
    exit 1
fi
if [[ -z "${SPARKLE_PRIVATE_KEY:-}" ]]; then
    echo "Missing SPARKLE_PRIVATE_KEY in GitHub Actions" >&2
    exit 1
fi

version=$(plutil -extract CFBundleShortVersionString raw Resources/Info.plist)
archive="Scapes-v$version-macOS-universal"
notes="ReleaseNotes/$version.html"
test -s "$notes" || { echo "Missing $notes" >&2; exit 1; }
work=$(mktemp -d)
trap 'unlink "$work/$archive.zip" 2>/dev/null || true; unlink "$work/$archive.html" 2>/dev/null || true; rmdir "$work"' EXIT
cp ".build/$archive.zip" "$work/"
cp "$notes" "$work/$archive.html"
args=(--maximum-deltas 0 --embed-release-notes --download-url-prefix "https://github.com/993576769/Scapes/releases/download/v$version/" -o "$work/appcast.xml")
printf '%s\n' "$SPARKLE_PRIVATE_KEY" | .build/vendor/bin/generate_appcast --ed-key-file - "${args[@]}" "$work"
mv "$work/appcast.xml" .build/appcast.xml
grep -q 'sparkle:edSignature=' .build/appcast.xml
grep -q 'sparkle-signatures:' .build/appcast.xml
grep -Fq "/v$version/$archive.zip" .build/appcast.xml
