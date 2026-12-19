#!/bin/zsh
# Renders every widget size × state × appearance to Preview/out/<tag>/, then a contact sheet.
set -euo pipefail
cd "$(dirname "$0")/.."
TAG=${1:-current}
OUT=Preview/out/$TAG; rm -rf $OUT; mkdir -p $OUT
SDK=$(xcrun --sdk macosx --show-sdk-path)
xcrun swiftc -sdk "$SDK" -target arm64-apple-macos14.0 -parse-as-library -swift-version 5 -D HARNESS \
  Sources/Shared/Shared.swift Sources/Widget/Widget.swift Sources/Widget/Intents.swift Preview/Harness.swift \
  -o Preview/out/harness 2>&1 | grep -E "error" || true
Preview/out/harness $OUT
ls $OUT | wc -l
