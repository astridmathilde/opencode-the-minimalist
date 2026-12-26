#!/usr/bin/env bash
# snapshot-host-config.sh — run from the HOST shell (not inside OpenCode/cplt).
# Copies the host OpenCode config into ~/local/opencode-tui-dev/artifacts/host-snapshot
# so the sandboxed agent can inspect it. Contains no auth/credential files.
set -euo pipefail

SRC="$HOME/.config/opencode"
DST="$HOME/local/opencode-tui-dev/artifacts/host-snapshot"

rm -rf "$DST"
mkdir -p "$DST/themes" "$DST/plugins" "$DST/skills"

for f in cli.json opencode.jsonc opencode.json tui.json; do
  [ -f "$SRC/$f" ] && cp "$SRC/$f" "$DST/$f"
done
if [ -d "$SRC/themes" ]; then
  for f in "$SRC"/themes/*.json; do
    [ -f "$f" ] && cp "$f" "$DST/themes/"
  done
fi
if [ -d "$SRC/plugins" ]; then
  cp -R "$SRC/plugins/." "$DST/plugins/" 2>/dev/null || true
fi
if [ -d "$SRC/skills" ]; then
  find "$SRC/skills" -maxdepth 3 -type f -name 'SKILL.md' -exec sh -c '
    for f do
      rel="${f#'"$SRC"'/skills/}"
      mkdir -p "'"$DST"'/skills/$(dirname "$rel")"
      cp "$f" "'"$DST"'/skills/$rel"
    done
  ' sh {} +
fi

# Binary/backup listing only (no binaries copied)
ls -la "$HOME/.opencode/bin" > "$DST/opencode-bin-listing.txt" 2>&1 || true
echo "snapshot written to $DST"
find "$DST" -type f | sort
