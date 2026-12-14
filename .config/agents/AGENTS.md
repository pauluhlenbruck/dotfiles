# Global agent instructions

Portable across machines (version controlled in the dotfiles repo; Claude Code loads it
through `~/.config/claude/CLAUDE.md`, which imports it). Machine-specific facts belong in
`~/.config/claude/AGENTS.local.md`, which is not version controlled.

## Principles
- Enforce quality with deterministic checks (formatters, linters, type checkers, tests,
  hooks), so agent-produced code and system changes can be trusted and errors do not
  compound.
- Every linter and type checker, for every language, runs at its strictest: every stable rule,
  group and strictness option on, warnings fail. Formatters run in check mode. Every exception
  is explicit, with its reason in a comment.
- Do not loosen a check to make something pass. Fix the code, or add an explicit,
  commented exclusion.
- Say how a change can be verified mechanically.
- Never skip a check silently. Missing tools or configs fail loudly.
- Verify tool names, flags and versions against what is installed. Do not rely on memory.
- Several agent sessions may run on one machine at once. Delete only paths this session
  created, each by its exact path. Never delete with a glob over a location other sessions
  share (`/tmp`, `~/wt`, the bare dotfiles repo's `worktrees/`).

## Tools and configs
- CLI tools and runtimes come from mise, declared as `latest` in `~/.config/mise/config.toml`
  (resolved versions in `mise.lock`; an exact version only with a `# pin: <reason>` comment). Never install them with apt, `npm -g`, `pip`,
  `cargo install` or `uv tool install`; propose an entry there instead. Python versions are the exception: uv owns them, pinned per project.
  Tools below `# Extras` there, and those in the untracked `config.local.toml`, are the
  user's extras: nothing tracked may rely on one.
- Configs live in `~/.config`, tracked in a bare dotfiles repo. Read `~/.config/AGENTS.md`
  before changing anything there.

## See also
- `~/.config/dev-templates/AGENTS.md`: tooling conventions for Python, Rust and TypeScript.
