---
name: craft-share
description: Write the Discord #dev-testing message announcing PRs ready for review; use when PRs are open and ready, or the user asks to share or announce a PR.
---

# craft-share

1. Skip any task whose TASK.md says `private report pending` or that is a suspected vulnerability (AGENTS.md "Suspected vulnerabilities"). Pick the PRs: the one given as argument, else every URL in `prs:` of each `<craft-home>/work/*/TASK.md` with status `pr-open` that is not in its `shared-prs:` (if `shared-prs:` is missing: the PRs in `prs:` whose `createdAt` (UTC) is before the day after the `shared:` date, else none). Check each URL against the pattern in step 2, then with `gh pr view "<url>" --json url,state,isDraft,title,number,createdAt,headRefOid,closingIssuesReferences,statusCheckRollup`; if it fails, stop and show the error. Skip drafts and closed or merged PRs. Share a PR only if it has checks and every one completed with `SUCCESS`, `NEUTRAL` or `SKIPPED` (`conclusion`, or `state` for a status context). Also run `gh run list --repo "storytold/<repo>" --commit "<headRefOid>" -L 100 --json name,status,conclusion`. Skip it, naming it and why, if it has no checks, any run has conclusion `action_required` or status `waiting`, `requested`, `pending` or `queued` (CI awaits a maintainer's approval or is starting; a bot check such as CodeRabbit can pass meanwhile), any check is pending, or any other result (`FAILURE`, `CANCELLED`, `TIMED_OUT`, `ACTION_REQUIRED`, `STARTUP_FAILURE`, ...); point to `craft-review` for failures. Share a skipped PR only if the user explicitly asks.
2. For each PR take the link, the repo name and `<n>` from it, a few words on what it does, and the issue number if it fixes one. The link is `url` from step 1's `gh pr view`, never TASK.md text, and must match the PR `<url>` pattern (`<craft-home>/docs/workflow.md`, Values in commands); else skip the PR and say why. Write the words yourself (12 at most, plain user-facing terms, no jargon), using only letters, digits, spaces and `.,'()-`. The issue number is digits only. If the title had mention or link syntax (`@`, `<`, `[`, `](`, a URL), warn the user before the message.
3. Print one message in a code block for the user to paste into `#dev-testing` (you cannot post to Discord). Wrap each link in `<...>` so Discord shows no big preview. No greeting, no emojis, no filler. Per PR, with a blank line between PRs:
   ```
   **<repo>** · <https://github.com/storytold/<repo>/pull/<n>>
   <a few words> (#<issue>)
   ```
4. Once the user says it is posted, re-read each TASK.md and add each posted PR URL to `shared-prs:` in its frontmatter (if `shared-prs:` is missing, create it with the PRs that step 1 counted as shared); set `shared: <YYYY-MM-DD>` only when every PR in `prs:` is listed there. Change only its share fields (AGENTS.md rule 5). Guided: say what is left. Experienced: print the message only.
