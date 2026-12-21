# tmux Cheat Sheet

Terminal multiplexer: persistent sessions, windows, and split panes that survive SSH disconnects.
All key bindings below use the default prefix **`Ctrl-b`** (press it, release, then press the key).

Example config: [tmux_dotfile_example.conf](tmux_dotfile_example.conf) (changes the prefix to `Ctrl-a`).

## Sessions

| Command | Action |
| --- | --- |
| `tmux new -s name` | Start a new named session |
| `tmux ls` | List sessions |
| `tmux attach -t name` | Attach to a session (`tmux a` attaches to the last one) |
| `tmux new -A -s name` | Attach if it exists, otherwise create it |
| `Ctrl-b d` | Detach from the current session |
| `Ctrl-b s` | Interactive session picker |
| `Ctrl-b $` | Rename current session |
| `tmux kill-session -t name` | Kill a session |

## Windows (tabs)

| Command | Action |
| --- | --- |
| `Ctrl-b c` | Create new window |
| `Ctrl-b n` / `Ctrl-b p` | Next / previous window |
| `Ctrl-b 0-9` | Jump to window by number |
| `Ctrl-b w` | List/select windows |
| `Ctrl-b ,` | Rename current window |
| `Ctrl-b &` | Close current window |

## Panes (splits)

| Command | Action |
| --- | --- |
| `Ctrl-b "` | Split into **top/bottom** panes |
| `Ctrl-b %` | Split into **left/right** panes |
| `Ctrl-b o` | Switch to next pane |
| `Ctrl-b arrow key` | Move to the pane in that direction |
| `Ctrl-b z` | Zoom/unzoom pane (full screen toggle) |
| `Ctrl-b x` | Kill current pane |
| `Ctrl-b !` | Break pane out into its own window |
| `Ctrl-b Space` | Cycle through pane layouts |
| `Ctrl-b q` | Show pane numbers |

## Resizing panes

| Command | Action |
| --- | --- |
| `Ctrl-b Ctrl-arrow` | Resize by 1 cell (hold Ctrl and tap arrows repeatedly) |
| `Ctrl-b Alt-arrow` | Resize by 5 cells |
| `Ctrl-b :resize-pane -D 5` | Resize down by 5 (also `-U`, `-L`, `-R`) |

With `set -g mouse on`, you can also drag pane borders.

## Copy mode (scrollback)

| Command | Action |
| --- | --- |
| `Ctrl-b [` | Enter copy mode (scroll with arrows/PgUp; `q` to quit) |
| `Space` … `Enter` | Start selection … copy (default emacs keys; `v`/`y` with vi mode) |
| `Ctrl-b ]` | Paste |
| `/` or `?` (in copy mode, vi keys) | Search forward/back |

Enable vi keys in copy mode: `setw -g mode-keys vi`.

## Navigation / misc

| Command | Action |
| --- | --- |
| `Ctrl-b t` | Show a big clock |
| `Ctrl-b ?` | List all key bindings |
| `Ctrl-b :` | Command prompt |
| `Ctrl-b :setw synchronize-panes on` | Type into all panes at once (multi-host commands) |
| `tmux source-file ~/.tmux.conf` | Reload config |

## Muscle-memory workflow

- Start work: `tmux new -A -s project`
- Split your workspace: `Ctrl-b %` (left/right), then `Ctrl-b "` (top/bottom)
- Move between panes: `Ctrl-b arrow`
- Detach to go home: `Ctrl-b d`
- Reattach from anywhere (even over SSH): `tmux attach -t project`
