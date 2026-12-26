# The Minimalist

A clean, monochrome OpenCode v2 theme + companion TUI plugin.

- **Theme**: The Minimalist (id: `the-minimalist`) — `package/themes/the-minimalist.json`
- **Plugin**: `The Minimalist Add-on` — `package/plugins/the-minimalist-addon/tui.tsx`

Built and tested against OpenCode **v2.6.7**.

## Screenshots

![Home screen in dark mode](screenshots/dark-greeting.png)

*Home screen in dark mode — centered greeting with the prompt pinned to the bottom.*

![Home screen in light mode](screenshots/light-greeting.png)

*Home screen in light mode — the same layout on the light palette, with matching terminal chrome.*

![Chat session in dark mode](screenshots/dark-chat.png)

*Chat session in dark mode — monochrome conversation, dimmed sidebar metadata, and session footer.*

![Chat session in light mode](screenshots/light-chat.png)

*Chat session in light mode — the same session view with inverted selection and focus colors.*

## What's included

### Theme — The Minimalist
- One uniform background per mode (dark `#1e222b`, light `#f2f4f7`) for page, tabs, prompt, dialogs, toasts.
- Syncs the terminal background via OSC 11, so terminal window chrome (e.g. Ghostty's titlebar/tabs with `macos-titlebar-style = transparent` or `tabs`) matches the theme in both modes.
- Monochrome ink palette: bright primary text, dimmer muted/faint secondary text.
- Inverted selection/focus colors (white bg + dark text in dark mode; dark bg + light text in light mode).
- Full `light` and `dark` hue scales, so system-appearance switching works live.
- Config lives in `~/.config/opencode/themes/the-minimalist.json`.

### Plugin — The Minimalist Add-on
- Home screen: hides the stock ASCII logo, pins the prompt full-width to the bottom, inserts a rotating home greeting (name, emojis, time-of-day lines, optional diploma lines).
- Home footer: padded repo path, `agents` / `commands` hints, version.
- Session footer: appends `• OpenCode <version>`; keeps location/context/cost/commands.
- Hides the sidebar footer and cleans up vertical-line chrome on boxes and selection rails.
- Uniformly dims the sidebar, prompt metadata row, and bottom footer/status text.
- Discovered automatically from `~/.config/opencode/plugins/the-minimalist-addon/tui.tsx`.

## Install

From a host shell (not inside a sandboxed OpenCode shell):

```sh
git clone <your-repo-url> opencode-tui-dev
cd opencode-tui-dev
./scripts/install-theme.sh
```

The script copies the theme and plugin, points `~/.config/opencode/cli.json` at `"theme": { "name": "the-minimalist" }`, and removes old pre-rename copies. Restart OpenCode to load the theme; plugin edits hot-reload.

Manual install:

```sh
mkdir -p ~/.config/opencode/themes ~/.config/opencode/plugins/the-minimalist-addon
cp "package/themes/the-minimalist.json" ~/.config/opencode/themes/
cp package/plugins/the-minimalist-addon/tui.tsx ~/.config/opencode/plugins/the-minimalist-addon/

# ~/.config/opencode/cli.json
{
  "$schema": "https://opencode.ai/v2/cli.json",
  "theme": { "name": "the-minimalist", "mode": "system" }
}
```

## Changing the home greeting text

Edit `package/plugins/the-minimalist-addon/tui.tsx` near the top:

```ts
// ── Home greeting — customize these constants ─────────────────────────────
const NAME = "Astrid"
const EMOJIS = ["🦄", "💜", "👋"]
const DIPLOMA_CHANCE = 0.25
```

- **`NAME`** — name appended to time-of-day greetings.
- **`EMOJIS`** — one is picked at random to start each greeting.
- **`BUCKETS`** — time ranges (`from`–`to` in 24h hours) and their greeting lines.
- **`DIPLOMA`** — the alternate greeting lines.
- **`DIPLOMA_CHANCE`** — probability (`0`–`1`) of showing a `DIPLOMA` line instead of a time-of-day line.

Then reinstall:

```sh
./scripts/install-theme.sh
```

The plugin hot-reloads in OpenCode; the greeting picks a fresh line every time a new home screen appears.

## Notes

- The theme is a standard v2 theme JSON. Change colors in `base` / `light` / `dark` and restart OpenCode.
- Parts of the add-on use OpenCode's TUI renderer tree (layout/logo/footer cleanup) rather than public slots, so it may need updates after major OpenCode upgrades. Target: v2.6.7.
- Extra maintenance scripts (`smoke-test.sh`, `snapshot-host-config.sh`, `update-opencode`, `oc`, `oc-kill`) are machine-ops helpers. Verification notes live in `CHECKLIST.md`.
