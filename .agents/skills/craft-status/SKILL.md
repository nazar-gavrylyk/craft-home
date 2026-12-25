---
name: craft-status
description: Show all tasks with branch, PR and next-step state, and offer cleanup; use anytime, at session start, or when the user wants to resume work.
---

# craft-status

1. List `<craft-home>/work/*/TASK.md`; if none, say so and suggest `craft-lookup`.
2. For each, read only the frontmatter, `## Done` and `## Next`.
3. For each path in `worktrees:` (fallback `<craft-home>/work/<task>/<repo>` if missing or empty) run `git -C "<path>" status -sb` (branch, ahead/behind, dirty).
4. For each URL in `prs:` (it must match the `<url>` pattern, `<craft-home>/docs/workflow.md`, Values in commands) run `gh pr view "<url>" --json state,reviewDecision,statusCheckRollup,reviews,comments` and summarize. For an open PR (`state` `OPEN`), point to `craft-review` (which reads the unresolved threads) if checks fail, if `reviewDecision` is `CHANGES_REQUESTED`, or if reviews or comments by others, excluding the user's own login (`gh api user --jq .login`), are not yet in `## Done` or listed in `## Next` as deferred or declined. Inline review comments are not in this output, so their state is unknown until `craft-review` reads them.
5. Print one compact table: task, status, repos, PR state, next.
6. For tasks whose PRs are merged or closed, offer cleanup per `<craft-home>/docs/workflow.md` §5 only for worktrees under `<craft-home>/work/`; for others say the tool that created them manages them. Run it only after confirmation. Also offer the gc command from `<craft-home>/docs/workflow.md`, Build cache (bare `mbx gc` would use the wrong cache), which collects build data of worktrees that no longer exist, including ones another tool removed, and to delete the old caches listed there under Old caches. Run each only after confirmation.
7. Let the user pick a task to continue; then read that TASK.md fully.
