#!/bin/bash
# npm run media:release -- <owner/repository>
# Puts the recordings of this machine into the release docs-media of that
# repository, where the deploy job of docs.yaml takes them from.
set -euo pipefail
cd "$(dirname "$0")/.."
repo=${1:?which repository: npm run media:release -- owner/repository}

npm run --silent media:check

folder=$(mktemp -d)
trap 'rm -rf "$folder"' EXIT
COPYFILE_DISABLE=1 tar --uid 0 --gid 0 --uname root --gname root \
  -cf "$folder/media.tar" -C public media

if ! gh release view docs-media -R "$repo" >/dev/null 2>&1; then
  gh release create docs-media -R "$repo" --prerelease --latest=false \
    --title 'Recordings of the documentation site' \
    --notes 'The clips and stills that docs.yaml publishes with the site. Written by `npm run media:release`.'
fi
gh release upload docs-media "$folder/media.tar" -R "$repo" --clobber
