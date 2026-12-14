#!/usr/bin/env bats
# Tests of spec/multiplexers.md (REPO-042, D-072). $DOTFILES_* come from helpers.bash and
# $BATS_* from bats; they are written ${VAR:?}, which shellcheck accepts and which fails when
# one is unset. Every test reads the checkout's own tracked configs, so a worktree tests its
# branch. tmux runs as a private server on a socket under $BATS_TEST_TMPDIR with no config but
# the tracked one, so neither the user's tmux.conf nor a running server takes part.

load helpers

readonly TMUX_CONF=.config/tmux/tmux.conf
readonly HERDR_CONF=.config/herdr/config.toml

# The herdr actions that have a tmux equivalent, with the key tmux's defaults give it (MUX-006).
# -g: bats sources this file inside a function, where a plain declare would be local.
declare -gA TMUX_EQUIVALENT=(
  [detach]='prefix+d'
  [help]='prefix+?'
  [copy_mode]='prefix+['
  [split_vertical]='prefix+%'
  [split_horizontal]='prefix+"'
  [last_pane]='prefix+;'
  [close_pane]='prefix+x'
  [zoom]='prefix+z'
  [cycle_pane_next]='prefix+o'
  [focus_pane_left]='prefix+left'
  [focus_pane_down]='prefix+down'
  [focus_pane_up]='prefix+up'
  [focus_pane_right]='prefix+right'
  [resize_pane_left]='prefix+ctrl+left'
  [resize_pane_down]='prefix+ctrl+down'
  [resize_pane_up]='prefix+ctrl+up'
  [resize_pane_right]='prefix+ctrl+right'
  [new_tab]='prefix+c'
  [next_tab]='prefix+n'
  [previous_tab]='prefix+p'
  [switch_tab]='prefix+1..9'
  [rename_tab]='prefix+comma'
  [close_tab]='prefix+ampersand'
  [workspace_picker]='prefix+w'
  [rename_workspace]='prefix+$'
  [previous_workspace]='prefix+('
  [next_workspace]='prefix+)'
)

# tmux_bare <tmux command>...: runs the commands (separated by ';' arguments) in a private
# tmux server that has only tmux's defaults, then stops it.
tmux_bare() {
  tmux -S "${BATS_TEST_TMPDIR:?}/tmux.sock" -f /dev/null start-server \; "$@" \; kill-server
}

# tmux_conf <tmux command>...: tmux_bare after sourcing the tracked tmux.conf.
tmux_conf() {
  tmux_bare source-file "${TMUX_CONF}" \; "$@"
}

# tmux_options_are <option>=<want>...: fails, saying what it got, unless every global option
# has its value once the tracked tmux.conf is sourced.
tmux_options_are() {
  local pair out="${BATS_TEST_TMPDIR:?}/options" rc=0 i bad=0
  local -a cmd=() names=() wants=() got=()
  for pair in "$@"; do
    names+=("${pair%%=*}")
    wants+=("${pair#*=}")
    cmd+=(show -gv "${pair%%=*}" ';')
  done
  unset 'cmd[-1]'
  tmux_conf "${cmd[@]}" >"${out}" 2>&1 || rc=$?
  if ((rc != 0)); then
    echo "tmux: exit ${rc}"
    cat "${out}"
    return 1
  fi
  mapfile -t got <"${out}"
  for i in "${!names[@]}"; do
    if [[ "${got[i]-<none>}" != "${wants[i]}" ]]; then
      echo "${names[i]}: got '${got[i]-<none>}', want '${wants[i]}'"
      bad=1
    fi
  done
  return "${bad}"
}

# herdr_value <yq path>: prints the value at that path of the tracked herdr config.
herdr_value() {
  yq -p toml -o yaml "$1" "${HERDR_CONF}"
}

# tmux_keys <herdr key>: prints the tmux key names of a herdr key in the prefix table, one per
# line; fails on a key it cannot translate.
tmux_keys() {
  local key="$1" mod="" k
  [[ "${key}" == prefix+* ]] || {
    echo "not a prefix key: ${key}"
    return 1
  }
  key="${key#prefix+}"
  if [[ "${key}" == ctrl+* ]]; then
    mod="C-"
    key="${key#ctrl+}"
  fi
  case "${key}" in
    1..9)
      for k in 1 2 3 4 5 6 7 8 9; do printf '%s%s\n' "${mod}" "${k}"; done
      return 0
      ;;
    comma) k="," ;;
    ampersand) k="&" ;;
    left | right | up | down) k="${key^}" ;;
    # tmux reads a lone ';' argument as a command separator.
    ';') k='\;' ;;
    shift+tab) k=BTab ;;
    shift+[a-z]) k="${key#shift+}" k="${k^}" ;;
    ?) k="${key}" ;;
    *)
      echo "unknown herdr key: $1"
      return 1
      ;;
  esac
  printf '%s%s\n' "${mod}" "${k}"
}

# bats test_tags=MUX-002
@test "MUX-002: tmux uses tmux-256color when its terminfo entry exists" {
  infocmp tmux-256color >/dev/null 2>&1 || skip "this machine has no tmux-256color terminfo"
  tmux_options_are default-terminal=tmux-256color
}

