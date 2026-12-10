# Spec: Agents

Scope: `.config/agents/**`, `.config/claude/**`
Prefix: `AGENT`

- **AGENT-001** Portable instructions for any coding agent live in
  `~/.config/agents/AGENTS.md`. `~/.config/claude/CLAUDE.md` only imports it and
  `~/.config/claude/AGENTS.local.md`, in that order.
  Check: `test "$(cat .config/claude/CLAUDE.md)" = "$(printf '%s\n' '@~/.config/agents/AGENTS.md' '@~/.config/claude/AGENTS.local.md')"`
- **AGENT-002** Claude Code's user directory is `~/.config/claude` (`CLAUDE_CONFIG_DIR`, see
  SHELL-003). `~/.claude` holds nothing but `child-logs/`, and nothing in it is tracked.
  (→ D-005)
  Check: `test ! -e .claude || test -z "$(ls -A .claude | grep -vx child-logs)"`
- **AGENT-003** `~/.config/claude/.gitignore` is an allowlist. Exactly `.gitignore`,
  `CLAUDE.md`, `settings.json` and `skills/dotfiles-drift/SKILL.md` are tracked there;
  `.claude.json`, credentials and other state never are.
  Check: `test "$($DOTFILES_GIT ls-files .config/claude | tr '\n' ' ')" = ".config/claude/.gitignore .config/claude/CLAUDE.md .config/claude/settings.json .config/claude/skills/dotfiles-drift/SKILL.md "`
- **AGENT-004** `~/.config/claude/settings.json` is valid JSON, turns Claude Code's own updater
  off, and defines no hooks: hooks exist only per project. (→ D-006, D-003)
  Check: `jq -e '.env.DISABLE_AUTOUPDATER == "1" and (has("hooks") | not)' .config/claude/settings.json >/dev/null`
- **AGENT-005** The `dotfiles-drift` skill runs `~/.config/dotfiles/drift-check.sh`, then
  reports each rule as OK, Missing, Violated or Vague with evidence, and lists uncovered
  behavior per Scope. It reports and never edits.
