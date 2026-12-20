# Spec: Multiplexers

Scope: `.config/tmux/**`, `.config/herdr/**`
Prefix: `MUX`

- **MUX-001** One config folder per multiplexer, under `~/.config/<multiplexer>/`.
- **MUX-002** tmux uses `tmux-256color` when that terminfo entry exists, else `screen-256color`.
- **MUX-003** tmux passes 24-bit colour, clipboard writes (OSC 52), focus events and extended
  keys through to programs, and passes programs' passthrough escape sequences through to the
  outer terminal.
- **MUX-004** A new tmux window or split opens in the current pane's directory.
- **MUX-005** `tmux.conf` loads without errors.
- **MUX-006** herdr uses tmux's default bindings wherever tmux has an equivalent, both use the
  prefix `C-Space` instead of tmux's default `C-b`, and new panes and tabs open in the current directory. No herdr action without a tmux
  equivalent takes a key that tmux's defaults bind, so tmux's keys never do something else in
  herdr. The rule covers the keys set in herdr's config; herdr's own defaults are mapped once,
  best effort. (→ D-070)
- **MUX-007** tmux numbers windows from 1 and renumbers them without gaps when one closes, so
  `prefix+1..9` selects the same window in tmux as the same tab in herdr. (→ D-070)
- **MUX-008** In tmux, `prefix ]` pastes the system clipboard (Wayland's, or macOS's) when the
  session is attached outside SSH and that clipboard can be read; otherwise it pastes tmux's
  newest buffer.
