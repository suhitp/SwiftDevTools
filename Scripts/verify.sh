#!/bin/bash
# verify.sh — run before committing. Tests the package and builds the demo in
# Debug and Release.
#
# Usage:
#   ./Scripts/verify.sh            all checks, Debug and Release
#   ./Scripts/verify.sh --quick    Debug package tests only
#   SIMULATOR="iPhone 17 Pro" ./Scripts/verify.sh
set -euo pipefail

cd "$(dirname "$0")/.."
QUICK=false
case "${1:-}" in
  "") ;;
  --quick) QUICK=true ;;
  *) echo "usage: $0 [--quick]" >&2; exit 2 ;;
esac

# Without SIMULATOR, take an iPhone on the newest iOS runtime, preferring one
# that is shut down so a simulator someone is using is left alone.
pick_simulator() {
  xcrun simctl list devices available -j | python3 -I -c '
import json, re, sys
found = []
for runtime, devices in json.load(sys.stdin)["devices"].items():
    match = re.search(r"SimRuntime\.iOS-([0-9-]+)$", runtime)
    if not match:
        continue
    version = tuple(int(part) for part in match.group(1).split("-"))
    for device in devices:
        if device["name"].startswith("iPhone"):
            found.append((version, device["state"] == "Shutdown", device["udid"]))
if not found:
    sys.exit("no available iPhone simulator")
print(max(found)[2])
'
}

if [[ -n "${SIMULATOR:-}" ]]; then
  DESTINATION="platform=iOS Simulator,name=$SIMULATOR"
else
  DESTINATION="platform=iOS Simulator,id=$(pick_simulator)"
fi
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
    -destination "$DESTINATION" \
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
if $QUICK; then
  test_package Debug SwiftDevToolsTests
else
  for configuration in Debug Release; do
    test_package "$configuration" SwiftDevToolsTests
    build_demo "$configuration"
  done
fi
# Automatic logging is Debug-only, so there is nothing to test in Release.
test_package Debug SwiftDevToolsAutomaticTests

# Build products are large. Keep them only when a check fails.
rm -rf "$OUT"
if $QUICK; then
  echo "==> quick checks passed (run without --quick before committing)"
else
  echo "==> all checks passed"
fi
