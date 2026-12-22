#!/bin/bash
set -euo pipefail

# The official SwiftPM archive includes both the framework and the signing tools.
mkdir -p .build
manifest=$(swift package dump-package | jq -e '.targets[] | select(.name == "Sparkle")')
url=$(printf '%s' "$manifest" | plutil -extract url raw -)
checksum=$(printf '%s' "$manifest" | plutil -extract checksum raw -)
archive=".build/Sparkle-$checksum.zip"
if ! echo "$checksum  $archive" | shasum -a 256 -c - >/dev/null 2>&1; then
    curl --fail --location --retry 3 --output "$archive.partial" "$url"
    echo "$checksum  $archive.partial" | shasum -a 256 -c -
    mv "$archive.partial" "$archive"
fi
ditto -xk "$archive" .build/vendor