# bats test_tags=MUX-002
@test "MUX-002: tmux falls back to screen-256color without the tmux-256color terminfo entry" {
  local fake="${BATS_TEST_TMPDIR:?}/bin"
  mkdir "${fake}"
  printf '#!/bin/sh\nexit 1\n' >"${fake}/infocmp"
  chmod +x "${fake}/infocmp"
  PATH="${fake}:${PATH}" tmux_options_are default-terminal=screen-256color
}

# bats test_tags=MUX-003
@test "MUX-003: tmux passes focus events, clipboard writes, extended keys and passthrough" {
  tmux_options_are focus-events=on set-clipboard=on extended-keys=on allow-passthrough=on
}

# bats test_tags=MUX-003
@test "MUX-003: tmux tells programs every outer terminal has 24-bit colour and a clipboard" {
  run -0 tmux_conf show -gv terminal-features
  echo "${output}"
  [[ $'\n'"${output}"$'\n' == *$'\n*:RGB\n'* ]]
  [[ $'\n'"${output}"$'\n' == *$'\n*:clipboard\n'* ]]
}

# bats test_tags=MUX-004
@test "MUX-004: a new tmux window opens in the current pane's directory" {
  run -0 tmux_conf list-keys -T prefix c
  echo "${output}"
  [[ "${output}" == *' new-window -c "#{pane_current_path}"' ]]
}

# bats test_tags=MUX-005
@test "MUX-005: tmux.conf loads without errors" {
  run -0 tmux_conf
  [[ -z "${output}" ]]
}

# bats test_tags=MUX-006
@test "MUX-006: herdr accepts its config" {
  [[ -f "${HERDR_CONF}" ]]
  HERDR_CONFIG_PATH="${HERDR_CONF}" run -0 herdr config check
  [[ "${output}" == "config: ok" ]]
}

# bats test_tags=MUX-006
@test "MUX-006: herdr binds every action with a tmux equivalent to tmux's default key" {
  local action got bad=0
  ((${#TMUX_EQUIVALENT[@]} > 0))
  for action in "${!TMUX_EQUIVALENT[@]}"; do
    got="$(herdr_value ".keys.${action}")"
    if [[ "${got}" != "${TMUX_EQUIVALENT[${action}]}" ]]; then
      echo "${action}: got '${got}', want '${TMUX_EQUIVALENT[${action}]}'"
      bad=1
    fi
  done
  ((bad == 0))
}

# bats test_tags=MUX-006
@test "MUX-006: tmux's defaults bind every key the tmux equivalents take" {
  local action keys k bad=0
  for action in "${!TMUX_EQUIVALENT[@]}"; do
    keys="$(tmux_keys "${TMUX_EQUIVALENT[${action}]}")" || {
      echo "${keys}"
      bad=1
      continue
    }
    while read -r k; do
      tmux_bare list-keys -T prefix "${k}" >/dev/null 2>&1 || {
        echo "${action}: tmux binds no ${k}"
        bad=1
      }
    done <<<"${keys}"
  done
  ((bad == 0))
}

# bats test_tags=MUX-006
@test "MUX-006: no other herdr action takes a key tmux's defaults bind" {
  local bindings action key keys k bad=0
  bindings="$(herdr_value '.keys | to_entries | .[] | .key + " " + .value')"
  while read -r action key; do
    [[ ! -v "TMUX_EQUIVALENT[${action}]" ]] || continue
    keys="$(tmux_keys "${key}")" || {
      echo "${action}: ${keys}"
      bad=1
      continue
    }
    while read -r k; do
      if tmux_bare list-keys -T prefix "${k}" >/dev/null 2>&1; then
        echo "${action}: ${key} is tmux's ${k}"
        bad=1
      fi
    done <<<"${keys}"
  done <<<"${bindings}"
  ((bad == 0))
}

# bats test_tags=MUX-006
@test "MUX-006: new herdr panes and tabs open in the current directory" {
  run -0 herdr_value .terminal.new_cwd
  [[ "${output}" == follow ]]
}

# bats test_tags=MUX-007
@test "MUX-007: tmux numbers windows from 1 and renumbers them" {
  tmux_options_are base-index=1 renumber-windows=on
}

# bats test_tags=MUX-008
@test "MUX-008: closing a tmux session's last window switches to another session" {
  tmux_options_are detach-on-destroy=off
}

# bats test_tags=MUX-009
@test "MUX-009: tmux takes mouse input" {
  tmux_options_are mouse=on
}

# bats test_tags=MUX-009
@test "MUX-009: herdr takes mouse input" {
  run -0 herdr_value .ui.mouse_capture
  [[ "${output}" == true ]]
}

# bats test_tags=MUX-010
@test "MUX-010: tmux's copy mode uses vi keys" {
  tmux_options_are mode-keys=vi
}

# bats test_tags=MUX-011
@test "MUX-011: each tmux pane keeps 20000 lines of scrollback" {
  tmux_options_are history-limit=20000
}

# bats test_tags=MUX-012
@test "MUX-012: tmux's status line is at the top, centred, blue current window, empty right" {
  tmux_options_are status-position=top status-justify=centre status-style=bg=default \
    window-status-current-style=fg=blue status-right=
}

# bats test_tags=MUX-013
@test "MUX-013: herdr starts without its onboarding" {
  run -0 herdr_value .onboarding
  [[ "${output}" == false ]]
}
