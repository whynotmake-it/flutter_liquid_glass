#!/usr/bin/env bash
# The packages a change touches, and every package that depends on them.
#
#   tool/ci/changed_packages.sh [--print packages|tests] [<base>[..<head>]]
#
# The change is <base>..<head>, HEAD when no head is given. With no base, or
# a base outside the head's history, every package is picked; so is every
# package when a path outside packages/ changed, unless the path is only
# prose (`quiet` below). A package's own README counts as a change to the
# package.
#
# CI reads the outputs from $GITHUB_OUTPUT and the reason from the step
# summary. `--print` gives one output as a comma-separated list instead, for
# `melos run test:changed` and `analyze:changed`.
set -euo pipefail

print=""
if [ "${1:-}" = --print ]; then
  print=$2
  shift 2
fi
range=${1:-}
base=${range%%..*}
head=HEAD
[ "$range" = "$base" ] || head=${range#*..}
shown_base=$(git rev-parse --short=8 "$base^{commit}" 2>/dev/null || echo "$base")

quiet='^([^/]+\.md|LICENSE|docs/.*|plans/.*|website/.*|\.vscode/.*|\.github/(ISSUE_TEMPLATE/.*|PULL_REQUEST_TEMPLATE\.md|dependabot\.yaml))$'

if [ -z "$base" ]; then
  reason="No base to compare with, so every package runs."
elif ! git cat-file -e "$base^{commit}" 2>/dev/null ||
  ! git merge-base --is-ancestor "$base" "$head"; then
  reason="The base $shown_base is not in the history of ${head}, so every package runs."
  base=""
else
  outside=$(git diff --name-only "$base" "$head" | grep -v '^packages/' | grep -Ev "$quiet" || true)
  if [ -n "$outside" ]; then
    shown=$(head -3 <<<"$outside" | sed "s/.*/\`&\`/" | paste -sd, - | sed 's/,/, /g')
    reason="Changed outside the packages since $shown_base (${shown}), so every package runs."
    base=""
  fi
fi

if [ -z "$base" ]; then
  picked=$(melos list --json --relative)
else
  picked=$(melos list --diff="$base..$head" --include-dependents --json --relative)
  if [ "$picked" = "[]" ]; then
    reason="Nothing in the packages changed since $shown_base."
  else
    reason="These changed since $shown_base, with the packages that depend on them."
  fi
fi

builders=$(melos list --depends-on=build_runner --json | jq -c 'map(.name)')
picked=$(jq -c '.[] | {name, location}' <<<"$picked" | while read -r package; do
  dir=$(jq -r .location <<<"$package")
  jq -c --argjson test "$([ -d "$dir/test" ] && echo true || echo false)" \
    --argjson fixes "$([ -d "$dir/test_fixes" ] && echo true || echo false)" \
    --argjson pixels "$(grep -qsE '^  (golden|macos_pixels):' "$dir/dart_test.yaml" && echo true || echo false)" \
    '. + {test: $test, fixes: $fixes, pixels: $pixels}' <<<"$package"
done | jq -sc .)

packages=$(jq -r 'map(.name) | join(",")' <<<"$picked")
tests=$(jq -c 'map(select(.test) | .name)' <<<"$picked")
pixels=$(jq -c 'map(select(.test and .pixels) | .name)' <<<"$picked")
fix_data=$(jq -r 'any(.fixes)' <<<"$picked")
codegen=$(jq -r --argjson b "$builders" 'any(.name as $n | $b | index($n))' <<<"$picked")
web=$(jq -c 'map(select(.location | test("^packages/[^/]+/example$")) | .location)' <<<"$picked")

case "$print" in
  packages) echo "$packages"; exit 0 ;;
  tests) jq -r 'join(",")' <<<"$tests"; exit 0 ;;
  "") ;;
  *) echo "Unknown output: $print" >&2; exit 64 ;;
esac

{
  echo "packages=$packages"
  echo "tests=$tests"
  echo "pixels=$pixels"
  echo "fix_data=$fix_data"
  echo "codegen=$codegen"
  echo "web=$web"
} >>"${GITHUB_OUTPUT:-/dev/stdout}"

list() { jq -r 'if length == 0 then "none" else map("`" + . + "`") | join(", ") end'; }
{
  echo "### What this run checks"
  echo
  echo "$reason"
  if [ -n "$packages" ]; then
    echo
    echo "- Packages: $(jq -c 'map(.name)' <<<"$picked" | list)"
    echo "- Tests: $(list <<<"$tests")"
    echo "- Goldens and macOS pixel tests: $(list <<<"$pixels")"
    echo "- Code generation checked: $codegen; dart fix data checked: $fix_data"
    echo "- Web builds: $(list <<<"$web")"
  fi
} >>"${GITHUB_STEP_SUMMARY:-/dev/stderr}"
