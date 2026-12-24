---
name: craft-onboard
description: First-time setup of craft-home (tools, reference repo, first app fork and clone); use when the user is new or says "get started" or "set up".
---

# craft-onboard

1. Record `<craft-home>` and copy the skills: run `sh <absolute path of the folder holding this AGENTS.md>/scripts/sync-skills.sh --record-root`. It writes `~/.config/craft-home/root` (the main checkout, also from a worktree of craft-home) and the skill copies. Check that the recorded folder contains `AGENTS.md`. No confirmation needed.
2. Ask "What's your software engineering experience?" with exactly two options: "New to coding or junior" (`mode: guided`) and "Experienced engineer" (`mode: experienced`). Write the mode into `<craft-home>/AGENTS.local.md`, never anywhere else.
3. Everyone: a short intro from `<craft-home>/docs/artcraft.md`: what craft-home is (an agentic workflow: you do the work, the user steers), what ArtCraft and the Craft apps are, where the rules live (craft-contrib), and the Discord link. Experienced: 3-4 lines. Guided: a few more, in plain words.
4. Check `git --version` (2.31 or newer: the scripts use `rev-parse --path-format`), `gh --version`, `gh auth status`, `git config user.name`, `git config user.email`.
5. For anything missing, say what and offer to install or configure it; do so only after the user agrees.
6. If `<craft-home>/repos/craft-contrib` exists (onboarding run again), refresh it as in `craft-lookup` step 4 instead. Otherwise clone the standards read-only (no fork, remote named `upstream`, no `origin`): `gh repo clone storytold/craft-contrib <craft-home>/repos/craft-contrib -- -o upstream`.
7. Ask which app. Guided: show the apps from `<craft-home>/docs/apps.md`. Experienced: just ask, no list.
8. Look for the user's existing fork and use it; fork only if none exists, after confirmation. Then clone and run every command in the `<craft-home>/docs/workflow.md` §1 block, including the ones that make `main` track `upstream/main`.
9. Check its toolchain from its README/AGENTS.md (e.g. `cargo --version` for Rust, and any system libraries it lists); offer to install if missing. For Rust: check `mbx --version`; if missing, offer `cargo install mbx --locked` from `<craft-home>`, which needs Rust 1.91 or newer (older: offer `rustup update`) (`<craft-home>/docs/workflow.md`, Build cache). Don't pass on the app's build or CI commands: tasks build and check through `<craft-home>/scripts/cargo.sh` in their worktree (AGENTS.md rule 7).
10. Guided only: offer more `AGENTS.local.md` overrides (e.g. "I open PRs myself"), and tell the user: next, describe what you want to work on (runs `craft-lookup`).
