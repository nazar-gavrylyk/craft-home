---
name: craft-onboard
description: First-time setup of craft-home (tools, reference repo, first app fork and clone); use when the user is new or says "get started" or "set up".
---

# craft-onboard

1. Check the location. If the path of this folder contains `OneDrive`, `Mobile Documents` (iCloud), `Dropbox` or `Google Drive`, ask the user to pick another folder and stop before any clone: sync clients upload and lock the build cache and git files. Then read the recorded folder: `cat ~/.config/craft-home/root 2>/dev/null || true`. If it names a different folder than this one, ask before overwriting, naming both: "The recorded craft-home folder is `<old>`. Use `<this folder>` instead?" Only an explicit yes goes on; on no, leave the file as it is and stop. Then record `<craft-home>` and copy the skills: run `sh <absolute path of the folder holding this AGENTS.md>/scripts/sync-skills.sh --record-root`. It writes `~/.config/craft-home/root` (the main checkout, also from a worktree of craft-home) and the skill copies. Check that the recorded folder contains `AGENTS.md`. No confirmation needed when the file is missing or already names this folder.
2. Ask "What's your software engineering experience?" with exactly two options: "New to coding or junior" (`mode: guided`) and "Experienced engineer" (`mode: experienced`). Write the mode into `<craft-home>/AGENTS.local.md`, never anywhere else. If the file exists, change only its `mode:` line (add it if missing) and keep every other line: personal overrides stay.
3. Everyone: a short intro from `<craft-home>/docs/artcraft.md`: what craft-home is (an agentic workflow: you do the work, the user steers), what ArtCraft and the Craft apps are, where the rules live (craft-contrib), and the Discord link. Experienced: 3-4 lines. Guided: a few more, in plain words.
4. Check `git --version` (2.31 or newer: the scripts use `rev-parse --path-format`), `gh --version`, `gh auth status`, `git config user.name`, `git config user.email`.
5. For anything missing, say what and offer the route below; the user installs or signs in, and you continue after they confirm. Never run install scripts piped from the internet (`curl ... | sh` or similar), and never install from a source other than these pages.

| Missing | Route |
| --- | --- |
| git, or older than 2.31 | Install from https://git-scm.com/downloads (Windows: Git for Windows, its Git Bash runs the scripts) |
| gh not installed | Install from https://cli.github.com |
| gh not signed in | Ask the user to run `gh auth login` in their own terminal (it shows a browser code), then continue. When asked "Authenticate Git with your GitHub credentials?", answer yes. |
| Rust (`cargo`) | Install from https://rustup.rs |

6. If `<craft-home>/repos/craft-contrib` exists (onboarding run again), refresh it as in `craft-lookup` step 4 instead. Otherwise clone the standards read-only (no fork, remote named `upstream`, no `origin`): `gh repo clone storytold/craft-contrib <craft-home>/repos/craft-contrib -- -o upstream`.
7. Ask which app. Guided: show the apps from `<craft-home>/docs/apps.md`. Experienced: just ask, no list.
8. If `<craft-home>/repos/<repo>` already exists (onboarding run again), don't fork or clone: check its remotes and parent as in `<craft-home>/docs/workflow.md` §1 (stop if wrong), then run the rest of that block from `git fetch upstream`. Otherwise look for the user's existing fork and use it; fork only if none exists, after confirmation (workflow §1 covers a name already taken). Then clone and run every command in the `<craft-home>/docs/workflow.md` §1 block, including the ones that make `main` track `upstream/main`.
9. Push check, once the clone exists: `GIT_TERMINAL_PROMPT=0 git -C <craft-home>/repos/<repo> push --dry-run origin main`. It sends nothing; a "rejected" line still proves access. If it asks for a username or fails with an authentication error, offer `gh auth setup-git` (git then uses your `gh` sign-in for github.com; it changes git's global config, so only after the user agrees), then run the check again. Still failing: ask the user to run `gh auth login` in their own terminal and answer yes to "Authenticate Git with your GitHub credentials", then run the check again. Don't start a task until it passes.
10. Check the app's toolchain from its README/AGENTS.md (e.g. `cargo --version` for Rust, and any system libraries it lists); for anything missing, give the route from step 5. For Rust: check `mbx --version`; if missing, offer `cargo install mbx --locked` from `<craft-home>`, which needs Rust 1.91 or newer (older: offer `rustup update`) (`<craft-home>/docs/workflow.md`, Build cache). Don't pass on the app's build or CI commands: tasks build and check through `<craft-home>/scripts/cargo.sh` in their worktree (AGENTS.md rule 7).
11. Summary: one line per check (tools, `gh` sign-in, git push access from step 9, craft-home folder, app clone), with what is still missing.
12. Guided only: offer more `AGENTS.local.md` overrides (e.g. "I open PRs myself"), and tell the user: next, describe what you want to work on (runs `craft-lookup`).
