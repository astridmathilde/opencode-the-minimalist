#!/usr/bin/env bash
# smoke-test.sh — boot an opencode v2 binary in a THROWAWAY, isolated environment
# and fail loudly if it crashes on startup.
#
# Usage:
#   smoke-test.sh <path-to-opencode-binary> [--prompt]
#
# Env:
#   SMOKE_UIDIR   where to keep the throwaway sandbox (default: mktemp)
#
set -euo pipefail

BIN="${1:?usage: smoke-test.sh <opencode-binary> [--prompt]}"
WITH_PROMPT="${2:-}"
BIN="$(cd "$(dirname "$BIN")" && pwd)/$(basename "$BIN")"
[ -x "$BIN" ] || { echo "not executable: $BIN" >&2; exit 2; }
command -v tmux >/dev/null || { echo "tmux is required" >&2; exit 2; }

SANDBOX="${SMOKE_UIDIR:-$(mktemp -d "${TMPDIR:-/tmp}/oc-smoke.XXXXXX")}"
rm -rf "$SANDBOX"; mkdir -p "$SANDBOX"/{config,data,cache,state,home/.config/opencode}
cp "$HOME/.config/opencode/cli.json" "$SANDBOX/home/.config/opencode/" 2>/dev/null || true
cp "$HOME/.config/opencode/opencode.jsonc" "$SANDBOX/home/.config/opencode/" 2>/dev/null || true
cp "$HOME/.config/opencode/opencode.json" "$SANDBOX/home/.config/opencode/" 2>/dev/null || true
cp -R "$HOME/.config/opencode/themes" "$SANDBOX/home/.config/opencode/" 2>/dev/null || true
cp -R "$HOME/.config/opencode/plugins" "$SANDBOX/home/.config/opencode/" 2>/dev/null || true
cp -R "$HOME/.config/opencode/skills" "$SANDBOX/home/.config/opencode/" 2>/dev/null || true
cp "$HOME/.config/opencode/AGENTS.md" "$SANDBOX/home/.config/opencode/" 2>/dev/null || true

ENVV=(
  "XDG_DATA_HOME=$SANDBOX/data"
  "XDG_STATE_HOME=$SANDBOX/state"
  "XDG_CACHE_HOME=$SANDBOX/cache"
  "HOME=$SANDBOX/home"
  "OPENCODE_DISABLE_AUTOUPDATE=1"
)
LOG="$SANDBOX/data/opencode/log/opencode.log"
SESSION="oc-smoke-$$"

if [ "$WITH_PROMPT" = "--prompt" ]; then
  # Seed the isolated v2 credential store from the real install without printing secrets.
  if command -v "$HOME/.opencode/bin/opencode" >/dev/null 2>&1; then
    "$HOME/.opencode/bin/opencode" auth export 2>/dev/null | \
      env "${ENVV[@]}" "$BIN" --standalone auth import >/dev/null 2>&1 || true
  fi
fi

cleanup() { tmux kill-session -t "$SESSION" 2>/dev/null || true; }
trap cleanup EXIT

echo "▶ booting $BIN"
echo "▶ sandbox: $SANDBOX"
tmux kill-session -t "$SESSION" 2>/dev/null || true
tmux new-session -d -s "$SESSION" -x 200 -y 50 \
  -e "XDG_DATA_HOME=$SANDBOX/data" \
  -e "XDG_STATE_HOME=$SANDBOX/state" \
  -e "XDG_CACHE_HOME=$SANDBOX/cache" \
  -e "HOME=$SANDBOX/home" \
  -e "OPENCODE_DISABLE_AUTOUPDATE=1" \
  "$BIN" --standalone || { echo "✗ tmux failed to start"; exit 1; }

for _ in $(seq 1 30); do
  [ -f "$LOG" ] && grep -q "cli starting" "$LOG" 2>/dev/null && break
  sleep 1
done
sleep 8

if [ "$WITH_PROMPT" = "--prompt" ]; then
  tmux send-keys -t "$SESSION" "reply with exactly: SMOKE_OK" Enter || true
  for _ in $(seq 1 90); do
    tmux capture-pane -t "$SESSION" -p -S -400 2>/dev/null | grep -q "SMOKE_OK" && break
    sleep 1
  done
fi

tmux capture-pane -t "$SESSION" -p -S -600 > "$SANDBOX/screen.txt" 2>/dev/null || true

rc=0
if [ ! -f "$LOG" ]; then
  echo "✗ no log produced — binary did not bootstrap"; rc=1
else
  if grep -qE "level=ERROR|TypeError: undefined is not an object|evaluating 'a\.name'" "$LOG"; then
    echo "✗ ERROR/CRASH DETECTED in startup log:"
    grep -m5 -E "level=ERROR|TypeError" "$LOG" | sed 's/^/    /' || true
    rc=1
  fi
  if [ "$WITH_PROMPT" = "--prompt" ] && ! grep -q "SMOKE_OK" "$SANDBOX/screen.txt"; then
    echo "✗ prompt round-trip did not complete (no SMOKE_OK on screen)"; rc=1
  fi
  if [ ! -s "$SANDBOX/screen.txt" ]; then
    echo "✗ empty screen — TUI did not render"; rc=1
  fi
fi

if [ "$rc" = 0 ]; then echo "✓ smoke OK — no crash markers"; else echo "── screen tail ──"; tail -30 "$SANDBOX/screen.txt" 2>/dev/null || true; fi
echo "$SANDBOX" > /tmp/oc-smoke-last-dir
exit $rc
