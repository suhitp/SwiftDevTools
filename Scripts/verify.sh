#!/bin/bash
# verify.sh — run before committing. Tests the package and builds the demo in
# Debug and Release.
#
# Usage:
#   ./Scripts/verify.sh
#   SIMULATOR="iPhone 17 Pro" ./Scripts/verify.sh
set -euo pipefail

cd "$(dirname "$0")/.."
SIMULATOR="${SIMULATOR:-iPhone 18 Pro}"
OUT="$(mktemp -d)"

run() { # <name> <command...>
  local name="$1"; shift
  if "$@" >"$OUT/$name.log" 2>&1; then
    echo "ok   $name"
  else
    echo "FAIL $name — see $OUT/$name.log"
    grep -E 'error:|✘' "$OUT/$name.log" | head -20 || true
    exit 1
  fi
}

test_package() { # <configuration> <test target>
  run "test-$1-$2" xcodebuild test -scheme SwiftDevTools \
    -destination "platform=iOS Simulator,name=$SIMULATOR" \
    -derivedDataPath "$OUT/dd" -configuration "$1" ENABLE_TESTABILITY=YES \
    -only-testing:"$2"
}

build_demo() { # <configuration>
  run "demo-$1" xcodebuild build \
    -project Examples/SwiftDevToolsDemo/SwiftDevToolsDemo.xcodeproj \
    -scheme SwiftDevToolsDemo -destination 'generic/platform=iOS Simulator' \
    -derivedDataPath "$OUT/dd-demo" -configuration "$1"
}

run script-syntax bash -n Scripts/ios-dev-bootstrap.sh
for configuration in Debug Release; do
  test_package "$configuration" SwiftDevToolsTests
  build_demo "$configuration"
done
# Automatic logging is Debug-only, so there is nothing to test in Release.
test_package Debug SwiftDevToolsAutomaticTests

# Build products are large. Keep them only when a check fails.
rm -rf "$OUT"
echo "==> all checks passed"
