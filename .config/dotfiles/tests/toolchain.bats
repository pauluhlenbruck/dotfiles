#!/usr/bin/env bats
# Tests of spec/toolchain.md (REPO-042, D-072). $DOTFILES_* come from helpers.bash and $BATS_*
# from bats; they are written ${VAR:?}, which shellcheck accepts and which fails when one is
# unset. The tracked tests read mise's config and lockfile as TOML with yq, and the workflow
# fresh.yml as YAML (D-071). The live tests ask the machine's mise.

load helpers

readonly CONFIG=.config/mise/config.toml
readonly LOCK=.config/mise/mise.lock
readonly FRESH=.github/workflows/fresh.yml

# toml <file> <yq expression>: prints the expression's value in <file>, read as TOML; null
# when it is not set.
toml() {
  yq -p toml -o tsv "$2" "$1"
}

# config_is <want> <yq path>: fails, saying what it got, unless config.toml has <want> there.
config_is() {
  local got
  got="$(toml "${CONFIG}" "$2")" || return 1
  if [[ "${got}" != "$1" ]]; then
    echo "${CONFIG}: $2: got '${got}', want '$1'"
    return 1
  fi
}

# fresh_run <step id>: prints the run script of fresh.yml's install step with that id.
fresh_run() {
  STEP="$1" yq -e '.jobs.install.steps[] | select(.id == strenv(STEP)) | .run' "${FRESH}"
}

# bats test_tags=MISE-003
@test "MISE-003: mise updates itself" {
  config_is true .settings.self_update.auto
}

# The core tools MISE-017 names.
readonly -a CORE_TOOLS=(node pnpm uv cargo-nextest cargo-deny jq yq shellcheck shfmt bats
  gitleaks jactionlint gh neovim tree-sitter ripgrep fzf stylua lua-language-server
  npm:bash-language-server npm:yaml-language-server npm:vscode-langservers-extracted marksman
  taplo claude herdr tmux)

