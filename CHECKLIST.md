# OpenCode verification checklist

Run these in a fresh terminal after the setup.

## Safety / plumbing

- [ ] `update-opencode` → says OpenCode 2.6.7 and cplt are up to date (no downloads).
- [ ] `cplt doctor` → Seatbelt active, gh/git guards on, OpenCode 2.6.7 detected (3 warnings are expected: untested range, nested repos, node/docker notices).
- [ ] `~/local/opencode-tui-dev/scripts/smoke-test.sh ~/.opencode/bin/opencode --prompt` → passes.
- [ ] `opencode --version` → `opencode v2.6.7` and launches through cplt (sandboxed).
- [ ] From `~/` (not a git repo), running bare `opencode` opens `~/local/scratchpad`.
- [ ] From inside a project under `~/local`, `opencode` opens that project, not scratchpad.
- [ ] `oc` from `~/local/scratchpad` starts the sandboxed server and connects the TUI; `oc` again reuses it; `oc-kill` stops it.
- [ ] Inside an OpenCode bash call/shell mode: `printf '%s\n' "$__CPLT_WRAPPED"` prints `1`.
- [ ] Scratchpad `AGENTS.md` is visible to the agent (ask it to summarize its scratchpad instructions).
- [ ] Global `~/.config/opencode/AGENTS.md` is gone; `opencode-maintenance` skill is discoverable.
- [ ] No project-level `opencode.json` permission stubs remain under `~/local/*`.
- [ ] All old `~/.opencode/bin/opencode.bak-*` backups still exist.

## Visual pass — check current v2 state and report

Look at `opencode` (normal sandboxed TUI) and `oc` (persistent-server TUI).

### System mode / colors
- [ ] Dark system mode: text, muted text, borders, dialogs, menus readable; no white blocks.
- [ ] Light system mode: same; no invisible text or white-on-white blocks.
- [ ] Toggle macOS light/dark while OpenCode is running: theme swaps smoothly without restart.
- [ ] "QUEUED" label/badge: readable in both modes and both clients (known old bug: white block).
- [ ] Command palette, model picker, agents list, theme list, dialogs, select lists: selected item clear via bold/underline, no background slabs.
- [ ] Prompt autocomplete, shell mode footer, retry/permission/question prompts readable.
- [ ] Toasts / alerts / errors / markdown / code highlighting readable in both modes.

### Old visual customizations — note what is present / missing / broken
- [ ] Monochrome `the-minimalist` look (no panel backgrounds).
- [ ] Bold + underline selection / hover underline on clickable rows and actions.
- [ ] Underlined links and dialog close/ok actions.
- [ ] Home screen: Astrid greeting with emoji/time-of-day/diploma lines (replaces stock tips).
- [ ] Home footer hints (`agents` / `commands`) and full-width prompt pinned to bottom.
- [ ] Session footer: directory, context/cost, commands hint, OpenCode version.
- [ ] No sidebar footer location block.
- [ ] Logo hidden (old `hide-logo` behavior).

### Theme packaging
- [ ] Decide what becomes the clean theme/plugin package we consume: theme JSON + plugin (greeting/footer/hide-logo/layout) versus any remaining TUI source tweaks.
- [ ] Confirm vanilla v2 handles layout/underline via plugin slots/api first; avoid patching source if the plugin API can do it.

## Current visual pass feedback (human-in-loop)

- [x] Report 1 (dark mode): agent switcher text `build` / `plan` is dark-on-dark (illegible).
- [x] Report 1 (dark mode): pulsing progress marker squares (bottom left of prompt) are black; should be white/light on dark.
- [x] Report 1: top tab bar looks bad; needs clean minimalist monochrome slate-gray bg + white fg.
- [x] Report 2: popups/dialogs have broken transparent-ish backgrounds; selection text unreadable — invert selection colors (light bg + dark text in dark mode, dark bg + light text in light mode).
- [x] My tools run inside the cplt sandbox (`~/local` only), so they cannot read/write `~/.config/opencode`. Host snapshot script: `scripts/snapshot-host-config.sh` (run from host shell). Snapshot collected in `artifacts/host-snapshot/`.
- [x] Root cause confirmed from snapshot: old v1 `the-minimalist.json` is all `none` backgrounds + white/black `selectedListItemText`; v2 migration produces dark `categorical[400]` (#222) for agents/spinner, white-on-white focused selection, and transparent selection bg.
- [x] Draft new v2 theme at `package/themes/the-minimalist.json`: complete `base` + `light` + `dark` hue scales, opaque slate dialogs/raised surfaces, inverted focused selection, inverted mouse selection, bright agent/spinner hue.
- [x] Installer script for host shell: `scripts/install-theme.sh` (backs up theme to `.bak-*`).
- [x] Report 3: thinking text equally prominent as normal text → dimmed `text.muted`/`text.faint` in theme (thinking body uses `text.muted`).
- [x] Plugin package draft `package/plugins/the-minimalist-addon/tui.tsx`: replaces sidebar.footer (empty), home.footer (directory + agents/commands hints + version), appends session version to prompt.footer, DOM-patches home (hides logo, full-width bottom-pinned prompt, Astrid greeting with exact emoji/diploma lines).
- [ ] HUMAN: run `~/local/opencode-tui-dev/scripts/install-theme.sh`, restart TUI, verify dark/light/live toggle/tabs/popups/selection/queued/thinking/home/session/sidebar.
- [ ] Decide on bold+underline selection source tweak if plugin API cannot express it (theme now inverts selection).
- [ ] Sandbox cannot run TUI isolation tests (tmux socket blocked); human runs install script + visual pass.
