#!/bin/sh
# Smoke tests for scripts/sync-skills.sh.
dir=$(cd "$(dirname "$0")" && pwd -P)
# shellcheck source=tests/lib.sh
. "$dir/lib.sh"
REPO=$(cd "$dir/.." && pwd -P)
T=$(mktemp -d)
trap 'rm -rf "$T"' EXIT
HOME=$T/home; export HOME; mkdir -p "$HOME"

root=$T/craft-home
mkdir -p "$root/scripts"
cp "$REPO/scripts/sync-skills.sh" "$root/scripts/"
cp -R "$REPO/skills" "$root/skills"
run_sync() { sh "$root/scripts/sync-skills.sh" "$@"; }
skill=$root/skills/craft-lookup
copy=$root/.claude/skills/craft-lookup

run_sync >/dev/null 2>&1; rc=$?
eq "first run exits 0" 0 "$rc"
for s in "$root"/skills/*/; do
  n=$(basename "$s")
  check "claude copy of $n" same_tree "$s" "$root/.claude/skills/$n"
  check "agents copy of $n" same_tree "$s" "$root/.agents/skills/$n"
done

# Up-to-date copies are skipped, not rewritten.
touch -t 200001010000 "$copy/SKILL.md"
ref=$T/ref; : > "$ref"
run_sync >/dev/null 2>&1
# shellcheck disable=SC2016  # $1/$2 expand in the inner sh
check "second run leaves up-to-date copies alone" sh -c '[ -f "$1" ] && [ -z "$(find "$1" -newer "$2")" ]' _ "$copy/SKILL.md" "$ref"

# A changed or stale copy is replaced with the skills/ version.
echo stale > "$copy/SKILL.md"
run_sync >/dev/null 2>&1
check "stale copy is replaced" same_tree "$skill" "$copy"

# Skills the user added are kept; craft-* copies that no longer exist are removed.
mkdir -p "$root/.claude/skills/my-skill" "$root/.agents/skills/notes" "$root/.claude/skills/craft-removed"
echo mine > "$root/.claude/skills/my-skill/SKILL.md"
echo mine > "$root/.agents/skills/notes/NOTES.md"
echo old > "$root/.claude/skills/craft-removed/SKILL.md"
run_sync >/dev/null 2>&1
eq "user skill kept" mine "$(cat "$root/.claude/skills/my-skill/SKILL.md")"
eq "user note kept" mine "$(cat "$root/.agents/skills/notes/NOTES.md")"
check "removed craft-* copy deleted" [ ! -e "$root/.claude/skills/craft-removed" ]

# An old symlink is replaced by a folder; the link's target is not touched.
rm -rf "$root/.claude/skills"
ln -s "$root/skills" "$root/.claude/skills"
run_sync >/dev/null 2>&1
# shellcheck disable=SC2016  # $1 expands in the inner sh
check "old symlink replaced by a real folder" sh -c '[ -d "$1" ] && [ ! -L "$1" ]' _ "$root/.claude/skills"
check "symlink target untouched" [ -f "$skill/SKILL.md" ]
check "copies rebuilt after symlink" same_tree "$skill" "$copy"

# A lock left by a killed run (older than a minute) is taken over.
lock=$root/.cache/sync-skills.lock
mkdir -p "$lock"; touch -t 200001010000 "$lock"
run_sync >/dev/null 2>&1; rc=$?
eq "stale lock is taken over" 0 "$rc"
check "lock released after run" [ ! -e "$lock" ]

# A live lock makes the run give up after about 10 s, with exit 3.
mkdir "$lock"
out=$(run_sync 2>&1); rc=$?
eq "live lock: exit 3" 3 "$rc"
check "live lock: message" contains "$out" "another sync is still running"
rm -rf "$lock"

# --record-root writes the checkout path for agents.
run_sync --record-root >/dev/null 2>&1
eq "--record-root writes the checkout path" "$(cd "$root" && pwd -P)" "$(cat "$HOME/.config/craft-home/root")"

finish
