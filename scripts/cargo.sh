#!/bin/sh
# Run cargo through mbx with the shared build cache in <craft-home>/.cache/mbx.
# Works from any linked git worktree of a Craft app clone, wherever a harness
# created it. Refuses the main clone, so its target never enters the cache.
set -eu
root=$(cd "$(dirname "$0")/.." && pwd -P)
# From a worktree of craft-home itself, use the main checkout's cache.
if c=$(git -C "$root" rev-parse --path-format=absolute --git-common-dir 2>/dev/null) &&
  [ -f "$(dirname "$c")/scripts/cargo.sh" ]; then root=$(dirname "$c"); fi
where="cargo.sh: run inside a worktree of an app repo (not its main clone, not craft-home); now in $(pwd -P)"
git rev-parse --show-toplevel >/dev/null 2>&1 || { echo "$where" >&2; exit 2; }
gitdir=$(git rev-parse --path-format=absolute --git-dir)
common=$(git rev-parse --path-format=absolute --git-common-dir)
[ "$gitdir" != "$common" ] || { echo "$where" >&2; exit 2; }
[ ! -f "$(git rev-parse --show-toplevel)/scripts/sync-skills.sh" ] || { echo "$where" >&2; exit 2; }   # a worktree of craft-home
command -v mbx >/dev/null 2>&1 || { echo "cargo.sh: mbx not found; install it with: cargo install mbx --locked" >&2; exit 2; }
# Env only, so nothing is written to the user's global mbx config or the app's tracked files.
# cygpath exists only in Git Bash: it gives mbx.exe a C:/... path.
MBX_CACHE_DIR=$(cygpath -m "$root/.cache/mbx" 2>/dev/null || echo "$root/.cache/mbx")
# Default budgets scale with the disk (up to ~700 GiB); one total keeps the cache small.
MBX_GC_MAX_TOTAL_SIZE=30GiB
export MBX_CACHE_DIR MBX_GC_MAX_TOTAL_SIZE
exec mbx "$@"