# tool_sections: prints each tool of config.toml's [tools] table with a tab and "core" or
# "extras": extras once a line is exactly "# Extras".
tool_sections() {
  awk '
    /^\[/ { in_tools = ($0 == "[tools]"); next }
    !in_tools { next }
    $0 == "# Extras" { extras = 1; next }
    /^"?[A-Za-z0-9:_.-]+"? *=/ {
      key = $1; sub(/=.*/, "", key); gsub(/"/, "", key)
      print key "\t" (extras ? "extras" : "core")
    }
  ' "${CONFIG}"
}

# is_core <tool>: succeeds if MISE-017 names <tool>.
is_core() {
  local t
  for t in "${CORE_TOOLS[@]}"; do
    [[ "${t}" == "$1" ]] && return 0
  done
  return 1
}

# bats test_tags=MISE-017
@test "MISE-017: config.toml declares every core tool" {
  local tool bad=0
  run -0 toml "${CONFIG}" '.tools | keys | .[]'
  for tool in "${CORE_TOOLS[@]}"; do
    [[ $'\n'"${output}"$'\n' == *$'\n'"${tool}"$'\n'* ]] || {
      echo "${CONFIG}: core tool ${tool} is missing"
      bad=1
    }
  done
  ((! bad))
}

# bats test_tags=MISE-018
@test "MISE-018: core tools sit above # Extras, every other tool below it" {
  local tool section bad=0 n=0
  run -0 tool_sections
  [[ -n "${output}" ]]
  while IFS=$'\t' read -r tool section; do
    n=$((n + 1))
    if is_core "${tool}" && [[ "${section}" == extras ]]; then
      echo "${CONFIG}: core tool ${tool} is below # Extras"
      bad=1
    elif ! is_core "${tool}" && [[ "${section}" == core ]]; then
      echo "${CONFIG}: ${tool} is no core tool (MISE-017) but sits above # Extras"
      bad=1
    fi
  done <<<"${output}"
  run -0 toml "${CONFIG}" '.tools | length'
  [[ "${output}" == "${n}" ]] || {
    echo "${CONFIG}: [tools] has ${output} tools, the line scan found ${n}"
    bad=1
  }
  ((! bad))
}

# split_dotted_groups: prints, for each table of config.toml, every dotted prefix whose keys
# do not stand together, as "<table>: <prefix>".
split_dotted_groups() {
  awk '
    /^\[/ { table = $0; prev = ""; delete seen; next }
    /^[A-Za-z0-9_-]+(\.[A-Za-z0-9_-]+)+ *=/ {
      prefix = $1; sub(/\..*/, "", prefix)
      if (prefix != prev && (prefix in seen)) print (table == "" ? "(top)" : table) ": " prefix "."
      seen[prefix] = 1; prev = prefix; next
    }
    /^[^#[:space:]]/ { prev = "" }
  ' "${CONFIG}"
}

# bats test_tags=MISE-019
@test "MISE-019: [tools] has # Extras, and keys with the same dotted prefix stand together" {
  awk '/^\[/ { t = ($0 == "[tools]") } t && $0 == "# Extras" { f = 1 } END { exit !f }' \
    "${CONFIG}" || {
      echo "${CONFIG}: [tools] has no line '# Extras'"
      return 1
    }
  run -0 split_dotted_groups
  echo "${output}"
  [[ -z "${output}" ]]
}

# bats test_tags=MISE-019,network
@test "MISE-019: mise use on a copy of config.toml leaves it unchanged" {
  local dir="${BATS_TEST_TMPDIR:?}/mise"
  require_live
  mkdir -p "${dir}"
  cp -R "${CONFIG}" "${LOCK}" .config/mise/locks "${dir}/"
  run env -u MISE_GLOBAL_CONFIG_FILE MISE_CONFIG_DIR="${dir}" MISE_GLOBAL_CONFIG_ROOT="${dir}" \
    mise use --path "${dir}/config.toml" jq@latest
  ((status == 0)) || {
    echo "${output}"
    return 1
  }
  diff "${CONFIG}" "${dir}/config.toml"
}

# bats test_tags=MISE-005
@test "MISE-005: every core tool is latest, node lts, unless its line gives a pin reason" {
  local tool bad=0
  run -0 toml "${CONFIG}" '.tools | to_entries | .[]
    | select(.value != (if .key == "node" then "lts" else "latest" end))
    | select(.value | line_comment | test("^pin: \S") | not)
    | .key'
  for tool in "${lines[@]}"; do
    is_core "${tool}" || continue
    echo "${CONFIG}: core tool ${tool} is neither latest nor pinned with a reason"
    bad=1
  done
  ((! bad))
}

# bats test_tags=MISE-006
@test "MISE-006: config.toml declares no Python and no Rust" {
  run -0 toml "${CONFIG}" '.tools | keys | .[] | select(test("^(core:)?(python|rust)$"))'
  echo "${output}"
  [[ -z "${output}" ]]
}

# bats test_tags=MISE-007
@test "MISE-007: mise.lock records a version of every tool in config.toml" {
  local tool version bad=0
  run -0 toml "${CONFIG}" '.tools | keys | .[]'
  for tool in "${lines[@]}"; do
    version="$(TOOL="${tool}" toml "${LOCK}" '.tools[strenv(TOOL)][0].version')" || return 1
    [[ -n "${version}" && "${version}" != null ]] || {
      echo "${LOCK}: no version of ${tool}"
      bad=1
    }
  done
  ((! bad))
}

# bats test_tags=MISE-007
@test "MISE-007: each tool in mise.lock has both platforms, or a lock in locks/" {
  local tool path bad=0
  run -0 toml "${LOCK}" '.tools | to_entries | .[]
    | select(.value[0] | [has("platforms.linux-x64"), has("platforms.linux-arm64")] | all | not)
    | .key + "\t" + (.value[0].aube.path // "")'
  [[ ${#lines[@]} -gt 0 ]] || return 0
  while IFS=$'\t' read -r tool path; do
    if [[ -z "${path}" ]]; then
      echo "${LOCK}: ${tool} lacks linux-x64 or linux-arm64 and has no lock in locks/"
      bad=1
    elif [[ ! -d ".config/mise/${path}" ]]; then
      echo "${LOCK}: ${tool}: .config/mise/${path} is missing"
      bad=1
    fi
  done < <(printf '%s\n' "${lines[@]}")
  ((! bad))
}

# bats test_tags=MISE-009
@test "MISE-009: mise follows a repository's version files and activates a uv project's .venv" {
  config_is $'node\npnpm\nrust' '.settings.idiomatic_version_file_enable_tools[]'
  config_is true .settings.python.uv_venv_auto
}

# bats test_tags=MISE-010
@test "MISE-010: fresh.yml installs rustup through the Rust template's rust-toolchain.toml" {
  local t=.config/dev-templates/rust/rust-toolchain.toml
  [[ -f "${t}" ]]
  run -0 fresh_run rust
  [[ "${output}" == *"cp ~/${t} ."* ]]
}

# bats test_tags=MISE-016
@test "MISE-016: fresh.yml fails when mise install in a Rust or TypeScript repository writes mise.lock" {
  local id
  for id in rust typescript; do
    run -0 fresh_run "${id}"
    # shellcheck disable=SC2016 # the workflow's shell code, not expanded here
    [[ "${output}" == *'lock_before="$(cksum < ~/.config/mise/mise.lock)"'* ]]
    # shellcheck disable=SC2016 # the same
    [[ "${output}" == *'"$(cksum < ~/.config/mise/mise.lock)" != "${lock_before}"'* ]]
  done
}

# bats test_tags=MISE-011
@test "MISE-011: the CI workflow templates pin the versions mise.lock records" {
  MISE_GLOBAL_CONFIG_FILE="${CONFIG}" .config/dev-templates/common/check-pins.sh
}

# bats test_tags=MISE-012
@test "MISE-012: mise doctor reports no problems" {
  require_live
  run mise doctor
  ((status == 0)) || {
    echo "${output}"
    return 1
  }
}

# bats test_tags=MISE-013
@test "MISE-013: config.toml sets min_version" {
  run -0 toml "${CONFIG}" .min_version
  [[ "${output}" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]]
}

# bats test_tags=MISE-013
@test "MISE-013: min_version is no newer than the running mise" {
  local want got newest
  require_live
  want="$(toml "${CONFIG}" .min_version)"
  got="$(mise version --json)"
  got="$(jq -r .version <<<"${got}")"
  got="${got%% *}"
  newest="$(printf '%s\n' "${want}" "${got}" | sort -V)"
  newest="${newest##*$'\n'}"
  echo "min_version ${want}, mise ${got}"
  [[ -n "${got}" && "${newest}" == "${got}" ]]
}

# bats test_tags=MISE-014
@test "MISE-014: latest, lts and mise itself resolve only to releases at least 7 days old" {
  config_is 7d .settings.minimum_release_age
  config_is 7d .settings.self_update.minimum_release_age
  run -0 toml "${CONFIG}" '[.install_before, .minimum_release_age_excludes,
    .settings.install_before, .settings.minimum_release_age_excludes] | map(select(. != null))
    | length'
  [[ "${output}" == 0 ]]
}
