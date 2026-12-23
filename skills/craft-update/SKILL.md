---
name: craft-update
description: Update craft-home itself from origin/main with the user's OK; use when update-check.sh announced an update and the user said yes, or the user asks to update craft-home.
---

# craft-update

1. Work in `<craft-home>` (AGENTS.md: the path in `~/.config/craft-home/root`). If `<craft-home>/scripts/update-check.sh` doesn't exist, stop: that is not craft-home. Run every git command below as `git -C <craft-home> ...`.
2. If `git branch --show-current` is not `main`, stop: say the checkout is on another branch and updates apply to `main` only. Run `git fetch -q origin main`. If `git rev-list --count HEAD..origin/main` is 0, say craft-home is up to date and stop.
3. Read `git log --format=%s HEAD..origin/main` and `git diff --stat HEAD...origin/main`. Summarize in simple words, no commit hashes: a few bullets grouped by what changes for the user. Then, in every mode, show the full diff (`git diff HEAD...origin/main -- . ':!README.md' ':!LICENSE' ':!docs/apps.md' ':!docs/shared.md'`; those four only as `--stat`), and name first any change to `.claude/`, `scripts/`, `skills/`, `AGENTS.md`, `CLAUDE.md` or a new top-level file (what runs automatically and how you behave). Ask once: "Apply this update?"
4. If yes: note `git rev-parse HEAD`, then `git pull --ff-only origin main`, then `sh <craft-home>/scripts/sync-skills.sh`. If the pull fails (local changes to tracked files, or a diverged branch), stop, explain what blocks it, and offer `<craft-home>/scripts/update-check.sh --decline` so it isn't announced again. Never stash, reset, or force without the user's explicit OK.
5. If `cargo --version` works: check cargo 1.91 or newer (older: offer `rustup update`), then offer `cargo install cargo-wtcache`, which installs or updates it to the latest release (`<craft-home>/docs/workflow.md`, Build cache). If `<craft-home>/.cache/target/` exists, say it is the old build cache, no longer used, and offer `rm -rf "<craft-home>/.cache/target"`; run it only after the user agrees.
6. Run `git diff --name-only <old HEAD> HEAD`. If any path is `AGENTS.md`, `CLAUDE.md`, or under `skills/` or `.claude/`, tell the user to reopen the agent session so the changes load. Otherwise say it is applied and no restart is needed.
7. If no at step 3: run `<craft-home>/scripts/update-check.sh --decline` from the main checkout so it is not announced again until newer changes arrive.
8. Experienced: terse, results only. Guided: a bit more explanation (see AGENTS.md Mode).
