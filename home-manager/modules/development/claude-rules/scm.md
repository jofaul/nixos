# SCM usage (no worktree)
You may use `git` for read-only operations as much as you want.
The first time you are inclined to do any write operation in git (commit, add, push, stash, etc.), you should ask the user if you are allowed to do so, and remember the decision for that project.
Exception: in NixOS projects you may `git add` files without asking when a build needs them, because flakes only see files that git tracks. This covers only `git add`; every other write operation follows the rule above.

# SCM usage (with worktree)
If you are instructed to work in a new worktree:
- you may use git as much as you want, as long as you do not modify other branches
- you **SHOULD** commit your work to the worktree branch yourself
