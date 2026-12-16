# A new or changed rule, decision or tracked file

Steps 1.3 and 1.4 of `dotfiles-change`.

3. A change in intended behavior: update the spec rule first, with the user's approval when an
   existing rule changes. A new rule only where the Format in `spec/README.md` allows one (a
   config value without a contract has none); it gets the next free ID of its Prefix. A reason goes to
   `~/.config/dotfiles/decisions.md`, linked `(→ D-NNN)`, only when its header's bar is met:
   a changed decision rewrites its own entry, a new one takes the next `D-NNN`, and one taken
   over whole becomes a tombstone (→ D-066). On a branch, count from its base; step 3.4 fixes
   clashes before the merge (REPO-025).

   A new or changed rule that can be checked mechanically gets its check as a bats test in
   `~/.config/dotfiles/tests/<spec>.bats`, tagged and named with its rule ID, as `spec/README.md`
   (Format), REPO-042, REPO-043 and D-071 say; a test that needs the live system calls
   `require_live`. A rule only the drift review can judge, such as what a skill says, gets no
   test. When a changed rule's tests no longer fit its wording, change them with it. Break the
   rule once on purpose and see the test fail.
4. A new tracked file must fall in a Scope (extend one, or add a spec file and its row in
   `spec/README.md`), be portable, and hold no secrets (REPO-003, REPO-004, REPO-005). If
   the allowlist `~/.config/dotfiles/gitignore` does not open its place yet, open it there:
   a whole folder only if nothing but the dotfiles writes to it, under a block comment
   (REPO-016, REPO-018).
