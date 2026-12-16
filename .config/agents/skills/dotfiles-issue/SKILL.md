---
name: dotfiles-issue
description: "Find or propose the GitHub issue for a dotfiles change or for open work found while working. Use before editing a tracked dotfile (dotfiles-change step 1.0), when a drift report has rows to defer, or when open work turns up mid-task."
---

# Finding or proposing a dotfiles issue

The rules are in `~/.config/AGENTS.md`. These are the steps.

## 0. Access

The issues are those of the dotfiles' GitHub repository (REPO-019), read and written with
`gh issue`. In `$HOME`, where `gh` finds no repository, run it as
`GIT_DIR=$HOME/.dotfiles gh issue ...`; in a worktree it needs no prefix. If `gh` is missing
or not logged in, stop and ask the user.

## 1. Look for an existing issue

0. Housekeeping (REPO-040): a change that changes nothing in `spec/` or `decisions.md`, adds
   no tracked file, and leaves `.config/dotfiles/install` and `.github/**` alone belongs to
   the open issue titled `Housekeeping`. Name it and
   stop here; skip the labels and blocking steps. When none is open, propose one (step 3):
   title `Housekeeping`, no label, no blocking links, body "Small
   changes that touch no spec rule (REPO-040). The user closes this issue and opens the
   next.".
1. List the open issues: `gh issue list --state open --limit 500 --json number,title,labels`.
2. If one covers the task, name it (`#N` and its title) and stop here. If one covers it
   only in part, say so and ask whether to work under it or propose a new one.
3. Closed issues are not reused, but name a closely related one in the proposal.
4. Blocking: from the same list, find the open issues the new one has to wait for or that
   have to wait for it (AGENT-009, D-044). One issue blocks another when:
   - the other needs its result, or
   - both change the same spec rule or the same part of a file, so working them in parallel
     would conflict.

   Sharing a spec file is not enough on its own. Read an issue's body (`gh issue view <N>`) when its
   title does not say which rules or files it changes.

## 2. Labels

1. Find the spec files the work concerns: `~/.config/dotfiles/spec/README.md` maps Scopes
   (paths) to spec files and Prefixes.
2. Labels: the lowercase Prefix of each of those spec files (e.g. `AGENT` → `agent`).
3. List the repository's labels (`gh label list`). A Prefix without its label is drift: report it, and offer
   to create the label (description `Dotfiles spec area <PREFIX> (spec/<file>.md)`) only with
   the user's agreement. Never drop a label silently because it is missing.
4. CI: propose the label `ci` for an issue whose change might not work the same on every
   supported system (REPO-046, REPO-039), e.g. the install script, distro-specific commands
   or paths, or something that needs a clean machine to test. It is a judgement: say why. An issue that changes a path REPO-022
   keeps direct never gets `ci`; if part of its change needs CI, say so and propose splitting
   it.

## 3. Proposal

Show the user the proposal before creating anything:

- **Title:** short, imperative, e.g. `Add a skill for proposing dotfiles issues`.
- **Labels:** from step 2, each with the spec file or rule that brings it in, and `ci` with
  its reason if step 2.4 proposes it.
- **Blocked by** / **Blocks:** the issues from step 1.4, each with the reason (the result it
  needs, or the shared rule or part of a file). Say `none` when there are none.
- **Body:** for people: what is wrong or missing and what done looks like. Agent detail (files,
  rule IDs, plan, open questions) goes in a collapsible `Agent notes` section at the end
  (`<details><summary>Agent notes</summary>`, a blank line, the notes, `</details>`).

End the message with the question on its own, e.g. "Create this issue on GitHub?"

## 4. Creation

Only after the user agrees: write the body as shown to a file and create the issue with
`gh issue create --title '<title>' --body-file <file>`, a `--label` for each label, and the
links the user agreed to as `--blocked-by <N>,<M>` and `--blocking <N>`. Report the number and
URL.
