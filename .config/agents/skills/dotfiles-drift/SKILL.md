---
name: dotfiles-drift
description: Compare the dotfiles spec (~/.config/dotfiles/spec/) with the tracked files and report drift as one table. Use when asked to check the dotfiles for drift, audit them against the spec, or before committing a larger dotfiles change. Reports only; never edits.
disable-model-invocation: true
allowed-tools: Bash(~/.config/dotfiles/check:*) Bash(gh:*) mcp__claude_ai_Linear__list_issues mcp__claude_ai_Linear__list_issue_labels mcp__claude_ai_Linear__list_comments mcp__claude_ai_Linear__get_issue
---

# Dotfiles drift check

Compare what should be (`~/.config/dotfiles/spec/*.md`) with what is (the tracked files) and report.
**Never edit any file.** The user decides what to act on.

## Steps

1. **Mechanical checks.** Run `~/.config/dotfiles/check --network --slow`, so every test runs,
   those tagged `network` or `slow` included. It runs the bats tests
   `~/.config/dotfiles/tests/<spec>.bats`, one line per test (`ok` or `not ok`, named
   `<RULE-ID>: <what it shows>`), and a `FAIL` line for a bats warning. Keep its output: each
   `not ok` and `FAIL` becomes a row in the report, under the rule its name starts with. To
   review one Scope only, `~/.config/dotfiles/check --network --slow <spec>` (e.g. `agents`)
   runs only that spec file's tests.
2. **Read the spec.** `~/.config/dotfiles/spec/README.md` (format, index), then every spec file.
3. **Rules.** For each rule, find the code that satisfies or contradicts it in the files of
   its Scope (`dotfiles ls-files`; in a non-interactive shell use
   `git --git-dir=$HOME/.dotfiles --work-tree=$HOME ls-files`). Read each rule
   together with its tests, which carry its ID as a tag
   (`grep -n 'test_tags=.*RULE-ID\b' ~/.config/dotfiles/tests/*.bats`; the rule has no marker).
   A passing test is evidence for OK only for the part of the rule it shows: a part of the
   wording no test covers needs a cited `file:line`, as does a rule without tests. A test that
   no longer matches its rule's wording, or tests a rule that only this review can judge (what
   a skill says), is a row with status **Violated** (REPO-042, spec `README.md` Format). Give
   each rule a status:

   | Status | Meaning | Proposed action |
   | --- | --- | --- |
   | OK | Code satisfies the rule | none |
   | Missing | Spec ahead of code | implement, after user approval |
   | Violated | Code contradicts the rule | ask which side is right |
   | Vague | Rule cannot be tested | propose a rewording |

4. **Uncovered behavior.** Within each Scope, list contract-level behavior no rule
   describes (code ahead of spec): entry points, load order, side effects, paths other files
   depend on, what is never tracked. Not every line of code. Each becomes a row with status
   **Uncovered** and the action "propose a rule, or removal of the code".
5. **Linear.** If the agent has a Linear connection, list the labels of team `DEV`: each spec
   Prefix without a lowercase label of the same name is a row with status **Missing**. Then
   list the Done issues with label `dotfiles` (all pages) and, for each, its comments
   (AGENT-005, AGENT-011). Each is a row with status **Missing** when:
   - no top-level comment starts with the line `## Outcome`;
   - or no commit on `origin/main` has the line `Closes DEV-N`
     (`dotfiles fetch origin`, then `dotfiles log origin/main --grep '^Closes DEV-N$'`),
     and its outcome comment does not say `No commit`. This is how an issue set to Done
     before its work reached `origin/main` shows (AGENT-010).

   A Done issue titled `Housekeeping` is exempt from both: the user closes it, and it has
   no outcome comment (REPO-040). More than one open `Housekeeping` issue, or one with a
   label other than `dotfiles`, is a row with status **Violated** (REPO-040).

   Then read each open `dotfiles` issue with `get_issue` and `includeRelations`: its body for
   the spec rules and files it changes, its `relations` for `blocks` and `blockedBy`. Each
   pair that should block each other by the criterion of `dotfiles-issue` step 1.4 and has no
   link in either direction is a row with status **Missing** (AGENT-005, D-045): name both
   issues, which one blocks which, and the reason (the result it needs, or the shared rule or
   part of a file). An open issue with the label `ci` whose body names a path REPO-022 keeps
   direct is a row with status **Violated** (REPO-046).

   Without a connection, say this step was skipped.
6. **GitHub.** REPO-030 has no test: GitHub shows a ruleset only to an admin's login, which
   CI does not have. Read `gh api repos/pauluhlenbruck/dotfiles/rulesets`, then the one branch
   ruleset with `gh api repos/pauluhlenbruck/dotfiles/rulesets/<id>`, and
   `gh api repos/pauluhlenbruck/dotfiles --jq .allow_update_branch`. Compare them with every
   part of REPO-030; the status checks it requires are the jobs `ci (<system>)` of the matrix
   in `~/.github/workflows/ci.yml`, from GitHub Actions, and no other. Only read: never
   change a setting. Without `gh` logged in as an admin of the repository, say this step was
   skipped.
7. **Issues.** Every change needs a `DEV` issue (AGENT-008), so offer to file one for every row
   that is not OK, whether the user fixes it now or later. Rows that share one fix become one
   issue. Filing happens only after the report, when the user asks; the `dotfiles-issue` skill
   has the steps. A pair of issues without a blocking link is the exception: offer the link
   itself, not an issue. After the report, add each link the user agrees to with `save_issue`
   on the blocked issue (`blockedBy`), one at a time, and nothing else.
8. **Decisions.** Read `~/.config/dotfiles/decisions.md` only for rules that link one, or if a
   proposed action depends on why a rule exists.

## Report

One Markdown table, columns **Rule or file · Status · Evidence · Proposed action**. Group rows
by spec file; list OK rules in one line per spec file (`OK: SHELL-001, SHELL-002, ...`) instead
of one row each, so the table shows what needs attention. End with the counts per status, the
exit code of `check`, and an offer to file an issue for every row that is not OK, naming the
rows that would share one, and the links it would add for missing blocking links.
