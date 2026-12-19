# Global agent instructions

## Principles
- Enforce quality with deterministic checks (formatters, linters, type checkers, tests,
  hooks).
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

## Writing
- Code comments: only what the code cannot say (a constraint, a non-obvious reason), in one
  line where possible. Never restate the code, describe how it came to be, or explain a
  choice the reader would not question.
- Replies: as short as possible, as long as necessary. Necessary is the answer, what the user
  has to decide, and anything that failed, was skipped or will surprise them.

## Tools and configs
- CLI tools and runtimes come from mise, declared as `latest` in `~/.config/mise/config.toml`.
  Never install them with apt, `npm -g`, `pip`,
  `cargo install` or `uv tool install`; propose an entry there instead. Python versions are the exception: uv owns them, pinned per project.
- Configs live in `~/.config`, tracked in a bare dotfiles repo. Read `~/.config/AGENTS.md`
  before changing anything there.
