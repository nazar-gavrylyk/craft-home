# Workflow: forks, worktrees, branches

Paths are relative to `<craft-home>`, the path in `~/.config/craft-home/root` (AGENTS.md). `<type>` is one of: feat, fix, docs, refactor, test, chore.
Branch = `<type>/<task>`. Worktree = `<craft-home>/work/<task>/<repo>`. Confirm public actions with the user first (AGENTS.md rule 1).

## 1. Fork and clone

Most users already have forks. Always look for one before forking; it may have a different name.

```sh
gh api user --jq .login                          # <user>
gh repo list <user> --fork --limit 1000 --json name,parent \
  --jq '.[] | select(.parent.owner.login=="storytold" and .parent.name=="<repo>") | .name'   # <fork>
```

- Found: use it. No new fork.
- Not found: confirm with the user (rule 1), then `gh repo fork storytold/<repo> --clone=false`; `<fork>` = `<repo>`.

```sh
gh repo clone <user>/<fork> <craft-home>/repos/<repo>
git -C <craft-home>/repos/<repo> remote -v                       # check: see below
git -C <craft-home>/repos/<repo> fetch upstream
git -C <craft-home>/repos/<repo> branch -u upstream/main main    # main tracks storytold, not the fork
git -C <craft-home>/repos/<repo> merge --ff-only upstream/main   # if it fails: see §2
```

- `gh repo clone` of a fork adds the parent as `upstream` (`gh repo clone --help`).
- Expected `remote -v`: `origin` = `<user>/<fork>`, `upstream` = `storytold/<repo>`.
- If `origin` points at `storytold/*`: stop and tell the user.
- `<craft-home>/repos/craft-contrib` is a read-only copy of the rules, cloned at onboarding with only an `upstream` remote. For a task that changes craft-contrib (e.g. an RFC), find or create the fork as above, then `git -C <craft-home>/repos/craft-contrib remote add origin <url>` (URL format in §6).
- A clone the user already has elsewhere is left alone: new worktrees always come from craft-home's own clone in `<craft-home>/repos/`. The exception is a worktree a tool already made from such a clone, which is adopted ("Worktrees made by another tool"). Branches are made from `upstream/main`, so an outdated fork is fine.

## 2. Start a task worktree

```sh
git -C <craft-home>/repos/<repo> fetch upstream
git -C <craft-home>/repos/<repo> merge --ff-only upstream/main
git -C <craft-home>/repos/<repo> worktree add --no-track ../../work/<task>/<repo> -b <type>/<task> upstream/main
```

- `-C` makes `<craft-home>/repos/<repo>` the cwd, so `../../work/...` resolves to `<craft-home>/work/...`. Parent dirs are created.
- The `merge --ff-only` keeps the clone's `main` = `upstream/main`, for tools that branch from `main`. The clone must be on `main` (`git -C <craft-home>/repos/<repo> branch --show-current`). If it isn't on `main`, or the merge isn't a fast-forward (the clone's `main` has its own commits), tell the user and go on with `worktree add`: the worktree is based on `upstream/main` anyway. Never reset it on your own.
- Base is `upstream/main`, never the fork's `main`. `--no-track` keeps the branch from tracking storytold; the first push (§3) sets tracking to `origin`.
- Several repos in one task: repeat per repo, same `<task>`.

## Build cache

