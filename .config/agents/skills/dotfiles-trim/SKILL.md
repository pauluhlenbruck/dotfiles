---
name: dotfiles-trim
description: "Trim what agents read in the dotfiles (AGENTS.md files, skills, spec, decisions): report text that repeats, restates or tells an agent nothing it acts on, with the bytes each fix saves, then edit only the rows the user approves. Run by the user as /dotfiles-trim."
disable-model-invocation: true
allowed-tools: Bash(~/.config/dotfiles/check:*)
---

# Trimming what agents read

Report first; edit only the rows the user approves. A trim never changes what an agent must
do. The README and the help belong to `dotfiles-docs`, not to this skill.

## 1. Measure

`wc -c` every file below and keep the numbers, grouped by when an agent loads it:

| Tier | Files |
| --- | --- |
| Every session | `~/.config/agents/AGENTS.md`; the `description` of every skill that the model may invoke |
| Session in `~/.config` | `~/.config/AGENTS.md` |
| On trigger | each `~/.config/agents/skills/*/SKILL.md` and its other files; nested `AGENTS.md` files (`dotfiles ls-files '*AGENTS.md'`) |
| On demand | `~/.config/dotfiles/spec/*.md`, `~/.config/dotfiles/decisions.md` |

## 2. Review

Read every file of the first three tiers and the spec; read a decision only when a finding
depends on it. For each sentence ask: would an agent act wrongly without it, here? If not,
it is a finding:

| Kind | Meaning | Proposed fix |
| --- | --- | --- |
| Duplicate | The same instruction in two of these files | keep it in its home, drop or link the other |
| Restated | A spec rule retells a skill's steps, or a skill retells a rule's conditions | the rule keeps the contract, the skill the steps |
| Enforced | Prose for what a test, hook or deny rule already stops | drop it, or one line naming the check |
| Inert | History, reasons, notes about the file itself, what an agent does anyway | delete |
| Verbose | Longer than its meaning needs | the shorter text |
| Early | Loaded in a higher tier than the task that needs it | move it down: into a skill, or a file the skill names |
| Scriptable | Fixed steps an agent retypes each time | a script the skill calls (an issue, not an edit) |

Homes: a rule in the spec, a reason in `decisions.md`, steps in one skill, a prohibition once
in `~/.config/AGENTS.md`. Text that is wrong is not a trim: report it as drift
(`dotfiles-drift`).

## 3. Report

One Markdown table, columns **Place · Kind · Evidence · Proposed text · Bytes saved**, the
highest tier first. Evidence quotes the text and names the other place. End with bytes per
tier now and after all rows, and ask which rows to apply. Rows that share one fix say so.

## 4. Edit the approved rows

1. `dotfiles-issue`: wording in a skill or an `AGENTS.md` alone is housekeeping; a row that
   touches `spec/` or `decisions.md`, or adds a file, gets its own issue. A changed spec rule
   needs the user's approval of its new text, row by row.
2. `dotfiles-change` for the steps. Then show `dotfiles diff --stat` and the bytes per tier
   before and after.
