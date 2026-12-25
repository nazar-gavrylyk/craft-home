# Shared code: check before writing logic

Before writing new logic in an app, check whether it exists elsewhere or belongs in `storytold/craft-libs` (shared Rust crates).

## Rule

RFC-0010: https://github.com/storytold/craft-contrib/blob/main/rfcs/0010-shared-infrastructure-admission.md (read it; not copied here)

- Default: a crate goes into craft-libs when at least two independent Craft apps need it. Single-app code stays in the app.
- Exception: a single consumer is allowed only for foundational capabilities (security boundaries, auth contracts, interop primitives, common platform contracts), with written justification and approval from a maintainer other than the proposer.
- craft-libs crates never depend on app crates. Domain workflows, styling, strings and command dispatchers stay in apps. Every crate needs a named maintainer.

## Search before writing

```sh
gh search code --repo storytold/craft-libs "<term>"        # first
gh search code --owner storytold --language rust "<term>"  # then all apps
gh search code --owner storytold --filename Cargo.toml "<crate>"   # who depends on what
```

- Useful flags: `--repo`, `--owner`, `--language`, `--filename`, `--extension`, `--match file|path`, `-L "<n>"` (default 30), `--json path,repository,url`.
- `gh` uses the legacy code search: no regex, results can differ from github.com, and very recent code may be missing. Also read `<craft-home>/repos/craft-libs` or the crate's README when a hit looks close.
- Try several terms (type names, function names, domain words), each only letters, digits, spaces and `_.-`.

## Decide

| Finding | Action |
| --- | --- |
| Exists in craft-libs | Use it. |
| Same logic in another app | Propose moving it to craft-libs (needs two consumers). |
| Only in this app | Keep it local (RFC-0010). |

## Never move code silently

Present the options to the user, wait for the decision, then record it in `<craft-home>/work/<task>/TASK.md` under `## Decisions` (what, why, RFC-0010 basis).

## Cross-repo order

- One task folder, one worktree per repo: `<craft-home>/work/<task>/craft-libs`, `<craft-home>/work/<task>/<app>`.
- craft-libs PR first, then the app PR(s) that use it. Each is its own PR; link them to each other.
- Add all repos to `repos:` and all PRs to `prs:` in TASK.md.
