#!/bin/bash
set -eu
key=${UNSPLASH_ACCESS_KEY:-}
if [[ -z "$key" && -z "${CI:-}" && -f .env ]]; then
    key=$(sed -nE 's/^(VITE_)?UNSPLASH_ACCESS_KEY=["'"'"']?([[:alnum:]_-]+)["'"'"']?$/\2/p' .env)
fi
if [[ ! "$key" =~ ^[a-zA-Z0-9_-]{20,100}$ ]]; then
    echo "Missing or invalid UNSPLASH_ACCESS_KEY" >&2
    exit 1
fi
printf '%s' "$key" > "$1/Contents/Resources/UnsplashAccessKey"
