# Git Cheat Sheet

Day-to-day Git commands, grouped by task. Uses the modern `git switch` / `git restore` commands
(Git 2.23+) in place of the overloaded `git checkout`.

Related: [setting_up_git_ssh.md](setting_up_git_ssh.md), [setting_up_gh_https.md](setting_up_gh_https.md)

## Inspect

```bash
git status -sb                    # short status + branch/upstream info
git log --oneline --graph --decorate --all -20
git log -p -- path/to/file        # history of one file with diffs
git diff                          # unstaged changes
git diff --staged                 # staged changes (what will be committed)
git show <commit>                 # one commit
git blame -w path/to/file         # who changed each line (ignore whitespace)
```

## Branches

```bash
git branch -vv                    # local branches + upstream + ahead/behind
git switch -c feature/x           # create and switch
git switch main                   # switch
git branch -d feature/x           # delete (merged only)
git branch -D feature/x           # force delete
git push -u origin feature/x      # publish and set upstream
git push origin --delete feature/x
```

## Stage and commit

```bash
git add -p                        # stage hunks interactively
git restore --staged file         # unstage
git restore file                  # discard working-tree changes (destructive)
git commit -m "msg"
git commit --amend --no-edit      # add staged changes to the last commit (before pushing!)
```

## Sync

```bash
git fetch --prune                 # update remote-tracking branches
git pull --rebase                 # fetch + rebase local commits on top
git push
git push --force-with-lease       # safe force-push after a rebase (refuses if remote moved)
```

## Merge and rebase

```bash
git merge feature/x               # merge into the current branch
git rebase main                   # replay current branch onto main
git rebase --continue | --abort
git cherry-pick <commit>
```

## Undo

| Goal | Command |
| --- | --- |
| Undo last commit, keep changes staged | `git reset --soft HEAD~1` |
| Undo last commit, keep changes unstaged | `git reset HEAD~1` |
| Throw away last commit and changes | `git reset --hard HEAD~1` (destructive) |
| Undo a pushed commit safely | `git revert <commit>` |
| Recover "lost" commits | `git reflog` then `git switch -c rescue <sha>` |

## Stash

```bash
git stash push -m "wip"           # shelve changes
git stash list
git stash pop                     # re-apply and drop
git stash push -u                 # include untracked files
```

## Tags

```bash
git tag -a v1.2.0 -m "Release 1.2.0"
git push origin v1.2.0            # or: git push --tags
```

## Useful aliases

```bash
git config --global alias.st "status -sb"
git config --global alias.lg "log --oneline --graph --decorate --all"
git config --global alias.last "log -1 HEAD --stat"
```
