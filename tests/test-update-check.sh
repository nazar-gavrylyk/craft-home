#!/bin/sh
# Smoke tests for scripts/update-check.sh: throttle, decline, offline states,
# the stale-fetch notice, the fetch time bound and a decline during a fetch.
# Uses a local bare repo as origin, so no network is needed.
dir=$(cd "$(dirname "$0")" && pwd -P)
# shellcheck source=tests/lib.sh
. "$dir/lib.sh"
REPO=$(cd "$dir/.." && pwd -P)
T=$(mktemp -d)
bg=; dog=
# kill_logged: stop the sleeps the stubs logged (only ones still running sleep,
# so a reused PID is never hit) and start a new log.
kill_logged() {
  if [ -f "$T/pids" ]; then
    while read -r p; do
      case $(ps -p "$p" -o comm= 2>/dev/null) in *sleep) kill "$p" 2>/dev/null ;; esac
    done < "$T/pids"
  fi
  : > "$T/pids"
}
# Stop a check still running in the background, and anything the stubs started.
trap '[ -n "$bg" ] && kill "$bg" 2>/dev/null; [ -n "$dog" ] && kill "$dog" 2>/dev/null; kill_logged; rm -rf "$T"' EXIT
HOME=$T/home; export HOME; mkdir -p "$HOME"

remote=$T/remote.git
seed=$T/seed
home=$T/craft-home
state=$home/.cache/update-check

gitc init -q --bare "$remote"
gitc init -q "$seed"
mkdir -p "$seed/scripts"
cp "$REPO/scripts/"*.sh "$seed/scripts/"
cp -R "$REPO/skills" "$seed/skills"
gitc -C "$seed" add -A
gitc -C "$seed" commit -q -m base
gitc -C "$seed" push -q "$remote" HEAD:main
gitc clone -q "$remote" "$home"

upd() { sh "$home/scripts/update-check.sh" "$@"; }
push_commit() {
  printf '%s\n' "$1" >> "$seed/NOTES.txt"
  gitc -C "$seed" add -A
  gitc -C "$seed" commit -q -m "change $1"
  gitc -C "$seed" push -q "$remote" HEAD:main
}
state_value() { sed -n "s/^$1=//p" "$state"; }
# put_state <file> <checked> <declined> <failing> <warned>
put_state() { printf 'checked=%s\ndeclined=%s\nfailing=%s\nwarned=%s\n' "$2" "$3" "$4" "$5" > "$1"; }
# state_ok <file>: exactly the four state lines, and no temp files beside it
state_ok() {
  [ "$(grep -c '^checked=[0-9]*$' "$1")" = 1 ] && [ "$(grep -c '^declined=' "$1")" = 1 ] &&
    [ "$(grep -c '^failing=[0-9]*$' "$1")" = 1 ] && [ "$(grep -c '^warned=[0-9]*$' "$1")" = 1 ] &&
    [ "$(wc -l < "$1" | tr -d ' ')" = 4 ] &&
    [ -z "$(find "$(dirname "$1")" -name '*update-check*' ! -name update-check)" ]
}
# shellcheck disable=SC2012  # ls -i is the portable way to read an inode
inode() { ls -i "$1" | awk '{print $1}'; }
ymd() { date -d "@$1" +%Y-%m-%d 2>/dev/null || date -r "$1" +%Y-%m-%d; }
offline() { mv "$remote" "$T/remote.off"; }
online() { mv "$T/remote.off" "$remote"; }

# First run fetches (never fetched before) and announces the waiting commit.
push_commit one
out=$(upd)
check "first run announces 1 new commit" contains "$out" "craft-home update available: 1 new commit(s)"
check "fetch time recorded" grep -q '^checked=[1-9]' "$state"

# Within 24 h: no fetch, so a newer remote commit is not seen yet.
push_commit two
out=$(upd)
check "throttle: no fetch within 24 h" contains "$out" "1 new commit(s)"

# --force ignores the throttle.
out=$(upd --force)
check "--force fetches now" contains "$out" "2 new commit(s)"

# --decline: the current origin/main is not announced again.
upd --decline
eq "decline records origin/main" "$(git -C "$home" rev-parse origin/main)" "$(state_value declined)"
out=$(upd --force)
eq "declined update is silent" "" "$out"

# A commit after the decline is announced again.
push_commit three
out=$(upd --force)
check "new commit after decline is announced" contains "$out" "3 new commit(s)"

# Offline: exit 0, and the fetch time is not moved.
before=$(state_value checked)
offline
upd --force >/dev/null 2>&1; rc=$?
online
eq "offline exits 0" 0 "$rc"
eq "offline keeps the old fetch time" "$before" "$(state_value checked)"

