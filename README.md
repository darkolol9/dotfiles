# dotfiles

tmux configuration, keybindings and plugin declarations, synced across machines.

## Install on a new machine

```sh
git clone <this repo> ~/dotfiles
~/dotfiles/install.sh
tmux                    # then: prefix + I   (installs plugins, first run only)
```

`install.sh` symlinks everything under `home/` into `$HOME`, clones TPM if it is
missing, and reloads systemd user units. Anything already in place that is not
one of our symlinks is renamed to `*.backup.<timestamp>` rather than clobbered.

The prefix is `Ctrl-Space`.

The status bar and pickers use Nerd Font icons and rounded caps, so the terminal
needs a [Nerd Font](https://www.nerdfonts.com/) (JetBrainsMono Nerd Font here);
without one they render as boxes.

## What is tracked

| path | what it is |
| --- | --- |
| `home/.tmux.conf` | all config, keybindings, `@plugin` declarations |
| `home/.local/bin/tmux-sessions` | fzf session manager (`prefix + s`) |
| `home/.local/bin/tmux-resurrect-save` | single-flight wrapper around resurrect's save |
| `home/.local/bin/tmux-copy` | clipboard shim: X11 / Wayland / macOS / WSL |
| `home/.local/bin/tmux-theme` | colour theme switcher |
| `home/.local/bin/tmux-battery` | battery segment for the status bar |
| `home/.local/bin/tmux-toast` | on-screen notifications you can jump from |
| `home/.config/tmux/themes/` | theme palettes |
| `home/.config/tmux/theme.tmux` | applies the active palette to tmux's style options |
| `home/.config/systemd/user/tmux.service` | starts a detached server at boot |

## What is deliberately not tracked

**Sessions.** `~/.local/share/tmux/resurrect/` holds tmux-resurrect's snapshots
and is gitignored. Sessions stay machine-local by design; only configuration
syncs. Those files also record the full command line and working directory of
every pane, which is not something to push to a remote.

**Plugin code.** `~/.tmux/plugins/` is separate git clones that TPM owns.
The portable part is the `set -g @plugin` lines in `.tmux.conf`; `prefix + I`
rebuilds the clones from them.

## Status bar

```
( main)  1 :zsh ( 2 :nvim )  3 :logs          12%  󰍛 43%  Fri 04 Dec 15:25 (󰒋 host)
```

- **Session pill**, left. It doubles as the mode indicator: it turns the alert
  colour with a keyboard icon while the prefix is held, and accent2 with a copy
  icon in copy mode. A mouse icon shows when mouse mode is on.
- **Window tabs.** The active window is a pill; zoomed windows show a zoom icon,
  and windows that rang the bell show a bell.
- **Right**: the Claude alert (only when there is something to show), CPU and
  RAM (coloured only when high), battery, date and time, and the host.
- **Battery** (`tmux-battery`): level icon, percentage and time left; charging
  shows a charging icon and time to full, on AC and full a dimmed plug. 20% and
  below turns amber, 10% red. Absent on machines without a battery.

## Session manager

`prefix + s` opens an fzf picker in a popup. Each row shows whether the session
is the one you are in (●, accent), open in another client (●, accent2) or idle
(○), its window count, working directory and how long since it was last used.
Sessions are listed most recently used first, with yours last, so the cursor
starts on the one you were in before and `Enter` flips straight back. The
preview lists its windows with an icon for what each is running, then the live
contents of the active pane.

| key | action |
| --- | --- |
| `Tab` | mark / unmark a session |
| `Ctrl-A` / `Ctrl-O` | mark all / unmark all, respecting the current filter |
| `Ctrl-X` | kill everything marked; confirms for more than one |
| `Enter` | switch to the session |
| `Ctrl-N` / `Ctrl-R` | new / rename |
| `Ctrl-T` | toggle preview |

Also `prefix + S` for tmux's native tree and `prefix + X` to kill the current
session.

## Themes

`tmux-theme` opens an fzf picker with a preview of each theme's status bar and
panes, and repaints every running tmux server live. `tmux-theme ruby` switches
directly (a unique prefix like `ru` works), and `tmux-theme list` lists them.
Inside tmux, `prefix + T` opens the same picker in a popup.

| theme | |
| --- | --- |
| `catppuccin-mocha` | the original look, and the fallback for any missing role |
| `ruby` | ruby red on garnet-black with a gold setting; `◆` session, `:symbol` windows |
| `tokyo-night`, `gruvbox`, `nord` | the usual suspects |
| `desktop` | follows the desktop-wide `themer`, when it is installed |

A theme is a palette and nothing else: `~/.config/tmux/themes/<name>.conf` sets
`@thm_bg`, `@thm_fg`, `@thm_accent` and the other roles (see any theme file for
the full list). `.tmux.conf` refers only to those roles, never to hex colours,
and so do the status scripts. To add a theme, copy a file and change the values.

The choice is a symlink at `~/.local/state/tmux/theme.conf`, so it survives
restarts but stays per machine.

How it repaints without a reload: formats such as `status-right` use
`#{@thm_*}` directly, and tmux expands those on every redraw. Style options
are not expanded at draw time, so `theme.tmux` sets them with `set -F`, and
`tmux-theme` re-sources it after every switch. `status-right` is never re-set
at runtime, because tmux-continuum injects its autosave job into it at startup.

## Pane flash

Moving focus between panes briefly tints the body of the pane you land on, so
it is obvious which one is selected. Tunable in `.tmux.conf`:

```tmux
set -g @pane_flash_style 'bg=#1e3a5f'   # the tint
set -g @pane_rest_style  'default'      # what it returns to
set -g @pane_flash_ms    '150'          # how long
```

It is driven by the `after-select-pane` hook, so it covers every route into a
pane: the Alt-arrow bindings, `prefix` + arrow, and mouse clicks.

Two things to know. It tints via `window-active-style`, which sets the pane's
*default* background, so it shows wherever the running program has not painted
its own -- a shell tints completely, a full-screen TUI like vim or htop tints
little or not at all. And it deliberately does not flash
`pane-active-border-style`: tmux draws a border only where two panes meet, so a
pane against the window edge has no outline there and a border flash reads as a
partial bracket rather than a highlight.

## CPU and memory segment

The left of the status bar shows `cpu 20%  ram 11%`, with the same colour
convention as the Claude segment: normal in the bar's own foreground, >=70%
amber, >=90% red and bold.

CPU is a delta. `/proc/stat` counters are totals since boot, so a single read
says nothing; rather than sleeping between two samples and stalling every status
redraw, the script remembers the previous sample and reports the average over
the interval since -- exactly the window the status line refreshes on. Only when
there is no usable previous sample does it take a brief inline one. Memory is
`MemTotal - MemAvailable`, not `MemFree`, which would report a machine with a
warm page cache as nearly full.

It prints nothing without `/proc`, so the segment disappears on macOS rather
than erroring.

**Two tmux traps this walked into**, both of which present as "my `#()` never
runs" while the job is in fact running and returning correct output:

1. A `#{...}` conditional with `#[...]` styles nested inside it makes the *whole*
   component render as nothing once any `#()` job is added to it. The mouse
   indicator used to be `#{mouse:?#[bg=#a6e3a1] 🖱 #[default]}`; it now picks the
   colour inside the style spec and emits only plain text from the conditional.
2. `status-left-length` / `status-right-length` count **raw bytes, style
   sequences included** -- not visible columns. A segment showing ~18 characters
   is easily 150 bytes of markup, so the limits are set to 400 / 1000.

## Claude activity alert

When Claude finishes a turn or needs an answer, the bar raises a segment and a
sound plays:

```
* claude waiting for you  weight_loss_2026-10     (red)
* claude done  weight_loss_2026-10                (green)
```

It names the tmux session that raised it -- with a dozen sessions open, "something
is waiting" is useless without saying where. The segment clears the moment you
send your next prompt, and is absent entirely the rest of the time.

Driven by Claude Code hooks in `~/.claude/settings.json` (**not** tracked in this
repo -- see below):

| event | action |
| --- | --- |
| `Stop` | `tmux-claude-alert done` |
| `Notification` | `tmux-claude-alert waiting` |
| `UserPromptSubmit` | `tmux-claude-alert clear` |

The sound is fired detached, because `SoundPlayer.PlaySync` blocks for ~2s and a
hook must not hold up the end of a turn -- raising an alert returns in ~0.02s. It
picks PowerShell + a Windows notify sound under WSL, `paplay` on Linux, and falls
back to the terminal bell; a missing player makes it silent, never an error. A
flag older than two hours is ignored, so a Claude that exited without a reply
does not leave the bar stuck.

**Syncing this to another machine** needs the three hook entries added to that
machine's `~/.claude/settings.json`; only the tmux side lives here.

## Toasts

When Claude finishes or needs an answer, a toast also pops up in the top-right
corner of every attached client, for 8 seconds:

```
╭─ needs you ──────────────────────────────────────╮
│ ? Claude is waiting for you                   7s │
│   api-server · 2:claude                          │
│   ⏎ go   esc dismiss                             │
╰──────────────────────────────────────────────────╯
```

| key | action |
| --- | --- |
| `Enter` | go to that pane (switches session, window and pane) |
| `Esc` | dismiss |
| anything else | dismiss, and the key goes through to your pane |
| `prefix + j` | later, after the toast is gone: jump to the latest one |

tmux popups take the keyboard while open, so a toast that lands mid-typing must
not eat what you type: other keys close it and are forwarded, along with
anything typed right behind them, and every key in the first ~0.35s is
forwarded without closing it, since nobody has read it yet. A client already
looking at the pane in question gets no toast. A newer toast arriving while one
is up replaces it in place.

`tmux-toast` is generic, so anything can raise one:

```sh
make; tmux-toast -k done -t "$TMUX_PANE" "build finished"
```

`-k` is `done`, `waiting` or `info` (the colour), `-s` overrides the duration;
`@toast_seconds` in `.tmux.conf` sets the default.

## Claude usage, at the top of the window

Claude Code rate limits are always on screen, right-aligned in the top border
of each window's top-right pane:

```
──── 󰚩 claude  5h ━━━━━━──── 42% ↻ 2h13m  │  week ━━━━━━━━── 87% ↻ 3d4h ──
```

the 5-hour session window and the weekly one, each with a meter, the
percentage and the time until it resets. Meters are accent2 below 50%, amber
from 50% and red from 80%. A pane narrower than 110 columns gets the compact
form, `󰚩 5h 42% · wk 87%`.

**Last known value, always.** When a fetch fails, the previous numbers stay up
with their age in the warning colour -- `rate-limited · last known 48m ago`
-- instead of disappearing. A window whose reset time has passed shows `reset`,
since its old number no longer applies. A window the API reports as `null`
(no 5-hour session running because nothing has used Claude in the last five
hours) counts as 0%.

**Backoff.** The usage endpoint rate-limits (HTTP 429). A good fetch is reused
for 5 minutes; each consecutive failure doubles the wait (5m, 10m, 20m, 40m,
capped at 1h), and a longer `Retry-After` is respected. The previous version
retried every status tick while its cache was stale, which kept the endpoint
rate-limiting it indefinitely -- and then hid the segment because the cache was
old.

How it is wired: the bottom bar runs `tmux-claude-usage --tick` every
`status-interval`. That prints nothing; it kicks a detached refresh when one is
due and renders the line into the `@claude_usage_top` / `@claude_usage_short`
options, which `pane-border-format` pulls in. Pane borders do not redraw on
their own, so clients are repainted -- only when the line actually changed.
`pane-border-status top` also gives each pane in a split window a label: its
index and running command.

Data comes from `GET api.anthropic.com/api/oauth/usage` using the OAuth token
Claude Code already stores -- the same endpoint `/usage` uses. The token is
passed to curl through a stdin config file so it never appears in `argv`, and
the cache holds nothing but the numbers, reset times and fetch time.

## Why tmux-resurrect-save exists

`save.sh` names its output file to the second and ends with:

```sh
if files_differ "$new" "$last"; then ln -fs "$new" "$last"; else rm "$new"; fi
```

Two saves in the same second compute the same path. The first writes it and
points `last` at it; the second rewrites the identical file, compares it against
`last` -- which by then *is* that file -- finds no difference, and deletes it.
`last` is left dangling and nothing is ever restored.

A `session-closed` hook fires once per closing session, so a bulk kill or a
server shutdown makes that collision a certainty. Everything therefore saves
through `tmux-resurrect-save`, which uses `flock -n` to let exactly one save run
per burst, on the trailing edge so it captures the final state. Nothing should
ever call `save.sh` directly.
