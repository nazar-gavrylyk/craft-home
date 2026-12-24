---
name: craft-pr
description: Run checks, draft and open the pull request; use when the branch is ready and the user wants to submit it.
---

# craft-pr

1. Read `<craft-home>/work/<task>/TASK.md`.
2. In the worktree from TASK.md `worktrees:` (TASK.md and `notes/` are always under `<craft-home>/work/<task>/`) run only the scoped checks for the changed crates (AGENTS.md rule 7: `fmt`, `clippy -p`, `test -p` through `<craft-home>/scripts/cargo.sh`; never CI, even if the repo suggests it).
3. Report failures as they are and stop if any fail.
4. Refresh the standards as in `craft-lookup` step 4, then read `<craft-home>/repos/craft-contrib/standards/pull-requests.md` and the repo's `.github/pull_request_template.md` if it exists (test for it first, don't error); draft title and body following them.
5. Show the user: branch, commits, title, body, and the plan as future: "Will push `<branch>` to `origin` (`<user>/<fork>`) and open the PR on `storytold/<repo>`". Nothing public has happened yet; never claim it has. Ask once.
6. Only after confirmation, in one step: push per `<craft-home>/docs/workflow.md` §3, then `gh pr create --repo storytold/<repo> --head <user>:<branch> --title "<title>" --body-file <craft-home>/work/<task>/notes/pr-body.md` (save the body there first). If `AGENTS.local.md` says the user opens PRs themselves, push after confirmation and give `https://github.com/storytold/<repo>/compare/main...<user>:<branch>` plus the draft instead.
7. Report only what actually happened, verified (`git ls-remote origin <branch>`, the URL `gh pr create` printed).
8. In TASK.md: add the PR URL to `prs:`, set status `pr-open`, update `## Next`. Guided: suggest `craft-share` once the PR is open. Experienced: end with the PR link only.