# A config that names another folder gets a mismatch notice.
mkdir -p "$HOME/.config/craft-home"
printf '%s\n' "$T/elsewhere" > "$HOME/.config/craft-home/root"
out=$(upd)
check "location mismatch reported" contains "$out" "location mismatch"
check "mismatch hint names --record-root --replace" contains "$out" "--record-root --replace"
# The recorded value reaches the agent: only its first line, no control characters.
esc=$(printf '\033')
printf '%s\n' "$T/else${esc}[31mwhere" "second line" > "$HOME/.config/craft-home/root"
out=$(upd)
check "mismatch shows the recorded first line" contains "$out" "$T/else[31mwhere"
check "mismatch strips control characters" not_contains "$out" "$esc"
check "mismatch drops later lines" not_contains "$out" "second line"
# A relative path is a mismatch, even when it resolves from the current folder.
printf '%s\n' craft-home > "$HOME/.config/craft-home/root"
out=$(cd "$T" && upd)
check "relative recorded path is a mismatch" contains "$out" "location mismatch"
printf '%s\n' "$(cd "$home" && pwd -P)" > "$HOME/.config/craft-home/root"
out=$(upd)
check "no mismatch when the config names this folder" not_contains "$out" "mismatch"

# Updates apply to main only: on another branch the check stays silent.
gitc -C "$home" checkout -q -b side
out=$(upd --force)
eq "silent off main" "" "$out"

gitc -C "$home" checkout -q main
now=$(date +%s)
day=86400
decl=$(git -C "$home" rev-parse origin/main)

# State writes are atomic: the file is replaced (new inode), never rewritten in
# place, and always holds all four lines with no temp files left beside it.
put_state "$state" "$((now - 100))" old "" 0
i1=$(inode "$state")
upd --decline
check "state file is replaced, not rewritten in place" [ "$(inode "$state")" != "$i1" ]
check "state after --decline: four lines, no temp files" state_ok "$state"
rm -f "$state"
upd --decline
check "state created by --decline: four lines" state_ok "$state"

# Stale-fetch notice: only after fetches have failed for 7 days, at most once a
# day, dated at the last good fetch (or when failures started, if none).
offline
put_state "$state" "$((now - 9 * day))" "$decl" "$((now - 8 * day))" 0
out=$(upd --force)
check "stale: notice after 8 days of failures, dated at the last good fetch" \
  contains "$out" "could not check for updates since $(ymd "$((now - 9 * day))")"
check "stale: warned= set" [ "$(state_value warned)" -ge "$now" ]
check "stale: state file complete" state_ok "$state"
out=$(upd --force)
check "stale: no second notice within 24 h" not_contains "$out" "could not check for updates"

put_state "$state" "$((now - 8 * day))" "$decl" "" 0
out=$(upd)
check "stale: no notice when failures only just started (last good fetch 8 days ago)" \
  not_contains "$out" "could not check for updates"
check "stale: failing= set by a failed fetch" [ "$(state_value failing)" -ge "$now" ]

put_state "$state" "$((now - 9 * day))" "$decl" "$((now - 6 * day))" 0
out=$(upd --force)
check "stale: no notice after 6 days of failures" not_contains "$out" "could not check for updates"

put_state "$state" 0 "$decl" "$((now - 8 * day))" 0
out=$(upd --force)
check "stale: never fetched, notice dated when failures started" \
  contains "$out" "could not check for updates since $(ymd "$((now - 8 * day))")"
online

put_state "$state" "$((now - 9 * day))" "$decl" "$((now - 8 * day))" 0
out=$(upd --force)
eq "a good fetch clears failing=" "" "$(state_value failing)"
check "no stale notice after a good fetch" not_contains "$out" "could not check for updates"
check "state after a good fetch: complete" state_ok "$state"

# Stubs for the timing cases: git delegates to the real git, but a fetch first
# sleeps for the seconds in $T/fetch-delay; sleep logs its PID so the tests can
# see whether anything the check started outlives it.
real_git=$(command -v git)
real_sleep=$(command -v sleep)
mkdir -p "$T/bin"
: > "$T/pids"
cat > "$T/bin/sleep" <<STUB
#!/bin/sh
echo "\$\$" >> "$T/pids"
exec "$real_sleep" "\$@"
STUB
cat > "$T/bin/git" <<STUB
#!/bin/sh
for a; do
  if [ "\$a" = fetch ]; then
    echo "\$\$" >> "$T/pids"
    sleep "\$(cat "$T/fetch-delay")" || exit 1
    break
  fi
