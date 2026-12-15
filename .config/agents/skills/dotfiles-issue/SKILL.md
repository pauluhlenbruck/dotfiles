---
name: dotfiles-issue
description: "Find or propose the Linear issue (team DEV, label dotfiles) for a dotfiles change or for open work found while working: duplicate check, labels from the spec Prefixes and the lane, body, creation only after the user agrees. Use before editing a tracked dotfile (dotfiles-change step 1.0), when a drift report has rows to defer, or when open work turns up mid-task."
allowed-tools: mcp__claude_ai_Linear__list_issues, mcp__claude_ai_Linear__list_issue_labels, mcp__claude_ai_Linear__get_issue
---

# Finding or proposing a dotfiles issue

The rules are in `~/.config/AGENTS.md` (every change belongs to a `DEV` issue; open work lives
in Linear). These are the steps.

## 0. Connection

Linear is reached through the agent's Linear MCP connection (`https://mcp.linear.app/mcp`).
Without one, stop and ask the user to connect it. Never skip this step silently.

## 1. Look for an existing issue

0. Housekeeping (REPO-040): a change that changes nothing in `spec/` or `decisions.md`, adds
   no tracked file, and leaves `.config/dotfiles/install` and `.github/**` alone belongs to
   the open `dotfiles` issue titled `Housekeeping`, whatever its files' lane. Name it and
   stop here; skip the labels and blocking steps. When none is open, propose one (step 3):
   title `Housekeeping`, labels `dotfiles` and `live` only, no blocking links, body "Small
   changes that touch no spec rule (REPO-040). The user closes this issue and opens the
   next.". A change that turns out to need a rule leaves housekeeping and gets its own issue.
1. List the open issues in team `DEV` with label `dotfiles` (all pages: follow the cursor
   while `hasNextPage` is true).
2. If one covers the task, name it (`DEV-N` and its title) and stop here. If one covers it
   only in part, say so and ask whether to work under it or propose a new one.
3. Done or cancelled issues are not reused, but name a closely related one in the proposal.
4. Blocking: from the same list, find the open issues the new one has to wait for or that
   have to wait for it (AGENT-009, D-044). One issue blocks another when:
   - the other needs its result, or
   - both change the same spec rule or the same part of a file, so working them in parallel
     would conflict.

   Sharing a spec file is not enough on its own. Read an issue's body (`get_issue`) when its
   title does not say which rules or files it changes.

## 2. Labels

1. Find the spec files the work concerns: `~/.config/dotfiles/spec/README.md` maps Scopes
   (paths) to spec files and Prefixes.
2. Labels: `dotfiles`, plus the lowercase Prefix of each of those spec files (e.g. `AGENT` →
   `agent`).
3. List the labels of team `DEV`. A Prefix without its label is drift: report it, and offer
   to create the label (description `Dotfiles spec area <PREFIX> (spec/<file>.md)`) only with
   the user's agreement. Never drop a label silently because it is missing.
4. Lane: exactly one label of the group `lane`, from the paths the work touches
   (REPO-022 in `~/.config/dotfiles/spec/repo.md`). Several lanes: the most restrictive wins,
   `live` over `worktree`. Name the paths that decided it; the user may
   override the lane.
5. CI: propose the label `ci` for a `worktree` issue whose change might not work the same on
   every supported system (REPO-046, REPO-039), e.g. the install script, distro-specific
   commands or paths, or something that needs a clean machine to test. It is a judgement:
   say why. A `ci` issue is never worked live. A `live` issue never gets `ci`; if its change
   needs CI, say so and propose splitting it.

## 3. Proposal

Show the user the proposal before creating anything:

- **Team:** `DEV`
- **Title:** short, imperative, e.g. `Add a skill for proposing dotfiles issues`.
- **Labels:** from step 2, each with the spec file or rule that brings it in, and the lane
  with the paths that decided it, and `ci` with its reason if step 2.5 proposes it.
- **Blocked by** / **Blocks:** the issues from step 1.4, each with the reason (the result it
  needs, or the shared rule or part of a file). Say `none` when there are none.
- **Body:** for people. Short sentences, one term per concept: what is wrong or missing and
  what done looks like. Agent detail (files, rule IDs, plan, open questions) goes in a
  collapsible section at the end:

  ```
  >>> Agent notes

  - ...

  >>>
  ```

  Never put open work into a tracked file instead (REPO-019).

End the message with the question on its own, e.g. "Create this issue in Linear team DEV?"

## 4. Creation

Only after the user agrees: create it with `save_issue` (team `DEV`, the labels, the body as
shown, with real newlines, and the links the user agreed to as `blockedBy` and `blocks`).
Report the identifier and URL. Work on the dotfiles then names that issue, and its commits carry `Closes DEV-N` or `Part of DEV-N` (REPO-020).