- Never call `cargo` directly. From inside any worktree of the repo (under `<craft-home>/work/` or created by a harness elsewhere), run `<craft-home>/scripts/cargo.sh <args>` (e.g. `<craft-home>/scripts/cargo.sh test -p <crate>`). It runs cargo through [mbx](https://github.com/jdx/mr-boxington) and refuses to run outside a git repo, in the app's main clone or in craft-home.
- Install or upgrade mbx with `cargo install mbx --locked`, run from `<craft-home>` so an app's pinned toolchain isn't used (needs Rust 1.91 or newer); `mbx --version` shows whether it is installed. Don't run `mbx setup` or `mbx settings set`: the script configures mbx itself.
- Never add `.cargo/config.toml`, `.mbx.toml` or other files to the app repo for this.
- One content-addressed store serves every worktree: dependencies and the repo's own crates, build scripts and clippy results are reused across worktrees whenever their inputs match.
- Each worktree's `./target` becomes a symlink to a managed target in the cache (on Windows only with Developer Mode; otherwise a plain `target/`). mbx may add `/target` to the clone's shared `.git/info/exclude`; that is expected, don't revert it.
- Worktrees build in parallel.
- Cache: `<craft-home>/.cache/mbx`, limited by the total budget the script sets; mbx collects old data itself. Its files are read-only, so deleting it by hand (ask the user first) needs `chmod -R u+w "<craft-home>/.cache/mbx"` before `rm -rf "<craft-home>/.cache/mbx"`.
- Plain `cargo` (run by an editor or a harness) in a worktree can fail with `output file ... is not writeable`: on filesystems like ext4 mbx restores outputs as read-only hard links. Fix: remove the reported file, or run `<craft-home>/scripts/cargo.sh clean` (`mbx clean`) in that worktree. `MBX_RESTORE_HARDLINK=false` avoids it for later restores, at the cost of copying every restored output.
- Cleanup (§5) runs `mbx clean`, which removes the worktree's managed target, link and learned incremental state; the shared store stays. `mbx gc` collects the targets of worktrees that no longer exist, including ones removed by another tool: run `<craft-home>/scripts/cargo.sh gc` from any app worktree, or elsewhere `MBX_CACHE_DIR="<craft-home>/.cache/mbx" MBX_GC_MAX_TOTAL_SIZE=30GiB mbx gc`. `craft-status` offers it.
- Old caches, unused since the switch to mbx: `<craft-home>/.cache/target` (before cargo-wtcache) and cargo-wtcache's data folder (`$CARGO_WTCACHE_DIR` if set, else `~/.cache/cargo-wtcache` on Linux, `~/Library/Caches/cargo-wtcache` on macOS, `$LOCALAPPDATA/cargo-wtcache` in Git Bash on Windows). Check each with `[ -d "<path>" ]`; offer to delete those that exist with `rm -rf "<path>"`, and `cargo uninstall cargo-wtcache` if `cargo install --list` shows it; run them only after the user agrees.

## Worktrees made by another tool

Tools (harnesses) create worktrees anywhere, on their own branch names. Detect where you are:

```sh
git rev-parse --show-toplevel
git rev-parse --path-format=absolute --git-dir --git-common-dir   # equal = main clone
git remote get-url upstream
```

| Situation | Do |
| --- | --- |
| Not inside an app repo: not a git repo, or no `upstream` remote, e.g. the craft-home root (there `git remote get-url upstream` failing is expected) | Create our worktree per §2 |
| Inside the main clone `<craft-home>/repos/<repo>` (git-dir == common-dir) | Don't edit it; create our worktree per §2 |
| Inside a linked worktree whose `upstream` is `storytold/<repo>`, anywhere on disk | Adopt it |

Adopt:
- `git remote -v`: `origin` = user's fork, `upstream` = storytold (AGENTS.md rule 2). Then `git fetch upstream`.
- No own commits (`git log upstream/main..HEAD` empty): `git merge --ff-only upstream/main`; if it fails, stop and tell the user.
- Own commits, no PR open: `git rebase upstream/main`; if the branch was already pushed, the next push needs `--force-with-lease` (confirm with the user, §4). PR open: `git merge upstream/main`.
- Keep the tool's branch name; renaming can break the tool. Add the absolute worktree path to TASK.md `worktrees:`.

State: TASK.md and notes always live in `<craft-home>/work/<task>/`, wherever the code is. Our worktree is `<craft-home>/work/<task>/<repo>`; a tool's worktree is listed by path.

Cleanup: never remove or move a worktree you didn't create (path outside `<craft-home>/work/`); tell the user the tool manages it.

## 3. Work and push

```sh
cd <worktree>                      # path from TASK.md worktrees:
git remote -v                      # origin must be the fork
git status --short                 # review every file first
git add <paths> && git commit -m "<message>"
git push -u origin "$(git branch --show-current)"   # our <type>/<task>, or the tool's branch
```

If `git branch --show-current` prints nothing (a tool's worktree on a detached HEAD), first `git switch -c <type>/<task>` and tell the user.

Add only files that belong to the change, by name. Never add `.env` or other secrets (AGENTS.md rule 6), logs, screenshots or scratch files; if a file looks unrelated, ask the user.

## 4. Update a branch

```sh
git -C <craft-home>/work/<task>/<repo> fetch upstream
git -C <craft-home>/work/<task>/<repo> rebase upstream/main   # no PR open yet
git -C <craft-home>/work/<task>/<repo> merge upstream/main    # PR open: never rebase or force-push
```

Before a rebase of an already pushed branch with no PR, push needs `--force-with-lease`; confirm with the user.

## 5. Cleanup (PR merged or closed; ask the user first)

```sh
(cd "<craft-home>/work/<task>/<repo>" && "<craft-home>/scripts/cargo.sh" clean) || true   # mbx clean, before `worktree remove`; keeps the shared store
git -C <craft-home>/repos/<repo> worktree remove ../../work/<task>/<repo>
git -C <craft-home>/repos/<repo> branch -D <type>/<task>   # -d fails after squash merges
rm -r <craft-home>/work/<task>                             # includes TASK.md and notes/
```

Only for worktrees under `<craft-home>/work/`; see "Worktrees made by another tool". The shared store stays in the cache, so the next task on that app reuses it (Build cache).

Run these in order and stop at the first failure: if `worktree remove` fails (dirty tree), tell the user and do not delete `<craft-home>/work/<task>`; never add `--force` without the user's OK. Optionally delete the remote branch: `git -C <craft-home>/repos/<repo> push origin --delete <type>/<task>` (confirm first).

## 6. Recovery

| Problem | Fix |
| --- | --- |
| Wrong `origin` | `git -C <craft-home>/repos/<repo> remote set-url origin <url>`, with `<url>` = `git@github.com:<user>/<fork>.git` if `gh config get git_protocol` is `ssh`, else `https://github.com/<user>/<fork>.git` |
| Missing `upstream` | `git -C <craft-home>/repos/<repo> remote add upstream https://github.com/storytold/<repo>.git` |
| Stale worktree (dir deleted by hand) | `git -C <craft-home>/repos/<repo> worktree prune`; list with `git -C <craft-home>/repos/<repo> worktree list` |
| Branch already exists | Reuse it: `git -C <craft-home>/repos/<repo> worktree add ../../work/<task>/<repo> <type>/<task>`. Check first that it is the same topic (`git log upstream/main..<type>/<task>`); otherwise pick a new task name. |
| Worktree path already registered | `git worktree list`. If it is this task's worktree, reuse it (craft-start step 3). Only `prune` entries whose folder is gone; never `worktree remove` one with work in it without the user's OK. |