done
exec "$real_git" "\$@"
STUB
chmod +x "$T/bin/sleep" "$T/bin/git"
# start_bg <seconds> <args...>: run the check with the stubs in the background;
# a watchdog kills it if it still runs after that many seconds.
start_bg() {
  lim=$1; shift
  rm -f "$T/timed-out"
  PATH=$T/bin:$PATH sh "$home/scripts/update-check.sh" "$@" > "$T/out" 2>&1 &
  bg=$!
  (
    n=0
    while [ "$n" -lt "$lim" ]; do
      sleep 1
      kill -0 "$bg" 2>/dev/null || exit 0
      n=$((n + 1))
    done
    kill "$bg" 2>/dev/null && : > "$T/timed-out"
  ) &
  dog=$!
}
# wait_bg: wait for start_bg's run. Sets rc, out, and timed_out=yes when killed.
wait_bg() {
  wait "$bg"; rc=$?
  wait "$dog"
  bg=; dog=
  out=$(cat "$T/out")
  if [ -e "$T/timed-out" ]; then timed_out=yes; else timed_out=no; fi
}
# strays_gone: every process the stubs logged has ended, within 3 s.
strays_gone() {
  n=0
  while :; do
    alive=
    while read -r p; do kill -0 "$p" 2>/dev/null && alive=yes; done < "$T/pids"
    [ -z "$alive" ] && return 0
    [ "$n" -ge 3 ] && return 1
    sleep 1
    n=$((n + 1))
  done
}

# A --decline made while a fetch is running is kept when the fetch ends.
push_commit four
old=$(git -C "$home" rev-parse origin/main)
put_state "$state" "$((now - 100))" "" "" 0
echo 3 > "$T/fetch-delay"
start_bg 15 --force
sleep 1
upd --decline
if kill -0 "$bg" 2>/dev/null; then during=yes; else during=no; fi
wait_bg
eq "concurrent decline: made while the fetch ran" yes "$during"
eq "concurrent decline: exit 0" 0 "$rc"
eq "concurrent decline: kept after the fetch" "$old" "$(state_value declined)"
check "concurrent decline: the fetch was recorded" [ "$(state_value checked)" -gt "$((now - 100))" ]
check "after a fetch: no stray process left" strays_gone
check "concurrent decline: state file complete" state_ok "$state"
kill_logged

# A hung fetch is stopped: the check ends in time, keeps checked=, sets failing=
# (git's own helpers may outlive a killed git briefly; not checked).
put_state "$state" "$((now - 100))" "$decl" "" 0
before=$(state_value checked)
echo 30 > "$T/fetch-delay"
t0=$(date +%s)
start_bg 15 --force
wait_bg
eq "hung fetch: finished within 15 s" no "$timed_out"
eq "hung fetch: exit 0" 0 "$rc"
eq "hung fetch: checked= unchanged" "$before" "$(state_value checked)"
check "hung fetch: failing= set" [ "$(state_value failing)" -ge "$t0" ]
check "hung fetch: state file complete" state_ok "$state"
kill_logged

# A craft-home folder whose path has a space: the check works, and the
# commands it suggests quote the folder.
sp="$T/craft home"
gitc clone -q "$remote" "$sp"
spr=$(cd "$sp" && pwd -P)
sstate=$spr/.cache/update-check
printf '%s\n' "$spr" > "$HOME/.config/craft-home/root"
mkdir -p "$spr/.cache"
put_state "$sstate" "$((now - 9 * day))" "" "$((now - 8 * day))" 0
offline
out=$(sh "$spr/scripts/update-check.sh" --force 2>&1); rc=$?
online
eq "space in path: offline run exits 0" 0 "$rc"
check "space in path: stale notice quotes the folder" contains "$out" "git -C \"$spr\" fetch origin main"
check "space in path: no skill copies made" [ ! -e "$spr/.claude/skills" ]
check "space in path: no .agents skill copies made" [ ! -e "$spr/.agents/skills" ]
check "space in path: no location mismatch" not_contains "$out" "mismatch"
check "space in path: state file complete" state_ok "$sstate"
push_commit five
out=$(sh "$spr/scripts/update-check.sh" --force 2>&1); rc=$?
eq "space in path: online run exits 0" 0 "$rc"
check "space in path: update announced" contains "$out" "craft-home update available: 1 new commit(s)"
check "space in path: decline command quotes the folder" \
  contains "$out" "sh \"$spr/scripts/update-check.sh\" --decline"
sh "$spr/scripts/update-check.sh" --decline
out=$(sh "$spr/scripts/update-check.sh" --force 2>&1)
eq "space in path: declined update is silent" "" "$out"

finish
