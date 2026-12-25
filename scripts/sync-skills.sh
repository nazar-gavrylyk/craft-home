#!/bin/sh
# Copy each skill in skills/ into the folders agents load skills from:
# .claude/skills (Claude Code) and .agents/skills (Codex). Real copies, not
# symlinks, so it also works on Windows. The craft-* copies are committed, so
# a fresh clone has them before the first session. Edit skills/ only, run this,
# and commit all three folders (tests/test-skill-copies.sh checks they match).
# Other skills in those folders are left alone (and gitignored), except copies
# of skills this script synced before that craft-home has since removed.
# Runs at onboarding and after craft-update. Skips skills that are already up
# to date.
# --record-root (onboarding) also writes the main craft-home checkout to
# ~/.config/craft-home/root, where agents look it up (AGENTS.md). If that file
# already names another folder (or one that is gone), it writes nothing and
# exits 4; --record-root --replace overwrites it.
set -eu
root=$(cd "$(dirname "$0")/.." && pwd -P)
if [ "${1:-}" = --record-root ]; then
  main=$root
  # From a worktree of craft-home, record its main checkout.
  if c=$(git -C "$root" rev-parse --path-format=absolute --git-common-dir 2>/dev/null) &&
    [ -f "$(dirname "$c")/scripts/sync-skills.sh" ]; then main=$(cd "$(dirname "$c")" && pwd -P); fi
  case $main in *"
"*) echo "sync-skills: the craft-home path contains a newline; not recorded" >&2; exit 1 ;; esac
  # Windows: a C:/... path that PowerShell agents can use too.
  win() { if command -v cygpath >/dev/null 2>&1; then cygpath -m "$1"; else printf '%s\n' "$1"; fi; }
  main=$(win "$main")
  rec=$HOME/.config/craft-home/root
  old=$(cat "$rec" 2>/dev/null) || old=
  was=
  case $old in /* | ?:/*) if was=$(cd "$old" 2>/dev/null && pwd -P); then was=$(win "$was"); fi ;; esac
  if [ "$was" != "$main" ]; then
    if [ -n "$old" ] && [ "${2:-}" != --replace ]; then
      shown=$(printf '%s\n' "$old" | head -n 1 | tr -d '[:cntrl:]')
      echo "sync-skills: ~/.config/craft-home/root names $shown, not this checkout ($main)." >&2
      case $old in /* | ?:/*) [ -n "$was" ] || echo "That folder no longer exists." >&2 ;; esac
      echo "Nothing written. To record this checkout, run: sh \"$root/scripts/sync-skills.sh\" --record-root --replace" >&2
      exit 4
    fi
    mkdir -p "$HOME/.config/craft-home"
    # Write a temp file and move it over, so a reader never sees half a path.
    if ! { printf '%s\n' "$main" > "$rec.$$" && mv -f "$rec.$$" "$rec"; }; then rm -f "$rec.$$"; exit 1; fi
  fi
fi
mkdir -p "$root/.cache"
lock="$root/.cache/sync-skills.lock"
takeover="$root/.cache/sync-skills.lock.takeover"
names="$root/.cache/sync-skills.names"
release() {
  rm -rf "$tmp"
  # Remove the lock only if this run still owns it.
  if [ "$(cat "$lock/pid" 2>/dev/null)" = "$$" ]; then rm -rf "$lock"; fi
}
# The lock is stale when its run is gone: its PID is not alive, or it has no
# PID and is older than a minute (killed before writing it), or it is older
# than 10 minutes (the PID may belong to another process by now).
stale() {
  [ -d "$lock" ] || return 1
  [ -z "$(find "$lock" -maxdepth 0 -mmin +10 2>/dev/null)" ] || return 0
  p=$(cat "$lock/pid" 2>/dev/null) || p=
  if [ -z "$p" ]; then [ -n "$(find "$lock" -maxdepth 0 -mmin +1 2>/dev/null)" ]; return; fi
  if kill -0 "$p" 2>/dev/null; then return 1; fi
}
i=0
until mkdir "$lock" 2>/dev/null; do
  # Take over a stale lock only while holding the takeover lock, so a single
  # run removes it, after checking again. A takeover lock older than a minute
  # is left over from a killed run.
  if stale; then
    if [ -n "$(find "$takeover" -maxdepth 0 -mmin +1 2>/dev/null)" ]; then rm -rf "$takeover" || true; fi
    if mkdir "$takeover" 2>/dev/null; then
      if stale; then rm -rf "$lock" 2>/dev/null || true; fi
      rmdir "$takeover" 2>/dev/null || true
      if mkdir "$lock" 2>/dev/null; then break; fi
    fi
  fi
  # Another sync is running (maybe started before a pull): wait for it, then
  # sync again, so the copies match skills/ as it is now. Give up after 10 s.
  i=$((i + 1))
  [ "$i" -le 10 ] || { echo "sync-skills: another sync is still running; skill copies not refreshed, run this again" >&2; exit 3; }
  sleep 1
done
tmp="$root/.cache/skill.$$"
trap release EXIT
printf '%s\n' "$$" > "$lock/pid"
for d in "$root/.claude/skills" "$root/.agents/skills"; do
  # Older checkouts had these as symlinks to skills/ (or, on Windows, as small
  # text files): remove the link itself, never what it points to.
  if [ -L "$d" ] || [ -f "$d" ]; then rm -f "$d"; fi
  mkdir -p "$d"
  # Remove only the names this script synced last time (recorded in .cache/)
  # that craft-home no longer ships. A user's own skills are never listed.
  if [ -f "$names" ]; then
    while read -r n; do
      if [ -n "$n" ] && [ ! -d "$root/skills/$n" ] && [ -d "$d/$n" ]; then rm -rf "${d:?}/${n:?}"; fi
    done < "$names"
  fi
  for s in "$root"/skills/*/; do
    s=${s%/}
    n=${s##*/}
    diff -r "$s" "$d/$n" >/dev/null 2>&1 && continue
    rm -rf "$tmp"
    cp -R "$s" "$tmp"
    rm -rf "${d:?}/${n:?}"
    # Fail rather than nest the copy if another sync placed the folder meanwhile.
    if [ -e "$d/$n" ]; then echo "sync-skills: $d/$n appeared during the sync; not replacing it, run this again" >&2; exit 1; fi
    mv "$tmp" "$d/$n"
  done
done
for s in "$root"/skills/*/; do s=${s%/}; printf '%s\n' "${s##*/}"; done > "$names.tmp"
mv "$names.tmp" "$names"
