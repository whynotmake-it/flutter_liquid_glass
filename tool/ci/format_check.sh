#!/usr/bin/env bash
# Fails when a Dart file of the package in the working directory is not formatted. A package's
# test_fixes stay as written: dart fix compares its output with their .expect files line by line.
dirs=()
for d in lib test hook tool bin integration_test test_driver; do
  [ -d "$d" ] && dirs+=("$d")
done
[ ${#dirs[@]} -eq 0 ] || dart format --output=none --set-exit-if-changed "${dirs[@]}"
