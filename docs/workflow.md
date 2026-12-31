# Workflow: forks, worktrees, branches

Paths are relative to `<craft-home>`, the path in `~/.config/craft-home/root` (AGENTS.md). `<type>` is one of: feat, fix, docs, refactor, test, chore.
Branch = `<type>/<task>`. Worktree = `<craft-home>/work/<task>/<repo>`. Confirm public actions with the user first (AGENTS.md rule 1).

## Values in commands

Every substituted value is double-quoted (AGENTS.md). A value from git, gh, TASK.md, issue or PR text or the user goes into a command only if it matches its pattern; otherwise stop and ask the user:

- `<branch>`, `<local>`: `^[A-Za-z0-9._][A-Za-z0-9._/-]*$` (no leading `-`).
- `<repo>`: `^[A-Za-z0-9_-][A-Za-z0-9._-]*$` (no leading `.`, so never `..`).
- `<n>`, `<N>`, `<id>`, `<run-id>`: digits only (gh reads a `-F` value starting with `@` as a file).
- `<sha>`, `<head>`, `<headRefOid>`, `<old>`: `^[0-9a-f]{40}$`.
- `<url>` of a PR: `^https://github\.com/storytold/[A-Za-z0-9._-]+/pull/[0-9]+$`.
- `<task>`: `^[a-z0-9][a-z0-9._-]*$`, with no `..`.
- File names from `git status` or a diff: only `[A-Za-z0-9._/ +-]` (`git status` shows a name with a space in quotes; use only the name inside them).
- `gh search` terms: only `[A-Za-z0-9 _.-]`.
- Anything else: no `$`, backtick, `"`, `\` or newline, and no leading `-`.

## 1. Fork and clone

Most users already have forks. Always look for one before forking; it may have a different name.

```sh
gh api user --jq .login                          # <user>
gh repo list "<user>" --fork --limit 1000 --json name,parent \
  --jq '.[] | select(.parent.owner.login=="storytold" and .parent.name=="<repo>") | .name'   # <fork>
