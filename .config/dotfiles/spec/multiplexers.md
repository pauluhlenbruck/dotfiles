# Spec: Multiplexers

Scope: `.config/tmux/**`, `.config/herdr/**`
Prefix: `MUX`

- **MUX-001** One config folder per multiplexer, under `~/.config/<multiplexer>/`.
- **MUX-002** tmux uses `tmux-256color` when that terminfo entry exists, else `screen-256color`.
- **MUX-003** tmux passes 24-bit colour, clipboard writes (OSC 52), focus events and extended
  keys through to programs, and passes programs' passthrough escape sequences through to the
  outer terminal.
  Check: `out=$(tmux -L check -f /dev/null start-server \; source-file .config/tmux/tmux.conf \; show -gv focus-events \; show -gv set-clipboard \; show -gv extended-keys \; show -gv allow-passthrough \; kill-server 2>&1) && test "$out" = "$(printf 'on\non\non\non')"`
- **MUX-004** A new tmux window opens in the current pane's directory.
- **MUX-005** `tmux.conf` loads without errors.
  Check: `out=$(tmux -L check -f /dev/null start-server \; source-file .config/tmux/tmux.conf \; kill-server 2>&1) && test -z "$out"`
- **MUX-006** herdr uses tmux's default bindings (prefix `C-b`) wherever tmux has an equivalent,
  and new panes and tabs open in the current directory.
  Check: `test -f .config/herdr/config.toml && out=$(HERDR_CONFIG_PATH=.config/herdr/config.toml herdr config check) && test "$out" = "config: ok"`
  Check: `for b in 'new_tab = "prefix+c"' 'next_tab = "prefix+n"' 'previous_tab = "prefix+p"' 'switch_tab = "prefix+1..9"' 'rename_tab = "prefix+comma"' 'close_tab = "prefix+ampersand"' 'close_pane = "prefix+x"' 'zoom = "prefix+z"' 'split_vertical = "prefix+%"' 'split_horizontal = "prefix+\""' 'last_pane = "prefix+;"' 'cycle_pane_next = "prefix+o"' 'copy_mode = "prefix+["' 'help = "prefix+?"' 'detach = "prefix+d"' 'workspace_picker = "prefix+w"' 'rename_workspace = "prefix+$"' 'previous_workspace = "prefix+("' 'next_workspace = "prefix+)"' 'new_cwd = "follow"'; do grep -qF "$b" .config/herdr/config.toml || { echo "missing: $b"; exit 1; }; done`
- **MUX-007** tmux numbers windows from 1, so `prefix+1..9` selects the same window in tmux as
  the same tab in herdr.
  Check: `out=$(tmux -L check -f /dev/null start-server \; source-file .config/tmux/tmux.conf \; show -gv base-index \; kill-server 2>&1) && test "$out" = 1`
- **MUX-008** Closing the last window of a tmux session switches the client to another session
  instead of detaching it.
  Check: `out=$(tmux -L check -f /dev/null start-server \; source-file .config/tmux/tmux.conf \; show -gv detach-on-destroy \; kill-server 2>&1) && test "$out" = off`
- **MUX-009** tmux and herdr take mouse input.
  Check: `out=$(tmux -L check -f /dev/null start-server \; source-file .config/tmux/tmux.conf \; show -gv mouse \; kill-server 2>&1) && test "$out" = on`
  Check: `grep -qx 'mouse_capture = true' .config/herdr/config.toml`
- **MUX-010** tmux's copy mode uses vi keys.
  Check: `out=$(tmux -L check -f /dev/null start-server \; source-file .config/tmux/tmux.conf \; show -gv mode-keys \; kill-server 2>&1) && test "$out" = vi`
