#!/bin/bash
set -euo pipefail

# Each slice of the signed universal executable carries its own signature.
source_app=$1
output=$2
version=$(plutil -extract CFBundleShortVersionString raw "$source_app/Contents/Info.plist")
[[ "$version" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]]
codesign --verify --strict --all-architectures "$source_app"
mkdir -p "$output"
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
universal="Scapes-v$version-macOS-universal.zip"
cp "$output/Scapes-universal.zip" "$output/$universal"
(cd "$output" && shasum -a 256 "$universal" > "$universal.sha256")
for arch in arm64 x86_64; do
    app="$work/$arch/Scapes.app"
    binary=Contents/MacOS/Scapes
    ditto "$source_app" "$app"
    lipo "$source_app/$binary" -thin "$arch" -output "$app/$binary"
    test "$(lipo -archs "$app/$binary")" = "$arch"
    codesign --verify --strict "$app"
    archive="Scapes-v$version-macOS-$arch.zip"
    ditto -c -k --keepParent "$app" "$output/$archive"
    unzip -tq "$output/$archive"
    (cd "$output" && shasum -a 256 "$archive" > "$archive.sha256")
done
