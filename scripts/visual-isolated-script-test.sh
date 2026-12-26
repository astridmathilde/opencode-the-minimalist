#!/usr/bin/env bash
# visual-isolated-script-test.sh — pty-based (no tmux/socket) isolated boot using `script`.
set -euo pipefail

ROOT="$HOME/local/opencode-tui-dev"
BIN="${OPENCODE_BIN:-$HOME/.opencode/bin/opencode}"
MODE="${1:-dark}"
SANDBOX="$(mktemp -d "${TMPDIR:-/tmp}/the-minimalist-addon.XXXXXX")"
CONFIG="$SANDBOX/home/.config/opencode"
mkdir -p "$SANDBOX"/{data,cache,state,tmux} "$CONFIG/themes" "$CONFIG/plugins/the-minimalist-addon"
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

chmod 700 "$SANDBOX/tmux"
export XDG_DATA_HOME="$SANDBOX/data"
export XDG_STATE_HOME="$SANDBOX/state"
export XDG_CACHE_HOME="$SANDBOX/cache"
export HOME="$SANDBOX/home"
export OPENCODE_CONFIG_DIR="$CONFIG"
export OPENCODE_DISABLE_AUTOUPDATE=1
export ASTRID_VISUAL_DEBUG_PATH="$SANDBOX/tree.json"
export TMUX_TMPDIR="$SANDBOX/tmux"

RUN="$SANDBOX/run.sh"
cat > "$RUN" <<'EOS'
#!/bin/bash
stty rows 44 cols 160 2>/dev/null || true
exec perl -e 'alarm shift; exec @ARGV' 12 "$OPENCODE_BIN_PATH" --standalone
EOS
chmod +x "$RUN"
export OPENCODE_BIN_PATH="$BIN"

# `script -q file command...` allocates a pty and records the session output.
script -q "$SANDBOX/raw.txt" "$RUN" >/dev/null 2>&1 || true

# Strip ANSI escape sequences for a rough text view.
perl -pe 's/\e\[[0-9;?]*[ -\/]*[@-~]//g; s/\e\][^\a]*(?:\a|\e\\)//g; s/\e[()][A-Z0-9]//g; s/\r/\n/g' \
  "$SANDBOX/raw.txt" > "$SANDBOX/screen.txt" 2>/dev/null || true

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
