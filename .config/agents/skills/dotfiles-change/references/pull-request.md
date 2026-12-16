# The pull request route

Steps 3.4 to 3.7 of `dotfiles-change`: after the commit on the issue's branch, in its
worktree.

4. Rebase and check: `git fetch origin`, `git rebase origin/main`, then run the worktree's
   own `.config/dotfiles/check` (`# skip live` and left-out tests are fine). For each failure
   of a `REPO-009` ID test on an ID the branch added, renumber the branch's ID to the next
   free one on `origin/main`, with every reference to it in the branch (spec, `decisions.md`,
   `Affects:` lines, skills), and commit. Never renumber an ID that came from `main`
   (REPO-025). Re-lock `mise.lock` if the rebase conflicted there.
   Run `check` again until nothing fails.
5. Push the branch: `git push -u origin <branch>` (force-with-lease after a rebase of an
   already pushed branch).
6. Open the pull request: `gh pr create --base main --title '<title>' --body-file <file>`.
   The title is the commit format with the final IDs (REPO-024); the body says in a few
   lines what changed and ends with `Closes DEV-N` (plus any attribution line your
   instructions require). Name other issues in it only on purpose: Linear links every issue
   a pull request names. Set the issue to In Review (AGENT-010), and give the user the pull
   request's URL.
7. After the user merges it: the deploy and cleanup are steps of the `dotfiles-worktree`
   skill (pull in `$HOME`, `check`, `worktree finish`). This session runs in the workspace
   that `finish` closes, so they run from `$HOME`, not from here.
