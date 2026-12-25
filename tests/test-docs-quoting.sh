#!/bin/sh
# Every substituted placeholder (<craft-home>, <repo>, <branch>, ...) in a shell
# command in the docs must be double-quoted, so a path with spaces or a branch
# with shell characters stays one argument (issue #6).
#
# Scanned: lines of ```sh/bash/shell fences; lines of plain ``` fences and
# inline `spans` that look like a command (CMD below). Quote-aware: tracks ' and
# ", $( ) and ( ) (quoting restarts inside them), backslash escapes, and stops
# at an unquoted " #" comment. A <name> outside both kinds of quotes is a hit.
# Not hits: anything in single quotes (jq, GraphQL), and the allow-list in ok().
dir=$(cd "$(dirname "$0")" && pwd -P)
# shellcheck source=tests/lib.sh
. "$dir/lib.sh"
REPO=$(cd "$dir/.." && pwd -P)

# shellcheck disable=SC2016  # awk program, not shell
scan='
# A span or plain-fence line is a command when its first word is one of these
# (fmt/clippy: cargo subcommands in rule 7; -x: option fragments of a command).
# An inline span also needs a space: a lone `<craft-home>/scripts/x.sh` is a
# path named in prose. A command word must end at a blank: `shared: <date>`
# is a TASK.md field, not `sh`.
function is_cmd(s) {
  sub(/^[ \t]+/, "", s)
  return s ~ /^((git|gh|sh|rm|cargo|find|ls|cd|mkdir|chmod|test|\[|fmt|clippy)([ \t]|$)|-[-a-zA-Z]|[A-Z][A-Z0-9_]*=|<craft-home>\/scripts\/)/
}
# Allow-list: placeholders that stand for several words and so must stay unquoted.
function ok(t) { return t == "<args>" || t == "<files>" }
function hit(s, i, t,   a, f) {
  a = (i > 30) ? "..." substr(s, i - 27, 27) : substr(s, 1, i - 1)
  f = FILENAME; sub(/^\.\//, "", f)
  printf "%s:%d: %s in: %s%s%s\n", f, FNR, t, a, substr(s, i, 40), (length(s) > i + 39) ? "..." : ""
}
function check(s,   i, c, q, d, st, t) {
  sub(/^[ \t]+/, "", s); q = ""; d = 0
  for (i = 1; i <= length(s); i++) {
    c = substr(s, i, 1)
    if (q == "\047") { if (c == "\047") q = ""; continue }
    if (c == "\\") { i++; continue }
    if (c == "\"") { q = q == "" ? "\"" : ""; continue }
    if (c == "$" && substr(s, i + 1, 1) == "(") { st[++d] = q; q = ""; i++; continue }
    if (q != "") continue
    if (c == "\047") q = "\047"
    else if (c == "(") st[++d] = q
    else if (c == ")" && d > 0) q = st[d--]
    else if (c == "#" && (i == 1 || substr(s, i - 1, 1) ~ /[ \t]/)) return
    else if (match(substr(s, i), /^<[A-Za-z][A-Za-z0-9_ .-]*>/)) {
      t = substr(s, i, RLENGTH)
      if (!ok(t)) hit(s, i, t)
      i += RLENGTH - 1
    }
  }
}
FNR == 1 { fence = "" }
/^[ \t]*```/ {
  if (fence != "") { fence = ""; next }
  fence = $0; sub(/^[ \t]*```[ \t]*/, "", fence); sub(/[ \t].*/, "", fence)
  fence = (fence ~ /^(sh|bash|shell)$/) ? "sh" : (fence == "") ? "plain" : "other"
  next
}
fence == "sh" { check($0); next }
fence == "plain" { if (is_cmd($0)) check($0); next }
fence != "" { next }
{ n = split($0, p, "`"); for (j = 2; j < n; j += 2) if (p[j] ~ / / && is_cmd(p[j])) check(p[j]) }
'

# The scanner itself: flags unquoted placeholders, passes quoted ones.
T=$(mktemp -d)
trap 'rm -rf "$T"' EXIT
cat > "$T/bad.md" <<'EOF'
Run `git -C <craft-home>/repos/<repo> fetch` and `rm -r "<craft-home>"/work/<task>`.
`GIT_SSH_COMMAND="$(git -C <craft-home> config x)" git push`
```sh
gh pr create --head <user>:<branch>
```
`sh <x>/y.sh`
`sh <a b>/x.sh`
EOF
cat > "$T/good.md" <<'EOF'
Run `git -C "<craft-home>/repos/<repo>" fetch` and `gh pr create --head "<user>:<branch>"`.
`gh api x --jq '.[] | select(.name=="<repo>")'` and `<craft-home>/scripts/cargo.sh` in prose; `<repo>` too.
`git add <files> && "<craft-home>/scripts/cargo.sh" <args>`   `shared: <date>`   `cd "$(git -C "<worktree>" rev-parse)"`
```sh
git status   # <user> is fine in a comment
P2="a[\"']<b>"
```
```markdown
task: <topic>
```
```
**<repo>** <https://github.com/storytold/<repo>/pull/<n>>
```
EOF
eq "scanner flags unquoted placeholders" 8 "$(awk "$scan" "$T/bad.md" | wc -l | tr -d ' ')"
eq "scanner passes quoted placeholders" "" "$(awk "$scan" "$T/good.md")"

# The docs.
cd "$REPO" || exit 1
if ! hits=$(awk "$scan" ./*.md docs/*.md skills/*/SKILL.md); then
  bad "docs: the scan failed"
elif [ -z "$hits" ]; then
  ok "docs: every placeholder in a shell command is double-quoted"
else
  while IFS= read -r h; do bad "$h"; done <<EOF
$hits
EOF
fi

finish
