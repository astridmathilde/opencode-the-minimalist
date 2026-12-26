#!/usr/bin/env bash
# install-theme.sh — run from the HOST shell (not inside OpenCode/cplt).
# Installs "The Minimalist" theme (id: the-minimalist) + "The Minimalist Add-on"
# TUI plugin and points cli.json's theme.name at "the-minimalist".
# Atomic overwrite, verifies installed files. No binary changes.
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
CONFIG="$HOME/.config/opencode"
THEME_SRC="$ROOT/package/themes/the-minimalist.json"
PLUGIN_SRC="$ROOT/package/plugins/the-minimalist-addon/tui.tsx"
THEME_DIR="$CONFIG/themes"
THEME_DST="$THEME_DIR/the-minimalist.json"
PLUGIN_DIR="$CONFIG/plugins/the-minimalist-addon"

[ -f "$THEME_SRC" ] || { echo "missing theme source: $THEME_SRC" >&2; exit 1; }
[ -f "$PLUGIN_SRC" ] || { echo "missing plugin source: $PLUGIN_SRC" >&2; exit 1; }

BUN="${BUN:-$(command -v bun 2>/dev/null || true)}"
if [ -z "$BUN" ] && [ -x "$HOME/.bun/bin/bun" ]; then BUN="$HOME/.bun/bin/bun"; fi
[ -n "$BUN" ] && [ -x "$BUN" ] || { echo "bun is required to validate/update config" >&2; exit 1; }

"$BUN" -e 'JSON.parse(await Bun.file(process.argv[1]).text())' "$THEME_SRC"

mkdir -p "$THEME_DIR" "$PLUGIN_DIR"

cp "$THEME_SRC" "$THEME_DIR/.the-minimalist.json.tmp-$$"
mv -f "$THEME_DIR/.the-minimalist.json.tmp-$$" "$THEME_DST"
[ -s "$THEME_DST" ] || { echo "ERROR: theme file missing/empty after install: $THEME_DST" >&2; exit 1; }

cp "$PLUGIN_SRC" "$PLUGIN_DIR/.tui.tsx.tmp-$$"
mv -f "$PLUGIN_DIR/.tui.tsx.tmp-$$" "$PLUGIN_DIR/tui.tsx"
[ -s "$PLUGIN_DIR/tui.tsx" ] || { echo "ERROR: plugin file missing/empty after install: $PLUGIN_DIR/tui.tsx" >&2; exit 1; }

# Remove older copies so the old plugin/theme does not linger.
rm -f "$THEME_DIR/claude-terminal.json"
rm -f "$THEME_DIR/The Minimalist.json"
rm -rf "$CONFIG/plugins/astrid-visual"

CLI="$CONFIG/cli.json"
if [ -f "$CLI" ]; then
  "$BUN" -e '
    const p = process.argv[1];
    const cli = await Bun.file(p).json();
    cli.theme = { ...(cli.theme ?? {}), name: "the-minimalist" };
    await Bun.write(p, JSON.stringify(cli, null, 2) + "\n");
  ' "$CLI"
else
  "$BUN" -e '
    const p = process.argv[1];
    await Bun.write(p, JSON.stringify({
      $schema: "https://opencode.ai/v2/cli.json",
      theme: { name: "the-minimalist", mode: "system" }
    }, null, 2) + "\n");
  ' "$CLI"
fi

echo "installed theme:  $THEME_DST ($(wc -c < "$THEME_DST" | tr -d ' ') bytes)"
echo "installed plugin: $PLUGIN_DIR/tui.tsx"
echo "updated config:   $CLI (theme.name = \"the-minimalist\")"
echo "Restart the OpenCode TUI to load the theme."
