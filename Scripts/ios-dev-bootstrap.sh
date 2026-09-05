#!/bin/bash
# ios-dev-bootstrap.sh — one-time machine setup for the SwiftDevTools workflow.
# Installs CLI helpers, wires Chisel into LLDB, and reports on GUI tools.
#
# Usage:
#   ./Scripts/ios-dev-bootstrap.sh
#
# Safe to re-run: every step checks before it acts (idempotent).
set -euo pipefail

BREW_FORMULAE=(chisel simslim xcbeautify swiftlint)
BREW_CASKS=()
OPTIONAL_CASKS=(proxyman rocketsim)

LLDBINIT="$HOME/.lldbinit"
if [[ "$(uname -m)" == "arm64" ]]; then
  CHISEL_LINE="command script import /opt/homebrew/opt/chisel/libexec/fbchisellldb.py"
else
  CHISEL_LINE="command script import /usr/local/opt/chisel/libexec/fbchisellldb.py"
fi

have() { command -v "$1" >/dev/null 2>&1; }

echo "==> SwiftDevTools bootstrap"

# --- 1. Homebrew ---
if ! have brew; then
  echo "!! Homebrew not found — install it first: https://brew.sh"
  exit 1
fi

# --- 2. CLI tools ---
for formula in "${BREW_FORMULAE[@]}"; do
  if brew list "$formula" >/dev/null 2>&1; then
    echo "ok   $formula already installed"
  else
    echo "install $formula..."
    case "$formula" in
      simslim) brew install mobai-app/tap/simslim ;;
      *) brew install "$formula" ;;
    esac
  fi
done

# --- 3. Chisel → LLDB ---
if [[ -f "$LLDBINIT" ]] && grep -qF "fbchisellldb.py" "$LLDBINIT"; then
  echo "ok   chisel already wired in ~/.lldbinit"
else
  echo "$CHISEL_LINE" >> "$LLDBINIT"
  echo "ok   wired chisel into ~/.lldbinit (restart Xcode to pick it up)"
fi

# --- 4. InjectionNext (hot reload backend) ---
if [[ -d "/Applications/InjectionNext.app" ]]; then
  echo "ok   InjectionNext already installed"
else
  echo "install InjectionNext (hot reload backend)..."
  TMPDIR=$(mktemp -d)
  # Latest stable release zip — arm64
  curl -fsSL "https://github.com/johnno1962/InjectionNext/releases/latest/download/InjectionNext-2.0.1.zip" -o "$TMPDIR/InjectionNext.zip"
  unzip -q "$TMPDIR/InjectionNext.zip" -d "$TMPDIR"
  mv "$TMPDIR/InjectionNext.app" /Applications/InjectionNext.app
  rm -rf "$TMPDIR"
  echo "ok   installed InjectionNext — launch it from /Applications and open your workspace"
fi

echo "==> done. Next: add the SwiftDevTools SPM package to your app target (see README)."
