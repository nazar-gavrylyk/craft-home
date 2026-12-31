---
name: craft-start
description: Create the task worktree and begin the work; use after craft-lookup, when the user says to start or continue building a task.
---

# craft-start

1. Read `<craft-home>/work/<task>/TASK.md`; if missing, run `craft-lookup` first. If it says `private report pending`, or the work turns out to be a suspected vulnerability at any point, follow AGENTS.md "Suspected vulnerabilities". Then the claim gate, before any worktree or code is written (skip it for a `private report pending` task: it gets no claim): if `issue:` is not `none`, `claim:` is `none` and `## Decisions` has no `User confirmed on <date>: no claim needed`, stop, since `<craft-home>/repos/craft-contrib/standards/claims.md` asks for one. Ask the user to post the claim (craft-lookup step 8) or to confirm none is needed; if they confirm, record that entry in `## Decisions` (AGENTS.md rule 5). Do no coding until one of these holds.
2. Ensure `<craft-home>/repos/<repo>` exists (not needed when adopting a tool's worktree); else find the existing fork (or fork) and clone per `<craft-home>/docs/workflow.md` §1.
3. Continuing a task: reuse a path from TASK.md `worktrees:` only if all hold: `git -C "<path>" rev-parse` succeeds; `git -C "<path>" remote get-url upstream` is, as a whole string, exactly `https://github.com/storytold/<repo>`, `git@github.com:storytold/<repo>` or `ssh://git@github.com/storytold/<repo>`, each with or without a trailing `.git` (no substring match: `storytold/<repo>-corpus` is another repo); and `git -C "<path>" rev-parse --path-format=absolute --git-dir --git-common-dir` gives two different lines (a linked worktree, not a main clone). A worktree of another repo, or a main clone, is never this repo's: skip it and don't edit it. If one matches, use it and go to step 4; never create or remove it again. Otherwise detect where you are per `<craft-home>/docs/workflow.md` "Worktrees made by another tool" (outside craft-home, `<craft-home>` is in `~/.config/craft-home/root`). Inside a tool's linked worktree of the repo: adopt it per that section. Otherwise fast-forward `main` to `upstream/main` and create our worktree per §2. Either way add its absolute path to TASK.md `worktrees:`.
4. Read the repo's README, AGENTS.md, CONTRIBUTING.md, ROADMAP.md (whichever exist), each in full (not `head`, `wc` or a partial read). Name any conflict with `<craft-home>/AGENTS.md` rule 7 (e.g. a repo asking for `cargo xtask ci`) to the user; rule 7 wins.
5. In TASK.md (re-read first, edit only these fields; AGENTS.md rule 5): set status `in-progress`, add the repo to `repos:`, write the plan into `## Next`.
6. Do the work only in this repo's worktree from step 3, never in `<craft-home>/repos/` or another repo's worktree.
7. Update TASK.md after every step (AGENTS.md rule 5).
8. When the work is done: guided, tell the user next is `craft-pr`; experienced, go straight into `craft-pr`.
