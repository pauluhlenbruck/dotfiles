# Spec: Multiplexers

Scope: `.config/tmux/**`, `.config/herdr/**`
Prefix: `MUX`

- **MUX-001** One config folder per multiplexer, under `~/.config/<multiplexer>/`.
- **MUX-002** tmux uses `tmux-256color` when that terminfo entry exists, else `screen-256color`.
- **MUX-003** tmux passes 24-bit colour, clipboard writes (OSC 52), focus events and extended
  keys through to programs, and passes programs' passthrough escape sequences through to the
  outer terminal.
- **MUX-004** A new tmux window opens in the current pane's directory.
- **MUX-005** `tmux.conf` loads without errors.
- **MUX-006** herdr uses tmux's default bindings (prefix `C-b`) wherever tmux has an equivalent,
  and new panes and tabs open in the current directory. No herdr action without a tmux
  equivalent takes a key that tmux's defaults bind, so tmux's keys never do something else in
  herdr. The rule covers the keys set in herdr's config; herdr's own defaults are mapped once,
  best effort. (→ D-070)
- **MUX-007** tmux numbers windows from 1 and renumbers them without gaps when one closes, so
  `prefix+1..9` selects the same window in tmux as the same tab in herdr. (→ D-070)
- **MUX-008** Closing the last window of a tmux session switches the client to another session
  instead of detaching it.
- **MUX-009** tmux and herdr take mouse input.
- **MUX-010** tmux's copy mode uses vi keys.
- **MUX-011** Each tmux pane keeps 20000 lines of scrollback.
- **MUX-012** tmux's status line sits at the top on the terminal's default background, with the
  window list centred, the current window in blue and nothing on the right.
- **MUX-013** herdr starts without its onboarding.
