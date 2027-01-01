# craft-home

An agentic workflow for contributing to ArtCraft (https://github.com/storytold).

ArtCraft is an open source suite of creative desktop and web apps written in Rust (PhotoCraft, EffectCraft, WordCraft and others); see [docs/artcraft.md](docs/artcraft.md). craft-home is for anyone who wants to contribute to it with a coding agent, from first-time contributors to experienced engineers. Community: [Discord](https://discord.gg/artcraft).

> **Unofficial.** A personal community project, not made, maintained or endorsed by storytold or the ArtCraft team.

## Why use it

- Reuses the forks you already have.
- Checks for duplicate issues, PRs and existing claims before you start.
- One worktree per task with saved state, so you can switch tasks or continue in a new session.
- Shared Rust build cache ([mbx](https://github.com/jdx/mr-boxington)): builds, tests and clippy in a new task reuse the dependencies and the app's own crates already built, and tasks build in parallel.
- PRs drafted to the ArtCraft contribution standards, plus CI and review follow-up.
- Guided mode for newer developers, terse mode for experienced engineers.

## Requirements

- git 2.31 or newer
- GitHub CLI (`gh`), signed in
- Git must be able to push to GitHub too (onboarding checks this; `gh auth login` asks about it)
- A coding agent (see [Agents and tools](#agents-and-tools))
- Linux, macOS or Windows. On Windows, install Git for Windows: its Git Bash runs the scripts. Windows support is new and not yet tested; please report problems.
- The app's toolchain (Rust for most apps; cargo 1.91 or newer)
- [mbx](https://github.com/jdx/mr-boxington), for Rust apps
- Put craft-home outside synced folders (OneDrive, iCloud Drive, Dropbox, Google Drive, Box): their sync clients upload and lock the build cache and git files, and break builds and git.

The onboarding skill checks these for you and offers a way to install or sign in to what's missing.

## Get started

### Option 1: let your agent set it up

Paste this into your coding agent:

```text
Set up craft-home for me (https://github.com/nazar-gavrylyk/craft-home), a workspace for contributing to ArtCraft.
1. Ask where to put it (default: ~/craft-home). If its path (`pwd -P` of the folder or its nearest existing parent) contains, ignoring case, OneDrive, Mobile Documents, CloudStorage, Dropbox, Google Drive, GoogleDrive, My Drive or a Box or Box Sync folder, ask for another folder: sync clients break builds and git. On macOS, if it is under ~/Desktop or ~/Documents, ask whether iCloud syncs them (the path doesn't show it).
2. Clone it there. Use SSH (git@github.com:nazar-gavrylyk/craft-home.git) if `gh config get git_protocol` says ssh, otherwise HTTPS. If the folder exists, it is craft-home only if, in it, `git remote get-url --all origin` prints exactly `https://github.com/nazar-gavrylyk/craft-home`, `git@github.com:nazar-gavrylyk/craft-home` or `ssh://git@github.com/nazar-gavrylyk/craft-home` (with or without `.git`), `git branch --show-current` prints `main` and `git status --porcelain` prints nothing. Then don't clone: update it with its skills/craft-update/SKILL.md, with `<craft-home>` = this folder (it shows the changes and asks) and continue at step 3. Otherwise stop and ask me what to do. Never delete a folder.
3. Read its AGENTS.md, then follow skills/craft-onboard/SKILL.md step by step, working from the craft-home folder.
4. At the end, tell me to open my agent in the craft-home folder from now on, so its skills load.
```

### Option 2: clone it yourself

```sh
# SSH
git clone git@github.com:nazar-gavrylyk/craft-home.git
# or HTTPS
git clone https://github.com/nazar-gavrylyk/craft-home.git
```

Open your agent in that folder and ask it to "onboard me" (in Claude Code you can also run `/craft-onboard`). If you already forked Craft repos, onboarding reuses your forks.

## Skills

1. `craft-onboard`: one-time setup of your forks and local clones.
2. `craft-lookup`: before new work, checks for duplicates and existing claims, then creates the task.
3. `craft-start`: sets up the worktree and starts the work.
4. `craft-pr`: when the branch is ready, prepares the PR for your confirmation.
5. `craft-share`: when PRs are ready for review and their checks pass, writes the message for Discord #dev-testing.
6. `craft-review`: when a PR has CI results or review comments, reports them; you pick what to fix or reply to.
7. `craft-status`: lists your tasks and their state, any time.
8. `craft-update`: updates craft-home itself from `origin/main`, after summarizing the changes for you.

## Agents and tools

- Works with any coding agent that reads `AGENTS.md`. Skills load automatically in Claude Code (`.claude/skills`) and Codex (`.agents/skills`); in other agents, ask it to follow `skills/<name>/SKILL.md`.
- Skills live in `skills/`. `.claude/skills` and `.agents/skills` hold copies made by `scripts/sync-skills.sh` (no symlinks, so Windows works too). The copies are committed, so skills load in the first session of a fresh clone or worktree; onboarding and each update refresh them. Your own skills in those folders are kept and stay gitignored, but don't name them `craft-*`: a skill craft-home ships replaces the folder with the same name.
- Changing craft-home's skills: the copies are generated and committed. Edit `skills/` only, run `sh scripts/sync-skills.sh`, and commit all three folders; `sh tests/test-skill-copies.sh` (also in CI) checks they match.
- Works inside tools that run agents in their own worktrees, such as T3 Code, Orca or herdr: the agent uses the tool's worktree and branch instead of creating its own, and never deletes a worktree it didn't create.
- Setting up such a tool: add your craft-home folder as the project and start sessions there, so the agent loads craft-home's rules and skills. If the tool gives each session its own worktree of craft-home, that's fine: tasks, clones and the build cache still go to your main craft-home folder. Such a worktree is a snapshot of craft-home, so updates reach it in the next new session (new worktree), not in the one already open.
- In Claude Code, `.claude/settings.json` asks before pushes, PRs, comments, `gh api` writes, recursive `rm`, `curl`, `wget` and `cargo install`, and blocks `git push --force`, `-f` and `--mirror`, `gh auth token`, `git credential` and `.env` reads. This is a partial backstop: it applies only when the session starts in the craft-home folder, and `sh -c` or `bash -c`, absolute paths, scripts and aliases, other force-push forms, and git or gh config aliases get past it. The real guard is the confirmation before every public action (`AGENTS.md` rule 1); other agents need their own approval config.
- To start a session in an app repo instead (so the tool makes worktrees of the app), begin with: "Use craft-home: read AGENTS.md in the folder named in ~/.config/craft-home/root." The agent then works in the tool's worktree.

## How it works

- Your forks are cloned into `repos/` and never edited, next to a read-only copy of craft-contrib (the contribution rules), refreshed before each new task and PR.
- Each task gets `work/<task>/` with its own git worktree(s) and a `TASK.md`, so any new session can pick up where the last one stopped.
- Nothing public (fork, comment, push, PR) happens without your confirmation.
- When craft-home has updates, the agent asks once at the start of a session, summarizes them, and updates only if you agree. Claude Code runs this check automatically (a session-start hook); other agents run it because `AGENTS.md` tells them to, so if yours skips it, ask it to "update craft-home".
- `AGENTS.local.md` (gitignored) holds your mode (`guided` or `experienced`, asked at onboarding) and personal overrides.
- `docs/local/` (gitignored) holds your own docs. List each one in `AGENTS.local.md` with when to read it, so agents load it only when needed.

## Feedback

Early MVP: bugs and rough edges are expected. Report them, or suggest ideas, in [GitHub issues](https://github.com/nazar-gavrylyk/craft-home/issues) or on the [ArtCraft Discord](https://discord.gg/artcraft).

## License

MIT, see [LICENSE](LICENSE).
