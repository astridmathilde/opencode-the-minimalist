#!/usr/bin/env bash
# visual-isolated-test.sh — boot the installed vanilla binary in a throwaway HOME
# with the packaged theme + TUI plugin. Prints the rendered home screen and checks
# the startup log for plugin/theme errors.
set -euo pipefail

ROOT="$HOME/local/opencode-tui-dev"
BIN="${OPENCODE_BIN:-$HOME/.opencode/bin/opencode}"
MODE="${1:-dark}"
SANDBOX="$(mktemp -d "${TMPDIR:-/tmp}/the-minimalist-addon.XXXXXX")"
mkdir -p "$ROOT/.tmux"; chmod 700 "$ROOT/.tmux"; export TMUX_TMPDIR="$ROOT/.tmux"
SESSION="the-minimalist-addon-$$"
CONFIG="$SANDBOX/home/.config/opencode"

mkdir -p "$SANDBOX"/{data,cache,state} "$CONFIG/themes" "$CONFIG/plugins/the-minimalist-addon"
cp "$ROOT/package/themes/the-minimalist.json" "$CONFIG/themes/the-minimalist.json"
cp "$ROOT/package/plugins/the-minimalist-addon/"* "$CONFIG/plugins/the-minimalist-addon/"
cat > "$CONFIG/cli.json" <<EOF
{
  "\$schema": "https://opencode.ai/v2/cli.json",
  "theme": { "name": "the-minimalist", "mode": "$MODE" },
  "cursor": { "style": "underline" },
  "session": { "permissions": "autoaccept" }
}
EOF
cat > "$CONFIG/opencode.jsonc" <<'EOF'
{
  "$schema": "https://opencode.ai/config.json",
  "autoupdate": false
}
EOF

cleanup() { tmux kill-session -t "$SESSION" 2>/dev/null || true; }
trap cleanup EXIT

tmux new-session -d -s "$SESSION" -x 160 -y 44 \
  -e "XDG_DATA_HOME=$SANDBOX/data" \
  -e "XDG_STATE_HOME=$SANDBOX/state" \
  -e "XDG_CACHE_HOME=$SANDBOX/cache" \
  -e "HOME=$SANDBOX/home" \
  -e "OPENCODE_CONFIG_DIR=$CONFIG" \
  -e "OPENCODE_DISABLE_AUTOUPDATE=1" \
  -e "ASTRID_VISUAL_DEBUG_PATH=$SANDBOX/tree.json" \
  "$BIN" --standalone

for _ in $(seq 1 30); do
  [ -f "$SANDBOX/data/opencode/log/opencode.log" ] && grep -q "cli starting" "$SANDBOX/data/opencode/log/opencode.log" 2>/dev/null && break
  sleep 1
done
sleep 10
tmux capture-pane -t "$SESSION" -p -S -200 > "$SANDBOX/screen.txt" 2>/dev/null || true
tmux capture-pane -t "$SESSION" -p -e -S -200 > "$SANDBOX/screen-ansi.txt" 2>/dev/null || true

echo "SANDBOX=$SANDBOX"
echo "===== SCREEN ($MODE) ====="
cat "$SANDBOX/screen.txt"
echo "===== LOG ISSUES ====="
LOG="$SANDBOX/data/opencode/log/opencode.log"
if [ -f "$LOG" ]; then
  grep -nE "level=(ERROR|WARN)|plugin|theme|TypeError|Invalid" "$LOG" | tail -30 || true
else
  echo "no log"
fi
echo "===== TREE DUMP ====="
if [ -f "$SANDBOX/tree.json" ]; then
  wc -c "$SANDBOX/tree.json"
else
  echo "no tree dump"
fi
