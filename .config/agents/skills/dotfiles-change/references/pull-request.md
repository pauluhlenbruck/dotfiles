# The pull request route

Steps 3.4 to 3.7 of `dotfiles-change`: after the commit on the issue's branch, in its
worktree.

4. Write the pull request's title and body file. The title is the commit format with the
   final IDs (REPO-024); the body says in a few lines what changed and ends with
   `Closes DEV-N` (plus any attribution line your instructions require). Name other issues
   in it only on purpose: Linear links every issue a pull request names.
5. Run `.config/dotfiles/worktree submit DEV-N '<title>' <body-file>` (REPO-028). It rebases
   the branch on `origin/main`, runs the worktree's `check`, pushes, and opens the pull
   request; it pushes nothing unless all of that passes. When it stops, fix the cause,
   commit, and run it again:
   - The rebase stopped: finish it in the worktree. Re-lock `mise.lock` if it conflicted
     there.
   - `check` failed a `REPO-009` ID test on an ID the branch added: renumber the branch's ID
     to the next free one on `origin/main`, with every reference to it in the branch (spec,
     `decisions.md`, `Affects:` lines, skills, the title). Never renumber an ID that came
     from `main` (REPO-025).

   After a later commit, `worktree submit DEV-N` updates the open pull request; give the
   title and body file again only to change them.
6. Set the issue to In Review (AGENT-010), and give the user the pull request's URL, the
   last line `submit` prints.
7. After the user merges it: the deploy and cleanup are steps of the `dotfiles-worktree`
   skill (pull in `$HOME`, `check`, `worktree finish`). This session runs in the workspace
   that `finish` closes, so they run from `$HOME`, not from here.
