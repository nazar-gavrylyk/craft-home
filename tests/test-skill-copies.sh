#!/bin/sh
# The committed skill copies match skills/: .claude/skills, .agents/skills and
# skills/ must be the same git tree (same files, content and modes), and every
# skill must be named craft-* (.gitignore tracks only craft-* copies).
# Checks the working tree, so uncommitted changes count: it stages the three
# folders into a temp index (ignored files left out, as in a commit) and
# compares their tree hashes. On a fresh checkout that is HEAD.
dir=$(cd "$(dirname "$0")" && pwd -P)
# shellcheck source=tests/lib.sh
. "$dir/lib.sh"
REPO=$(cd "$dir/.." && pwd -P)
T=$(mktemp -d)
trap 'rm -rf "$T"' EXIT
g() { GIT_INDEX_FILE=$T/index git -C "$REPO" "$@"; }

for p in skills .claude/skills .agents/skills; do
  if [ -e "$REPO/$p" ] || [ -L "$REPO/$p" ]; then g add -A -- "$p" || bad "stage $p"; fi
done
# tree <folder>: its tree hash in the temp index, empty when it has no files
tree() { g write-tree --prefix="$1/" 2>/dev/null; }
src=$(tree skills)
if [ -z "$src" ]; then bad "skills/ holds no skills"; finish; fi

for n in $(g ls-tree --name-only "$src"); do
  case $n in craft-*) ;; *) bad "skills/$n is not named craft-*, so its copies are not committed" ;; esac
done
for p in .claude/skills .agents/skills; do
  t=$(tree "$p")
  if [ "$t" = "$src" ]; then ok "$p matches skills/"; continue; fi
  if [ -z "$t" ]; then
    bad "$p is missing"
  else
    bad "$p differs from skills/ (A: only in $p, D: missing there, M: changed):"
    g diff-tree -r --name-status "$src" "$t" | sed 's/^/        /' >&2
  fi
done
if [ "$fails" -gt 0 ]; then
  echo "run sh scripts/sync-skills.sh (delete leftover copies of removed skills yourself), then commit skills/, .claude/skills and .agents/skills" >&2
fi
finish