```

- Found: use it. No new fork.
- Not found: check the name with `gh repo view "<user>/<repo>" --json isFork,parent`. A fork of `storytold/<repo>`: use it. Another repo: the name is taken; ask the user for another name (e.g. `<repo>-craft`) and check it the same way. The name is free only if this fails with `Could not resolve`; on any other error, stop. Then confirm with the user (rule 1), naming the fork, and run `gh repo fork "storytold/<repo>" --clone=false`, with `--fork-name "<name>"` for another name; `<fork>` = that name.
- A name from the user must match `^[A-Za-z0-9._-]{1,100}$`, must not start with `-` or `.` and must not end in `.git`. Quote it in every command.

```sh
gh repo clone "<user>/<fork>" "<craft-home>/repos/<repo>"
git -C "<craft-home>/repos/<repo>" remote get-url --all origin     # check: see below
git -C "<craft-home>/repos/<repo>" remote get-url --all upstream   # check: see below
git -C "<craft-home>/repos/<repo>" fetch upstream
git -C "<craft-home>/repos/<repo>" branch -u upstream/main main    # main tracks storytold, not the fork
git -C "<craft-home>/repos/<repo>" merge --ff-only upstream/main   # if it fails: see §2
```

- Before cloning, run the `gh repo view` of the fork check (§3) on `<user>/<fork>`; after any clone, new or reused, run the whole check on its `origin`. On any mismatch, stop: never clone, fetch, branch or push into it.
- `gh repo clone` of a fork adds the parent as `upstream` (`gh repo clone --help`).
- Expected: `origin` = `<user>/<fork>`, `upstream` = exactly `storytold/<repo>`, each one line in a URL form from §3. If an `https` URL contains `@`, stop and tell the user without showing it (it may hold a token).
- If `origin` points at `storytold/*`: stop and tell the user.
- `<craft-home>/repos/craft-contrib` is a read-only copy of the rules, cloned at onboarding with only an `upstream` remote. For a task that changes craft-contrib (e.g. an RFC), find or create the fork as above, then `git -C "<craft-home>/repos/craft-contrib" remote add origin "<url>"` (URL format in §6).
- A clone the user already has elsewhere is left alone: new worktrees always come from craft-home's own clone in `<craft-home>/repos/`. The exception is a worktree a tool already made from such a clone, which is adopted ("Worktrees made by another tool"). Branches are made from `upstream/main`, so an outdated fork is fine.

## 2. Start a task worktree

```sh
git -C "<craft-home>/repos/<repo>" fetch upstream &&
  { [ "$(git -C "<craft-home>/repos/<repo>" branch --show-current)" = main ] && git -C "<craft-home>/repos/<repo>" merge --ff-only upstream/main || echo "main not fast-forwarded"; } &&
  git -C "<craft-home>/repos/<repo>" worktree add --no-track -b "<type>/<task>" -- "../../work/<task>/<repo>" upstream/main
```

- `-C` makes `<craft-home>/repos/<repo>` the cwd, so `../../work/...` resolves to `<craft-home>/work/...`. Parent dirs are created.
- The `merge --ff-only` keeps the clone's `main` = `upstream/main`, for tools that branch from `main`; it runs only when the clone is on `main`. If it prints `main not fast-forwarded` (the clone isn't on `main`, or its `main` has its own commits), tell the user; `worktree add` still runs, since the worktree is based on `upstream/main` anyway. Never reset it on your own.
- Base is `upstream/main`, never the fork's `main`. `--no-track` keeps the branch from tracking storytold; the first push (§3) sets tracking to `origin`.
- Several repos in one task: repeat per repo, same `<task>`.

## Build cache

- Never call `cargo` directly. From inside any worktree of the repo (under `<craft-home>/work/` or created by a harness elsewhere), run `"<craft-home>/scripts/cargo.sh" <args>` (e.g. `"<craft-home>/scripts/cargo.sh" test -p "<crate>"`). It runs cargo through [mbx](https://github.com/jdx/mr-boxington) and refuses to run outside a git repo, in the app's main clone or in craft-home.
- Install or upgrade mbx with `cargo install mbx --locked`, run from `<craft-home>` so an app's pinned toolchain isn't used (needs Rust 1.91 or newer); `mbx --version` shows whether it is installed. Don't run `mbx setup` or `mbx settings set`: the script configures mbx itself.
- Never add `.cargo/config.toml`, `.mbx.toml` or other files to the app repo for this.
- One content-addressed store serves every worktree: dependencies and the repo's own crates, build scripts and clippy results are reused across worktrees whenever their inputs match.
- Each worktree's `./target` becomes a symlink to a managed target in the cache (on Windows only with Developer Mode; otherwise a plain `target/`). mbx may add `/target` to the clone's shared `.git/info/exclude`; that is expected, don't revert it.
- Worktrees build in parallel.
- As a delegated child agent in a harness thread, run long `cargo.sh` builds and tests in the foreground (timeout up to 10 min; repeat if needed): a background job dies when the child's turn ends.
- Cache: `<craft-home>/.cache/mbx`, limited by the total budget the script sets; mbx collects old data itself. Its files are read-only, so deleting it by hand (ask the user first) needs `chmod -R u+w "<craft-home>/.cache/mbx"` before `rm -rf "<craft-home>/.cache/mbx"`.
- Plain `cargo` (run by an editor or a harness) in a worktree can fail with `output file ... is not writeable`: on filesystems like ext4 mbx restores outputs as read-only hard links. Fix: remove the reported file, or run `"<craft-home>/scripts/cargo.sh" clean` (`mbx clean`) in that worktree. `MBX_RESTORE_HARDLINK=false` avoids it for later restores, at the cost of copying every restored output.
- Cleanup (§5) runs `mbx clean`, which removes the worktree's managed target, link and learned incremental state; the shared store stays. `mbx gc` collects the targets of worktrees that no longer exist, including ones removed by another tool: run `"<craft-home>/scripts/cargo.sh" gc` from any app worktree, or elsewhere `MBX_CACHE_DIR="<craft-home>/.cache/mbx" MBX_GC_MAX_TOTAL_SIZE=30GiB mbx gc`. `craft-status` offers it.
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
| Inside any other main clone (git-dir == common-dir), e.g. the user's own clone outside `repos/`, even with `upstream` = storytold | Don't edit it; create our worktree per §2 from craft-home's clone |
| Inside a linked worktree whose `upstream` is exactly `storytold/<repo>` (whole URL, as in craft-start step 3), anywhere on disk | Adopt it |

Adopt:
- `git remote get-url --all origin` and `upstream`: as expected in §1 (AGENTS.md rule 2). Then `git fetch upstream`.
- Check for an open PR first (§4; on a detached HEAD, switch to a branch per §3 first). If one is open, do not update the branch: tell the user it is behind `upstream/main`. Merge only when a reviewer or maintainer asks, or to resolve a conflict they asked to fix (`standards/app-agents.md` rule 37; commands in §4).
- No own commits (`git log upstream/main..HEAD` empty): `git merge --ff-only upstream/main`; if it fails, stop and tell the user.
- Own commits, no PR open: `git rebase upstream/main`; if the branch was already pushed, the next push needs `--force-with-lease` (confirm with the user, §4).
- Keep the tool's local branch name; renaming can break the tool. It is pushed to the fork as TASK.md `branch:` (§3). Add the absolute worktree path to TASK.md `worktrees:`.

State: TASK.md and notes always live in `<craft-home>/work/<task>/`, wherever the code is. Our worktree is `<craft-home>/work/<task>/<repo>`; a tool's worktree is listed by path.

Cleanup: never remove or move a worktree you didn't create (path outside `<craft-home>/work/`); tell the user the tool manages it.

## 3. Work and push

`<worktree>` is the path from TASK.md `worktrees:`. `<local>` = `git -C "<worktree>" branch --show-current` (our `<type>/<task>`, or the tool's branch), for local operations. If it prints nothing (a tool's worktree on a detached HEAD), first `git -C "<worktree>" switch -c "<type>/<task>"` and tell the user.

`<branch>` is the name on the fork, from TASK.md `branch:` (for our own worktree it equals `<local>`). If it is `none`, set it to `<type>/<task>` and record it. If there is no `branch:` line (older TASK.md), use `<local>` if it has the form `<type>/<task>`, otherwise ask the user for the name; record it. `<local>` and `<branch>` must both match the branch pattern (Values in commands).

Commit: review every file in `git -C "<worktree>" status --short` first. Add only files that belong to the change, by name; a name outside `[A-Za-z0-9._/ +-]` means stop and ask. Never add `.env` or other secrets (AGENTS.md rule 6), logs, screenshots or scratch files; if a file looks unrelated, ask the user. Write the message to `<craft-home>/work/<task>/notes/commit-msg.txt`, then (one `"<file>"` per file):

```sh
git -C "<worktree>" add -- "<file>" && git -C "<worktree>" commit -F "<craft-home>/work/<task>/notes/commit-msg.txt"
```

Push, a public action (AGENTS.md rule 1): record `git -C "<worktree>" rev-parse HEAD` as `<sha>`, run the fork check and the secret scan below (on any error, mismatch or hit, stop), show the user the literal push URL, `<local>`, `<branch>` (the name it is pushed as) and `<sha>`, and ask. Fix the remote (§6) only with the user's OK. After confirmation push exactly `<sha>`, with the literal `<local>` and `<branch>`:

```sh
[ "$(git -C "<worktree>" rev-parse HEAD)" = "<sha>" ] && git -C "<worktree>" push -u origin "<local>:<branch>" && [ "$(git -C "<worktree>" ls-remote "<push URL>" "refs/heads/<branch>" | cut -f1)" = "<sha>" ]
```

Fork check, before every push, in `<worktree>` (or the clone being checked, §1); on any error or mismatch, stop and do not push:
- `<user>` = `gh api user --jq .login`; if it errors or prints nothing, stop (never compare against an empty login).
- The push URL, `git -C "<worktree>" remote get-url --push --all origin` (it applies `pushurl` and `pushInsteadOf`), must be one line and exactly `https://github.com/<owner>/<name>`, `git@github.com:<owner>/<name>` or `ssh://git@github.com/<owner>/<name>`, with or without `.git`; `<owner>` and `<name>` must match the `<repo>` pattern.
- `gh repo view "<owner>/<name>" --json owner,parent --jq '"\(.owner.login) \(.parent.owner.login)/\(.parent.name)"'` (`<name>` without `.git`) must print `<user>` (case-insensitive) and `storytold/<repo>`.

Secret scan, over the commits after `<base>` (`upstream/main` for a PR, `origin/<branch>` for fix commits) and any extra `<files>` (absolute paths, each double-quoted), run as one block. It checks every commit, so a secret added and later removed is still caught (it would be pushed). It prints file names only; never show the matching lines. On any hit, stop and ask the user; check that each new or binary file belongs:

```sh
P1='BEGIN [A-Z ]*PRIVATE KEY|ghp_|gho_|github_pat_|AKIA[0-9A-Z]{16}|xox[bp]-|(^|[^a-z0-9])sk-[a-z0-9_-]{20,}'
P2="(^|[^a-z])(api_?key|secret|token|passw)[a-z_]*[\"']?[[:space:]]*[:=][[:space:]]*([\"'][^\"'[:space:]]{12,}|[a-z0-9_/+=-]{16,}([^a-z0-9_/+=.(<-]|\$))"
git -C "<worktree>" log --format= --name-only -i -E -G"$P1|$P2" "<base>..HEAD"   # an error (e.g. unknown <base>) means stop
grep -liE -e "$P1" -e "$P2" -- <files>                                 # only if there are extra <files>
git -C "<worktree>" diff --name-only --diff-filter=A "<base>...HEAD"   # new files
git -C "<worktree>" diff --numstat "<base>...HEAD" | grep '^-' || true # binary files
```

## 4. Update a branch

`<worktree>` is the path from TASK.md `worktrees:` (when adopting, the current worktree); `<local>` and `<branch>` are as in §3 (on a detached HEAD, switch to a branch first). Never run the check below with an empty `<branch>`. If `<local>` differs from `<branch>`, run it for each: an open PR under either name counts.

Before any rebase, merge or force-push of the task branch, check for an open PR live, not from TASK.md (`<user>` from §1):

```sh
gh pr list --repo "storytold/<repo>" --head "<branch>" --state open --limit 1000 --json number,url,headRepositoryOwner
```

`--head` takes the branch name alone; `<user>:<branch>` matches nothing. `--limit 1000`: the default 30 can hide the user's PR behind other forks' PRs from a branch of the same name. Don't add `--author`: it switches gh to the search API, which lags behind new PRs and prints `[]` for a wrong repo name. Show the result to the user. A hit whose `headRepositoryOwner.login` is `<user>` means a PR is open, whatever TASK.md `prs:` says (it may be empty: the PR was opened in the GitHub UI, or the TASK.md update was lost).

No PR open prints `[]` and exits 0. If the command fails (network, auth, rate limit), that is not "no PR open": stop, tell the user, and don't rebase, merge or force-push. Never add `|| true` to it: unlike other expected failures (AGENTS.md), this one must surface.

No PR open:

```sh
git -C "<worktree>" fetch upstream
git -C "<worktree>" rebase upstream/main
```

PR open: do not rebase, force-push or merge `upstream/main` into the branch. Tell the user it is behind main. Merge only when a reviewer or maintainer asks (`standards/app-agents.md` rule 37), or to resolve a conflict they asked to fix:

```sh
git -C "<worktree>" fetch upstream
git -C "<worktree>" merge upstream/main
```

Then push per §3 after the user confirms (AGENTS.md rule 1); never with `--force-with-lease`.

Before a rebase of an already pushed branch with no PR, push needs `--force-with-lease`; confirm with the user.

## 5. Cleanup (PR merged or closed; ask the user first)

Only our worktrees, under `<craft-home>/work/`, are removed. A path in `worktrees:` outside it was made by a tool ("Worktrees made by another tool"): never remove it or its branch, and it doesn't block deleting the task folder; tell the user the tool's worktree is left for the tool to clean up.

Check first, read-only. For each URL in TASK.md `prs:` (it must match the `<url>` pattern, Values in commands):

```sh
gh pr view "<url>" --json state,headRefOid --jq '.state + " " + .headRefOid'   # MERGED, CLOSED or OPEN; <head> = its last pushed commit
```

For each of our worktrees: every path in `worktrees:` under `<craft-home>/work/`, plus `<craft-home>/work/<task>/<repo>` for each repo in `repos:` if it exists (`worktrees:` may be missing or empty). `<repo>` = its last part, and must match the `<repo>` pattern; `<head>` = from that repo's newest PR in `prs:`, and must match the `<sha>` pattern (an empty one would hide unpushed commits).

```sh
git -C "<craft-home>/work/<task>/<repo>" status --short --ignored          # dirty unless empty or only `!!` lines
git -C "<craft-home>/work/<task>/<repo>" log --oneline "<head>..HEAD"        # unpushed commits
```

- `log` fails (`<head>` not present locally): `git -C "<craft-home>/repos/<repo>" fetch upstream "pull/<n>/head"` (`<n>` = the PR number, digits only) and retry. Still failing: tell the user the unpushed commits are unknown and treat them as unpushed.
- No PR for that repo: `<head>` = `git -C "<craft-home>/work/<task>/<repo>" fetch --prune origin && git -C "<craft-home>/work/<task>/<repo>" rev-parse --verify --quiet "refs/remotes/origin/<type>/<task>"`, or `git -C "<craft-home>/work/<task>/<repo>" rev-parse --verify --quiet "refs/remotes/upstream/main"` if that fails (never pushed).
- `!!` lines are ignored files (e.g. a local `.env`) that `worktree remove` deletes too: name them to the user. `target` is the build link, removed by `cargo.sh clean` below.

Show the user the status output, the unpushed commits, the PR states, and whether `<craft-home>/work/<task>` (TASK.md and `notes/`) will be deleted. Ask for confirmation.

- Dirty worktree: don't remove it, tell the user, keep the task folder. Never `--force` without the user's OK.
- Unpushed or unknown commits: stop and ask separately, listing them. Only then delete that branch.

Remove the worktree only for a repo whose PRs are all MERGED or CLOSED, or that has no PR; a repo with any OPEN PR keeps its worktree and branch (list it as the blocker in `## Next`). One repo at a time; stop at the first failure:

```sh
(cd "<craft-home>/work/<task>/<repo>" && "<craft-home>/scripts/cargo.sh" clean) || true   # mbx clean, before `worktree remove`; keeps the shared store
git -C "<craft-home>/repos/<repo>" worktree remove -- "<craft-home>/work/<task>/<repo>"
```

The shared store stays in the cache, so the next task on that app reuses it (Build cache). Then, per repo with no unpushed commits (or with the user's separate OK), delete the branch (`<type>/<task>` must match the branch pattern). Only after its worktree is removed:

```sh
git -C "<craft-home>/repos/<repo>" branch -D "<type>/<task>"   # -d fails after squash merges
```

Delete the task folder only if every PR in `prs:` is MERGED or CLOSED. The line itself checks that `<task>` is set and that nothing but `TASK.md` and `notes/` is left:

```sh
[ -n "<task>" ] && [ -z "$(ls -A "<craft-home>/work/<task>" | grep -vxE 'TASK\.md|notes')" ] && rm -r -- "<craft-home>/work/<task>"   # includes TASK.md and notes/
```

Otherwise keep the folder: remove the gone paths from `worktrees:` in TASK.md and write the blocker in `## Next`.

Optionally, for a MERGED or CLOSED PR only (deleting an open PR's branch closes it), delete the remote branch (`<branch>` = TASK.md `branch:`, §3): `git -C "<craft-home>/repos/<repo>" push origin --delete "<branch>"` (confirm first).

## 6. Recovery

| Problem | Fix |
| --- | --- |
| Wrong `origin` | `git -C "<craft-home>/repos/<repo>" remote set-url origin "<url>"`, with `<url>` = `git@github.com:<user>/<fork>.git` if `gh config get git_protocol` is `ssh`, else `https://github.com/<user>/<fork>.git` |
| Missing `upstream` | `git -C "<craft-home>/repos/<repo>" remote add upstream "https://github.com/storytold/<repo>.git"` |
| Stale worktree (dir deleted by hand) | `git -C "<craft-home>/repos/<repo>" worktree prune`; list with `git -C "<craft-home>/repos/<repo>" worktree list` |
| Branch already exists | Reuse it: `git -C "<craft-home>/repos/<repo>" worktree add -- "../../work/<task>/<repo>" "<type>/<task>"`. Check first that it is the same topic (`git -C "<craft-home>/repos/<repo>" log "upstream/main..<type>/<task>"`); otherwise pick a new task name. |
| Worktree path already registered | `git worktree list`. If it is this task's worktree, reuse it (craft-start step 3). Only `prune` entries whose folder is gone; never `worktree remove` one with work in it without the user's OK. |
