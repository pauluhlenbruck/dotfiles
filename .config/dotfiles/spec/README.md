# Spec

What the dotfiles must be. The tracked files are what is; these rules are what should be;
`~/.config/dotfiles/check` (the mechanical gate) and the `dotfiles-drift` agent skill (the full
review) compare the two.
Reasons live in [`../decisions.md`](../decisions.md); usage lives in the user manual, the
Neovim help [`../doc/dotfiles.txt`](../doc/dotfiles.txt) (`:help dotfiles`), with
[`~/.github/README.md`](../../../.github/README.md) as the front page.

## Index

Every tracked file falls in exactly one Scope.

| File | Prefix | Scope |
| --- | --- | --- |
| [repo.md](repo.md) | `REPO` | `LICENSE`, `.github/**`, `.config/AGENTS.md`, `.config/dotfiles/**` |
| [shell.md](shell.md) | `SHELL` | `.bash_profile`, `.bashrc`, `.config/bash/**`, `.config/readline/**` |
| [git.md](git.md) | `GIT` | `.config/git/**` |
| [toolchain.md](toolchain.md) | `MISE` | `.config/mise/**` |
| [editor.md](editor.md) | `NVIM` | `.config/nvim/**` |
| [multiplexers.md](multiplexers.md) | `MUX` | `.config/tmux/**`, `.config/herdr/**` |
| [terminal.md](terminal.md) | `TERM` | `.config/rio/**` |
| [agents.md](agents.md) | `AGENT` | `.agents/**`, `.config/agents/**`, `.claude/**`, `.config/.claude/**` |
| [templates.md](templates.md) | `TMPL` | `.config/dev-templates/**` |

## Format

- Header: `# Spec: <component>`, then `Scope:` (backticked globs, relative to `$HOME`) and
  `Prefix:` (backticked). A glob is matched like bash `[[ path == glob ]]`, so `*` also
  crosses `/`.
- Rules: `- **PREFIX-NNN** <statement>`. One testable statement each, present tense. A plain
  statement means MUST; MUST NOT and MAY are written out.
- IDs are never renumbered or reused once on `main`; a branch's new IDs follow REPO-025. A rule that no longer applies is deleted; git history
  keeps it.
- Contracts and invariants (paths, entry points, load order, idempotency, platforms, what is
  never tracked), not a restatement of a line of code.
- A config value gets a rule only when another file, tool or workflow relies on it; otherwise
  the config file is its only home, with any reason in a comment beside it. No new rule is
  added until something breaks that the spec did not cover; that rule then states the contract
  that broke. (→ D-084)
- No rationale, alternatives, history, open questions or TODOs. A reason worth keeping goes to
  `decisions.md`; the rule ends with `(→ D-NNN)`.
- A rule may describe something not built yet; the drift check reports it as Missing.
- A rule's checks are bats tests in `../tests/<spec>.bats`; REPO-042 and REPO-043 say how they
  are tagged, named and run. The rule carries no marker.
- A test runs the thing the rule is about (a script, a hook, a program that loads the config),
  reads a value from a config file, or tests that a path, link or reference resolves. It never
  searches prose or script source for wording. A rule that only the `dotfiles-drift` review
  can judge, such as what an agent's skill says, has no test.
- Every test can run in CI (REPO-029). A rule about something CI cannot reach has no test;
  the `dotfiles-drift` review judges it. (→ D-071)
