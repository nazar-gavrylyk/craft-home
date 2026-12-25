# Shared repos

Not apps. For any repo not listed, use `gh repo view "storytold/<name>"`. Read each repo's README and the listed files before changing it. Every repo has README.md unless noted; "Read first" lists the other key root files (most repos also have a `CLAUDE.md`, not listed). Lists can go out of date: check the repo itself.

## Libraries

| Repo | What it is | Read first |
| --- | --- | --- |
| craft-libs | Rust monorepo workspace of libraries (`crates/<name>`, named `craft-<name>`) used by the apps. Before writing new logic, see `docs/shared-code.md`. | AGENTS.md |
| craft-ai-integrations | AI layer for the Craft apps: connections, keys, providers, client, egui widgets (first draft) | AGENTS.md, CONTRIBUTING.md |
| craft-extensions | Shared themes, plug-ins and resources: package contract and on-disk store (provisional) | AGENTS.md |

## Data

| Repo | What it is | Read first |
| --- | --- | --- |
| craft-i18n | Shared translations (TSV catalogs) and the CI that checks them | AGENTS.md, ROADMAP.md |
| craft-fonts | Fonts for the Craft apps | AGENTS.md |
| craft-font-index | Index of the Google Fonts collection at a pinned commit | README only |
| craft-font-mirror | Records behind the Craft font mirror: upstream allowlist, family manifests, tombstones | README only |

## Tooling, CI, bots

| Repo | What it is | Read first |
| --- | --- | --- |
| craft-launcher | The Craft app launcher | AGENTS.md |
| craft-launcher-assets | Pictures the launcher downloads at run time (details-page screenshots) | AGENTS.md |
| craft-common-actions | Shared CI actions (Python) | AGENTS.md |
| craft-arc-runner | Minimal ARC runner image for Craft CI (Dockerfile) | README only |
| autocraft | AutoCraft PR triage bot (TypeScript) | AGENTS.md, CONTRIBUTING.md |
| craft-pr-review-tool | Tray app for working through open PRs on the Craft apps | CLAUDE.md |
| craft-repo-status-app | See the status of PRs, builds, etc. | CLAUDE.md |
| discord-github-ticket-relay | Discord support tickets filed as GitHub issues (TypeScript) | README only |
| font-preview-service | Service that renders font previews (C++) | README only |
| artcraft-services | ArtCraft backend, web frontend, etc. | AGENTS.md, ROADMAP.md |

## Rules and docs

| Repo | What it is | Read first |
| --- | --- | --- |
| craft-contrib | RFCs and standards; see `docs/artcraft.md` | AGENTS.md |
| craft-conventions | Coding practices, style guides, library choices | README only |
| craft-wiki | Docs site (craft.wiki), JavaScript/Astro | README only |
| craft-skills | Corpus of shared skills for agentic development of the Craft apps | AGENTS.md |
| .github | Default community files (PR template) | README only |

## Forked dependencies

storytold forks of upstream projects. Changes usually belong upstream or need maintainer guidance first; ask before touching.

| Repo | Parent |
| --- | --- |
| egui | emilk/egui |
| winit | rust-windowing/winit |
| wgpu | gfx-rs/wgpu |
| cpal | RustAudio/cpal |
| harfbuzz | harfbuzz/harfbuzz |
| acadrust | hakanaktt/acadrust (DXF/DWG crate) |

## Test data

- `anicraft-corpus`, `photocraft-corpus`, `effectcraft-corpus`: test data for those apps.
- `cadcraft-corpus`: test drawings for CADCraft.
- `materialcraft-assets`, `texturecraft-assets`: asset repos for those apps, empty so far.

## Out of scope

Legacy and unrelated repos (storyteller-*, fakeyou-*, Unreal plugins, mocap, etc.) are out of scope. `crafthub` is an empty placeholder.
