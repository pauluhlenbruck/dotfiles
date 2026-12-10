---
name: dotfiles-drift
description: Compare the dotfiles spec (~/.config/dotfiles/spec/) with the tracked files and report drift as one table. Use when asked to check the dotfiles for drift, audit them against the spec, or before committing a larger dotfiles change. Reports only; never edits.
---

# Dotfiles drift check

Compare what should be (`~/.config/dotfiles/spec/*.md`) with what is (the tracked files) and report.
**Never edit any file.** The user decides what to act on.

## Steps

1. **Mechanical checks.** Run `~/.config/dotfiles/drift-check.sh`. It lists tracked files,
   checks every file is in exactly one Scope, rule IDs and `(→ D-NNN)` links, and runs every
   `Check:` line. Keep its output: each `FAIL` becomes a row in the report.
2. **Read the spec.** `~/.config/dotfiles/spec/README.md` (format, index), then every spec file.
3. **Rules.** For each rule, find the code that satisfies or contradicts it in the files of
   its Scope (`dotfiles ls-files`; in a non-interactive shell use
   `/usr/bin/git --git-dir=$HOME/.dotfiles --work-tree=$HOME ls-files`). A passing `Check:`
   is evidence for OK; a rule without `Check:` needs a cited `file:line`. Give it a status:

   | Status | Meaning | Proposed action |
   | --- | --- | --- |
   | OK | Code satisfies the rule | none |
   | Missing | Spec ahead of code | implement, after user approval |
   | Violated | Code contradicts the rule | ask which side is right |
   | Uncovered | Code ahead of spec | propose a rule, or removal of the code |
   | Vague | Rule cannot be tested | propose a rewording |

4. **Uncovered behavior.** Within each Scope, list contract-level behavior no rule
   describes: entry points, load order, side effects, paths other files depend on, what is
   never tracked. Not every line of code.
5. **Decisions.** Read `~/.config/dotfiles/decisions.md` only for rules that link one, or if a
   proposed action depends on why a rule exists.

## Report

One Markdown table, columns **Rule or file · Status · Evidence · Proposed action**. Group rows
by spec file; list OK rules in one line per spec file (`OK: SHELL-001, SHELL-002, ...`) instead
of one row each, so the table shows what needs attention. End with the counts per status and
the `drift-check.sh` exit code.
