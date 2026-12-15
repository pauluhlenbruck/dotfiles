---
name: dotfiles-docs
description: "Consolidate the dotfiles docs (~/.github/README.md and the Neovim help in ~/.config/dotfiles/doc/): report facts said twice, spec rules restated instead of linked, stale commands or paths, owner workflow in the user manual, chapters to merge, move or shorten; then edit only the rows the user approves. Use when asked to consolidate, tidy, dedupe, review or shorten the dotfiles docs, help, manual or README."
disable-model-invocation: true
allowed-tools: Bash(~/.config/dotfiles/check:*)
---

# Consolidating the dotfiles docs

What the docs must be is in REPO-007, REPO-015, REPO-036 and REPO-038
(`~/.config/dotfiles/spec/repo.md`): each fact has one home; the README and the help say in
plain words what to do and link a spec rule instead of restating it; the user manual
(`doc/dot_0N.txt`) holds no word of the owner's workflow; the maintenance guide
(`doc/dot_1N.txt`) holds the steps the owner takes by hand. This skill finds where the docs
fall short of that, **reports first, and edits only the rows the user approves**. It edits
only `~/.github/README.md` and `~/.config/dotfiles/doc/*.txt`.

## 1. Review

1. **Mechanical checks.** Run `~/.config/dotfiles/check repo`. Keep each `not ok` of a
   REPO-007, REPO-015, REPO-036 or REPO-038 test: it is a row in the report.
2. **Read.** `~/.github/README.md`, `~/.config/dotfiles/doc/dotfiles.txt`, every
   `doc/dot_*.txt` in the order of the table of contents, then `spec/README.md` and every spec
   file. Read `decisions.md` only for a rule that links one, or when a fix depends on why a
   rule exists.
3. **Facts.** Go through every paragraph and note each fact it states with its place
   (`file:line`). Compare them across files and with the spec.
4. **Findings.** Give each a kind:

   | Kind | Meaning | Proposed fix |
   | --- | --- | --- |
   | Duplicate | Same fact in two docs, or two chapters | keep it in the home REPO-036 gives it, link it from the other |
   | Restated | Repeats a spec rule's conditions | plain steps and a link `\|RULE-ID\|` |
   | Stale | Command, flag, path, tag or behavior that is wrong | the right text, verified against tracked files and the tool's `--help` |
   | Drift | The doc matches the code but the spec says otherwise, or the reverse | none here: report it (`dotfiles-drift`) |
   | Misplaced | Owner workflow in `dot_0N`, or content in the wrong chapter | move it, naming the target chapter |
   | Structure | A chapter too thin to stand alone, or one holding two topics | merge or split, naming the chapters |
   | Wording | Longer than it needs to be, or unclear | the shorter text, same meaning |

   Verify every Stale finding before reporting it; never report one from memory. Where the
   doc and the code agree and the spec does not, or the spec and the doc agree and the code
   does not, it is Drift (`~/.config/AGENTS.md`: report, never fix either side).

## 2. Report

One Markdown table, columns **Place · Kind · Evidence · Proposed fix**, grouped by file
(README, then chapters in the table of contents' order). Evidence quotes the text and names
the other place or the rule. End with the counts per kind, the exit code of `check repo`, and
a question: which rows to apply. Rows that share one fix say so. Edit nothing before the user
answers.

## 3. Edit the approved rows

1. **Issue.** `dotfiles-issue`: an edit to the help alone is housekeeping (REPO-040); one that
   touches `.github/**`, adds or removes a chapter file, or needs a spec change gets its own
   issue. Drift rows and findings in the spec, `decisions.md`, `AGENTS.md` or a skill become
   proposed issues; this skill never edits those files.
2. **Steps.** `dotfiles-change`: from reading the issue through `check`, the commit when
   the user asks, and the outcome comment.
3. **Help rules** (REPO-038 checks the form; keep the rest by hand):
   - vimdoc as `:help help-writing` says, no line wider than 78 columns;
   - each chapter keeps its header (`*dot_NN.txt*  <title>`, the part's title line) and
     its footer (`Next: |dot_NN.txt|  Contents: |dotfiles|`, only `Contents:` in a part's
     last chapter, then the modeline);
   - `doc/dotfiles.txt` lists every chapter of each part; a merged or split chapter changes
     it, and the `Next:` links on both sides;
   - when a tag moves or goes, update every `|tag|` that names it (`grep -rn '|tag|'
     ~/.config/dotfiles/doc ~/.github/README.md`);
   - diagrams stay in `dot_07.txt` only (REPO-015);
   - the README stays within REPO-036's limits and is the only home of the install
     command and the supported systems.
4. Run `~/.config/dotfiles/check` until it exits 0, and show the user `dotfiles diff`.
