# Spec: Multiplexers

Scope: `.config/tmux/**`, `.config/herdr/**`
Prefix: `MUX`

- **MUX-001** One config folder per multiplexer, under `~/.config/<multiplexer>/`.
- **MUX-002** tmux uses `tmux-256color` when that terminfo entry exists, else `screen-256color`.
- **MUX-003** tmux passes 24-bit colour, clipboard writes (OSC 52), focus events and extended
  keys through to programs.
- **MUX-004** A new tmux window opens in the current pane's directory.
- **MUX-005** `tmux.conf` loads without errors.
  Check: `out=$(tmux -L check -f /dev/null start-server \; source-file .config/tmux/tmux.conf \; kill-server 2>&1) && test -z "$out"`
- **MUX-006** herdr uses tmux's default bindings (prefix `C-b`) wherever tmux has an equivalent,
  and new panes and tabs open in the current directory.
