#!/bin/sh
# Tell the agent at session start whether craft-home has new commits on origin/main.
# Usage: scripts/update-check.sh [--force | --decline]
#   (none)     fetch at most once per 24h, print one line if an update is waiting
#   --force    ignore the 24h throttle and fetch now
#   --decline  remember the current origin/main so it is not announced again
# <craft-home> is the MAIN checkout: found from this script's location, and if
# that is a linked worktree, the main worktree. State: <craft-home>/.cache/update-check
# (lines checked=<unix time of last good fetch>, declined=<sha>, failing=<unix time
# fetches started failing, empty while they work>, warned=<unix time of last stale
# notice>). Silent when there is nothing to say; never fails (always exit 0, offline
# is fine). Blocks at most about 20 s: the fetch is stopped after 10 s by a watchdog
# (no `timeout` on macOS), and sync-skills waits up to 10 s on its lock first. Also
# refreshes this checkout's skill copies (scripts/sync-skills.sh).
sh "$(dirname "$0")/sync-skills.sh" >/dev/null 2>&1 ||
  echo "craft-home skill copies were not refreshed. Run sh \"$(cd "$(dirname "$0")" && pwd -P)/sync-skills.sh\"; if skills changed, ask the user to reopen the session."
root=$(cd "$(dirname "$0")/.." 2>/dev/null && pwd -P) || exit 0
gitdir=$(git -C "$root" rev-parse --path-format=absolute --git-dir 2>/dev/null) || exit 0
common=$(git -C "$root" rev-parse --path-format=absolute --git-common-dir 2>/dev/null) || exit 0
[ "$gitdir" = "$common" ] || root=$(cd "$(dirname "$common")" && pwd -P) || exit 0
# Agents find craft-home through ~/.config/craft-home/root (AGENTS.md). If it
# names another folder (moved, re-cloned, or a second copy) or a relative path,
# say so. The agent sees only its first line, without control characters.
rec=$(cat "$HOME/.config/craft-home/root" 2>/dev/null) || rec=
case $rec in /* | ?:/*) was=$(cd "$rec" 2>/dev/null && pwd -P) ;; *) was= ;; esac
if [ -n "$rec" ] && [ "$was" != "$root" ]; then
  echo "craft-home location mismatch: ~/.config/craft-home/root names $(printf '%s\n' "$rec" | head -n 1 | tr -d '[:cntrl:]'), but this session runs in $root. Before other work, ask the user which craft-home folder to use; to use this one, run sh \"$root/scripts/sync-skills.sh\" --record-root --replace."
fi
state="$root/.cache/update-check"
mkdir -p "$root/.cache" 2>/dev/null || exit 0
# Re-read the state file before every write: another session may have run
# --decline or a fetch while this one was waiting on the network.
load() {
  checked=$(sed -n 's/^checked=//p' "$state" 2>/dev/null)
  declined=$(sed -n 's/^declined=//p' "$state" 2>/dev/null)
  failing=$(sed -n 's/^failing=//p' "$state" 2>/dev/null)
  warned=$(sed -n 's/^warned=//p' "$state" 2>/dev/null)
  case "$checked" in ""|*[!0-9]*) checked=0 ;; esac
  case "$failing" in ""|*[!0-9]*) failing= ;; esac
  case "$warned" in ""|*[!0-9]*) warned=0 ;; esac
}
# Write a temp file and move it over the state, so a reader never sees half a file.
save() {
  { printf 'checked=%s\ndeclined=%s\nfailing=%s\nwarned=%s\n' "$checked" "$declined" "$failing" "$warned" > "$state.$$" &&
    mv -f "$state.$$" "$state"; } 2>/dev/null || rm -f "$state.$$" 2>/dev/null
}
load
head=$(git -C "$root" rev-parse -q --verify origin/main 2>/dev/null)

if [ "${1:-}" = "--decline" ]; then
  declined=$head
  save
  exit 0
fi

now=$(date +%s)
if [ "${1:-}" = "--force" ] || [ $((now - checked)) -ge 86400 ]; then
  # Only a successful fetch starts the next 24h wait; offline, retry next session.
  # Keep the user's own SSH command (key, agent), just make it non-interactive.
  ssh=${GIT_SSH_COMMAND:-$(git -C "$root" config core.sshCommand 2>/dev/null || echo ssh)}
  # Portable watchdog: stop the fetch after 10 s, wherever it stalls (connect,
  # TLS, or mid-transfer). http.lowSpeed* alone does not bound connect stalls.
  GIT_TERMINAL_PROMPT=0 GIT_SSH_COMMAND="$ssh -o BatchMode=yes -o ConnectTimeout=8" \
    git -C "$root" -c http.lowSpeedLimit=1000 -c http.lowSpeedTime=10 \
    fetch -q origin main </dev/null >/dev/null 2>&1 &
  f=$!
  # It polls each second, so it ends within a second of the fetch.
  ( i=0
    while kill -0 "$f" 2>/dev/null; do
      [ "$i" -ge 10 ] && { kill "$f"; break; }
      sleep 1; i=$((i + 1))
    done ) >/dev/null 2>&1 &
  if wait "$f" 2>/dev/null; then ok=1; else ok=; fi
  load
  if [ -n "$ok" ]; then
    checked=$now
    failing=
  else
    failing=${failing:-$now}
  fi
  save
  head=$(git -C "$root" rev-parse -q --verify origin/main 2>/dev/null)
fi

# Fetches failing for a week: say so, at most once a day, so the user learns
# why craft-home is stale. Clears itself when a fetch works again.
if [ -n "$failing" ] && [ $((now - failing)) -ge 604800 ] && [ $((now - warned)) -ge 86400 ]; then
  base=$checked
  [ "$base" -gt 0 ] || base=$failing
  d=$(date -d "@$base" +%Y-%m-%d 2>/dev/null || date -r "$base" +%Y-%m-%d 2>/dev/null)
  echo "craft-home could not check for updates since $d; run \`git -C \"$root\" fetch origin main\` to see why."
  load
  warned=$now
  save
fi

[ -n "$head" ] && [ "$head" != "$declined" ] || exit 0
# Updates apply to main only; another branch checked out means someone is
# working on craft-home itself.
[ "$(git -C "$root" branch --show-current 2>/dev/null)" = main ] || exit 0
n=$(git -C "$root" rev-list --count HEAD..origin/main 2>/dev/null)
case "$n" in ""|0|*[!0-9]*) exit 0 ;; esac
echo "craft-home update available: $n new commit(s). Ask the user once: \"craft-home has updates ($n new commit(s)). Update now?\" Yes -> run craft-update. No -> run sh \"$root/scripts/update-check.sh\" --decline."
exit 0
