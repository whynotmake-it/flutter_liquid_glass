#!/bin/bash
# npm run check
# Everything that keeps the site true to the packages: the API read from the
# code, every sample and demo compiled, every page of the map written, the
# copy that ships in apple_liquid_glass, a strict build and its links.
# DOCS_MEDIA=skip lets demos do without recordings.
set -eu
cd "$(dirname "$0")/.."
npm run --silent api
npm run --silent samples
node scripts/check-coverage.mjs
node scripts/package-docs.mjs --check
DOCS_STRICT=1 npx astro build
node scripts/check-links.mjs
