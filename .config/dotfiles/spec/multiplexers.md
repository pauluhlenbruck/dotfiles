# Spec: Multiplexers

Scope: `.config/tmux/**`, `.config/herdr/**`
Prefix: `MUX`

- **MUX-001** One config folder per multiplexer, under `~/.config/<multiplexer>/`.
- **MUX-002** tmux uses `tmux-256color` when that terminfo entry exists, else `screen-256color`.
- **MUX-003** tmux passes 24-bit colour, clipboard writes (OSC 52), focus events and extended
  keys through to programs, and passes programs' passthrough escape sequences through to the
  outer terminal.
  Check: `out=$(tmux -L "check-$$" -f /dev/null start-server \; source-file .config/tmux/tmux.conf \; show -gv focus-events \; show -gv set-clipboard \; show -gv extended-keys \; show -gv allow-passthrough \; kill-server 2>&1) && test "$out" = "$(printf 'on\non\non\non')"`
- **MUX-004** A new tmux window opens in the current pane's directory.
- **MUX-005** `tmux.conf` loads without errors.
  Check: `out=$(tmux -L "check-$$" -f /dev/null start-server \; source-file .config/tmux/tmux.conf \; kill-server 2>&1) && test -z "$out"`
- **MUX-006** herdr uses tmux's default bindings (prefix `C-b`) wherever tmux has an equivalent,
  and new panes and tabs open in the current directory. No herdr action without a tmux
  equivalent takes a key that tmux's defaults bind, so tmux's keys never do something else in
  herdr. (→ D-070)
  Check: `test -f .config/herdr/config.toml && out=$(HERDR_CONFIG_PATH=.config/herdr/config.toml herdr config check) && test "$out" = "config: ok"`
  Check: `for b in 'new_tab = "prefix+c"' 'next_tab = "prefix+n"' 'previous_tab = "prefix+p"' 'switch_tab = "prefix+1..9"' 'rename_tab = "prefix+comma"' 'close_tab = "prefix+ampersand"' 'close_pane = "prefix+x"' 'zoom = "prefix+z"' 'split_vertical = "prefix+%"' 'split_horizontal = "prefix+\""' 'last_pane = "prefix+;"' 'cycle_pane_next = "prefix+o"' 'copy_mode = "prefix+["' 'help = "prefix+?"' 'detach = "prefix+d"' 'workspace_picker = "prefix+w"' 'rename_workspace = "prefix+$"' 'previous_workspace = "prefix+("' 'next_workspace = "prefix+)"' 'new_cwd = "follow"'; do grep -qF "$b" .config/herdr/config.toml || { echo "missing: $b"; exit 1; }; done`
  Check: `! grep -qE '^open_notification_target = "prefix\+o"' .config/herdr/config.toml`
- **MUX-007** tmux numbers windows from 1 and renumbers them without gaps when one closes, so
  `prefix+1..9` selects the same window in tmux as the same tab in herdr. (→ D-070)
  Check: `out=$(tmux -L "check-$$" -f /dev/null start-server \; source-file .config/tmux/tmux.conf \; show -gv base-index \; show -gv renumber-windows \; kill-server 2>&1) && test "$out" = "$(printf '1\non')"`
- **MUX-008** Closing the last window of a tmux session switches the client to another session
  instead of detaching it.
  Check: `out=$(tmux -L "check-$$" -f /dev/null start-server \; source-file .config/tmux/tmux.conf \; show -gv detach-on-destroy \; kill-server 2>&1) && test "$out" = off`
- **MUX-009** tmux and herdr take mouse input.
  Check: `out=$(tmux -L "check-$$" -f /dev/null start-server \; set -g mouse off \; source-file .config/tmux/tmux.conf \; show -gv mouse \; kill-server 2>&1) && test "$out" = on`
  Check: `grep -qx 'mouse_capture = true' .config/herdr/config.toml`
- **MUX-010** tmux's copy mode uses vi keys.
  Check: `out=$(tmux -L "check-$$" -f /dev/null start-server \; source-file .config/tmux/tmux.conf \; show -gv mode-keys \; kill-server 2>&1) && test "$out" = vi`
- **MUX-011** Each tmux pane keeps 20000 lines of scrollback.
  Check: `out=$(tmux -L "check-$$" -f /dev/null start-server \; source-file .config/tmux/tmux.conf \; show -gv history-limit \; kill-server 2>&1) && test "$out" = 20000`
- **MUX-012** tmux's status line sits at the top on the terminal's default background, with the
  window list centred, the current window in blue and nothing on the right.
  Check: `out=$(tmux -L "check-$$" -f /dev/null start-server \; source-file .config/tmux/tmux.conf \; show -gv status-position \; show -gv status-justify \; show -gv status-style \; show -gv window-status-current-style \; show -gv status-right \; kill-server 2>&1) && test "$out" = "$(printf 'top\ncentre\nbg=default\nfg=blue')"`
- **MUX-013** herdr starts without its onboarding.
  Check: `grep -qx 'onboarding = false' .config/herdr/config.toml`
