---
name: craft-status
description: Show all tasks with branch, PR and next-step state, and offer cleanup; use anytime, at session start, or when the user wants to resume work.
---

# craft-status

1. List `<craft-home>/work/*/TASK.md`; if none, say so and suggest `craft-lookup`.
2. For each, read only the frontmatter and `## Next`.
3. For each path in `worktrees:` (fallback `<craft-home>/work/<task>/<repo>` if missing or empty) run `git -C <path> status -sb` (branch, ahead/behind, dirty).
4. For each URL in `prs:` run `gh pr view <url> --json state,reviewDecision,statusCheckRollup,reviews,comments` and summarize; if checks fail, or others left reviews or comments not yet handled (per TASK.md `## Done`), point to `craft-review`, which reads the unresolved threads.
5. Print one compact table: task, status, repos, PR state, next.
6. For tasks whose PRs are merged or closed, offer cleanup per `<craft-home>/docs/workflow.md` §5 only for worktrees under `<craft-home>/work/`; for others say the tool that created them manages them. Run it only after confirmation. If `<craft-home>/.cache/target/` exists, it is the old build cache, no longer used: offer `rm -rf "<craft-home>/.cache/target"` (only after confirmation). Also offer `cargo wtcache prune` (run from `<craft-home>`), which deletes build data of worktrees that no longer exist, including ones another tool removed; warn that for an app with no worktree left it also deletes the shared dependencies, so the next task on it rebuilds them once.
7. Let the user pick a task to continue; then read that TASK.md fully.
