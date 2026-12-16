# Spec: Agents

Scope: `.agents/**`, `.config/agents/**`, `.claude/**`, `.config/.claude/**`
Prefix: `AGENT`

- **AGENT-001** Agent instructions are `AGENTS.md` files (agents.md) and skills are in the
  Agent Skills format (agentskills.io), so any agent that supports those standards can use
  them. A skill's steps name a tool as its server or program names it, such as an MCP
  server's `get_issue`, never by one agent's ID for it, such as `mcp__<server>__get_issue`;
  such IDs appear only in `allowed-tools`. Claude Code is the agent the setup is tested with;
  its settings, the links in `~/.claude/skills` and the worktree sessions are its own. Portable instructions for every project
  live in `~/.config/agents/AGENTS.md`. `~/.claude/CLAUDE.md` only imports it and
  `~/.claude/AGENTS.local.md`, in that order. (→ D-083)
- **AGENT-002** Claude Code's user directory is `~/.claude`, its default: no shell that reads
  `~/.bashrc` sets `CLAUDE_CONFIG_DIR`, and nothing under `~/.config/claude` is tracked.
  (→ D-092)
- **AGENT-003** `~/.claude/.gitignore` is an allowlist. Exactly `.gitignore`,
  `CLAUDE.md`, `settings.json` and the skill symlinks `skills/dotfiles-*` are tracked there;
  `.claude.json`, credentials and other state never are. (→ D-010, D-019)
- **AGENT-004** `~/.claude/settings.json` is valid JSON, turns Claude Code's own updater
  off, and defines no hooks: hooks exist only per project. (→ D-006, D-003)
- **AGENT-005** The `dotfiles-drift` skill runs `~/.config/dotfiles/check`, then reports each
  rule as OK, Missing, Violated or Vague with evidence, and lists behavior no rule describes as
  Uncovered, per Scope. It also reports the issues that break the rules for issues. It
  reports and never edits: for every row that is not OK it offers an issue through the
  `dotfiles-issue` skill, or a blocking link between two
  issues, and files each only after the user agrees. (→ D-012, D-020, D-023, D-045, D-065, D-071)
- **AGENT-006** Skills live in `~/.config/agents/skills/<name>/`. For each one,
  `~/.claude/skills/<name>` is a tracked relative symlink to
  `../../.config/agents/skills/<name>`, for Claude Code, and `~/.agents/skills/<name>` is one to
  `../../.config/agents/skills/<name>`, the user-level folder that the Agent Skills
  integration guide names for every agent. (→ D-010)
- **AGENT-007** The `dotfiles-change` skill holds the steps for changing the dotfiles: the
  issue first, then the spec, `~/.config/dotfiles/check`, the slow checks that apply
  (mise lock, dev-templates, nvim health), staging by explicit path, a commit message naming
  the rule IDs, and last the outcome comment (AGENT-011), with a shorter path for a
  housekeeping change (REPO-040). `~/.config/AGENTS.md` keeps the rules and points to the skill
  for the steps without repeating them. (→ D-013, D-023, D-068)
- **AGENT-008** Before editing a tracked dotfile, an agent names the issue (REPO-019) the work
  belongs to: an open issue that covers it, or a new one it proposed and the user agreed to.
  When it cannot read the repository's issues it stops and asks. (→ D-018) It then reads the
  issue: body, Agent notes, comments and the issues that block it. Before editing it asks the
  user every open question in it and waits for the answers, and it does not start while an
  issue that blocks it is open, naming that issue. (→ D-044)
- **AGENT-009** The `dotfiles-issue` skill holds the steps for finding or proposing the
  issue for a dotfiles change or for open work found along the way: the search for an open
  issue that covers it (the Housekeeping issue for a housekeeping change, REPO-040), the
  labels (REPO-019, REPO-046), the blocking links and the body. It creates an issue and its
  links only after the user agrees; when it cannot read the repository's issues it stops and
  asks. (→ D-019, D-044, D-085)
- **AGENT-010** An agent never closes or reopens an issue. An issue is closed only by GitHub,
  when its closing commit or merged pull request reaches `main` (`Closes #N`, REPO-020,
  REPO-024), or by the user, who closes one that is dropped as not planned. (→ D-023)
- **AGENT-011** When an agent finishes the work on an issue, it writes one top-level
  comment on the issue whose first line is `## Outcome`, naming the commit or pull request, or
  saying `No commit` and why. It is written after the closing commit (work committed in
  `$HOME`) or when the pull request is opened (work done in a worktree). Every issue closed as
  completed has one, except the Housekeeping issue (REPO-040), which has none. (→ D-023, D-068)
- **AGENT-012** The `dotfiles-worktree` skill starts and finishes the worktree of an issue on
  the pull request route (REPO-022): it reads the issue's title and the issues that block it;
  it refuses, saying why, for the Housekeeping issue (REPO-040), and while an issue that
  blocks it is open, naming that issue; it runs `~/.config/dotfiles/worktree start` with the
  issue's number and title, and after the issue's pull request merges, `worktree finish`. It
  never answers a dialog in the started session for the user. `~/.config/AGENTS.md` points to
  it. When it cannot read the repository's issues it stops and asks.
  (→ D-026, D-044, D-085)
