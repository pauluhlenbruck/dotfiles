# Global agent instructions

Portable across machines (version controlled in the dotfiles repo, symlinked to
`~/.claude/AGENTS.md`). Machine-specific facts belong in `~/.claude/AGENTS.local.md`,
which is not version controlled.

## Principles
- Enforce quality with deterministic checks (formatters, linters, type checkers, tests,
  hooks), so agent-produced code and system changes can be trusted and errors do not
  compound.
- Do not loosen a check to make something pass. Fix the code, or add an explicit,
  commented exclusion.
- Say how a change can be verified mechanically.
- Never skip a check silently. Missing tools or configs fail loudly.
- Verify tool names, flags and versions against what is installed. Do not rely on memory.

## See also
- `~/.config/dev-templates/AGENTS.md`: tooling conventions for Python, Rust and TypeScript.
