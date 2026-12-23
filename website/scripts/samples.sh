#!/bin/bash
# npm run samples                          every page and demo
# npm run samples -- --only widgets/switch one page with its demos
set -eu
cd "$(dirname "$0")/../demos"
[ .dart_tool/package_config.json -nt pubspec.yaml ] || flutter pub get
cd ../../tool/docs_api
exec ../../website/demos/tool/slot.sh samples 2 \
  dart run docs_api:samples --out ../../website/src/generated/samples.json "$@"