- **AGENT-013** In an issue's worktree, an agent uses that checkout's own `git`, not
  the `dotfiles` function, stages by explicit path and commits only on the issue's branch. The
  user's request to commit there also covers rebasing the branch on `origin/main`, running the
  worktree's `check` (exit 0), pushing the branch and opening its pull request with
  `gh pr create` (REPO-024). An agent never pushes to `main` from a worktree and never merges a
  pull request. On the direct route (REPO-022) the user's request to commit also covers pushing
  `main` from `$HOME`; an agent asks once for both, and when the push fails it reports that and
  neither rebases nor forces. (→ D-027)
- **AGENT-015** `~/.config/agents/AGENTS.md` tells an agent to delete only paths its own
  session created, each by its exact path, and never to delete with a glob over a location
  other sessions share, such as `/tmp`, `~/wt` or the bare repo's `worktrees/`.
- **AGENT-016** The `dotfiles-docs` skill reviews `~/.github/README.md` and the help
  `~/.config/dotfiles/doc/*.txt` against REPO-007 and REPO-036: it reports each fact held in
  more than one place, each spec rule restated instead of linked, each statement that the
  spec or the tracked files contradict, owner workflow in the user manual, and chapters to
  merge, move or shorten, each with a proposed fix. It edits only after the report, only the
  rows the user approves and only the README and the help, through `dotfiles-issue` and
  `dotfiles-change`. A disagreement between the spec and the code it reports as drift and
  never fixes. `~/.config/AGENTS.md` points to it. (→ D-078)
- **AGENT-017** `~/.claude/settings.json` denies (`permissions.deny`) the Bash commands
  that break an agent prohibition: any with ` --no-verify` or its short form `commit -n` (it
  skips the hooks of REPO-021, REPO-037 and REPO-047), `add -A`, `add --all`, `add .`,
  `commit -a` and `commit --all`
  (`~/.config/AGENTS.md`); any that names `DOTFILES_NO_ISSUE` (REPO-020);
  `gh pr merge` (AGENT-013); and `gh issue close` (AGENT-010). The prohibitions stay in the instructions. (→ D-082)
- **AGENT-018** Each skill's `SKILL.md` starts with YAML front matter that a strict YAML
  parser reads, holding a `name` equal to the skill's folder name, of 1 to 64 characters from
  `a-z`, `0-9` and single hyphens, with no hyphen at either end, and a `description` of 1 to
  1024 characters, as the Agent Skills specification requires. An `allowed-tools`, where
  present, is one string of entries separated by single spaces, each a tool name or
  `Name(pattern)` with no space inside; a command prefix is written `Bash(<command>:*)`.
  (→ D-083)
- **AGENT-019** The `dotfiles-trim` skill reviews what agents read (`AGENTS.md` files, skills,
  the spec and `decisions.md`) for text that repeats another of these files, restates a rule or
  tells an agent nothing it acts on. It reports first, with the bytes each fix saves, and edits
  only the rows the user approves, through `dotfiles-issue` and `dotfiles-change`, and never the
  README or the help (AGENT-016). Only the user starts it: its front matter sets
  `disable-model-invocation` to true. (→ D-089)
- **AGENT-020** Only the user starts the `dotfiles-drift` and `dotfiles-docs` skills: the front
  matter of each sets `disable-model-invocation` to true. (→ D-089)
- **AGENT-021** `~/.config/agents/AGENTS.md` is at most 2000 bytes, each skill's `description`
  at most 450 bytes and each `SKILL.md` at most 7000 bytes.
- **AGENT-022** `.config/.claude/settings.json` holds the Claude Code project settings of a
  session started in a checkout's `.config`, `$HOME`'s or a worktree's. It defines two hooks,
  each running the checkout's `.config/dotfiles/check-on-stop`: a SessionStart hook, with the
  argument `start` (AGENT-023), and a Stop hook, with a timeout of 600 seconds. The Stop hook
  runs the checkout's `check` (REPO-010) only when the checkout's tracked and untracked files
  differ both from the state recorded for the session (AGENT-023) and from the state `check`
  last ran on for the hook, passing or failing. When `check` fails, it blocks the stop once:
  it exits 2 with the failed tests on stderr. On the retry it reports what remains as a
  `systemMessage` and exits 0, without running `check` again on unchanged files. Without jq
  it exits 1 with the problem on stderr. (→ D-090)
- **AGENT-023** `check-on-stop` keeps its state in the folder `check-on-stop` of the
  checkout's git dir. `check-on-stop start` records the state of the checkout's files for the
  session whose `session_id` its input names, unless that session has a record or the input's
  `source` is `compact`; it prints nothing on stdout and deletes the records no session
  renewed for more than 30 days. Every stop renews its session's record. At a stop, a session
  without a record counts as having changed the files. (→ D-090)
