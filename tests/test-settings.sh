#!/bin/sh
# Checks .claude/settings.json: valid JSON, the SessionStart update-check hook,
# ask rules for public or destructive writes and installs, deny rules for history
# rewrites, the gh token, git credentials and .env files, and no allow rule that
# could approve a write.
dir=$(cd "$(dirname "$0")" && pwd -P)
# shellcheck source=tests/lib.sh
. "$dir/lib.sh"
REPO=$(cd "$dir/.." && pwd -P)
S=$REPO/.claude/settings.json

if ! command -v jq >/dev/null 2>&1; then bad "jq is needed to read settings.json"; finish; fi
if ! jq -e . "$S" >/dev/null 2>&1; then bad "settings.json is valid JSON"; finish; fi
ok "settings.json is valid JSON"

# rules <list>: the rules of permissions.<list>, one per line, none when absent
rules() { jq -r --arg k "$1" '(.permissions[$k] // [])[]' "$S"; }
# need <list> <rule...>: each rule is in permissions.<list>, word for word
need() {
  list=$1; shift
  have=$(rules "$list")
  for r in "$@"; do
    if printf '%s\n' "$have" | grep -qxF -- "$r"; then ok "$list: $r"; else bad "$list: missing $r"; fi
  done
}

# The update check still runs at startup and resume.
# shellcheck disable=SC2016  # the command is literal text, expanded by Claude Code
hook='sh "$CLAUDE_PROJECT_DIR"/scripts/update-check.sh'
has_hook() {
  jq -e --arg c "$hook" 'any(.hooks.SessionStart[]?; .matcher == "startup|resume"
    and any(.hooks[]?; .type == "command" and .command == $c))' "$S" >/dev/null
}
check "SessionStart hook runs update-check.sh on startup|resume" has_hook

# The public and destructive commands the skills run, and installs, ask first.
# Ask rules beat matching allows, so they name write subcommands only: a broad
# `gh pr *` would prompt on every `gh pr view`. A mid-pattern * covers the
# `git -C <dir>` and `git -c k=v` forms.
need ask \
  'Bash(git push *)' 'Bash(git * push *)' 'Bash(git * push)' \
  'Bash(git worktree remove *)' 'Bash(git * worktree remove *)' \
  'Bash(git branch -D *)' 'Bash(git * branch -D *)' 'Bash(git clean *)' 'Bash(git * clean *)' \
  'Bash(git remote add *)' 'Bash(git * remote add *)' 'Bash(git remote set-url *)' 'Bash(git * remote set-url *)' \
  'Bash(rm -r *)' 'Bash(rm -rf *)' 'Bash(rm -fr *)' 'Bash(rm -R *)' 'Bash(rm -Rf *)' 'Bash(rm -fR *)' \
  'Bash(rm --recursive *)' 'Bash(rm * -r *)' 'Bash(rm * -rf *)' 'Bash(rm * -R *)' 'Bash(rm * --recursive *)'
for s in create new comment edit review merge close reopen ready update-branch revert lock unlock; do need ask "Bash(gh pr $s *)"; done
for s in create new comment edit close reopen develop transfer delete lock unlock pin unpin; do need ask "Bash(gh issue $s *)"; done
for s in fork create new delete edit sync rename archive unarchive; do need ask "Bash(gh repo $s *)"; done
need ask \
  'Bash(gh release *)' 'Bash(gh gist *)' 'Bash(gh label *)' 'Bash(gh workflow *)' \
  'Bash(gh secret *)' 'Bash(gh variable *)' 'Bash(gh alias *)' \
  'Bash(gh run rerun *)' 'Bash(gh run cancel *)' 'Bash(gh -R *)' 'Bash(gh --repo *)' \
  'Bash(gh api *-X*)' 'Bash(gh api *--method*)' 'Bash(gh api * -f*)' 'Bash(gh api * -F*)' \
  'Bash(gh api *--field*)' 'Bash(gh api *--raw-field*)' 'Bash(gh api *--input*)' 'Bash(gh api graphql*)' \
  'Bash(curl *)' 'Bash(wget *)' \
  'Bash(cargo install *)' 'Bash(cargo * install *)'

# Never allowed: rewriting remote history, printing the gh token or stored git
# credentials, reading .env files anywhere (// is an absolute path). `git push
# --delete` is not denied (cleanup runs it after the user confirms), and
# `--force *` does not match `--force-with-lease=...`.
need deny \
  'Bash(git push --force *)' 'Bash(git push -f *)' 'Bash(git push --mirror *)' \
  'Bash(git * push --force *)' 'Bash(git * push -f *)' 'Bash(git * push --mirror *)' \
  'Bash(gh auth token*)' 'Bash(gh auth status *-t*)' 'Read(//**/.env)' 'Read(//**/.env.*)' \
  'Bash(git credential*)' 'Bash(gh auth git-credential*)'

# No allow rule may approve a write. An ask rule wins over a matching allow, so
# this only guards against dangerous allows; none are required.
broad='^Bash(\((\*|gh|git)?( ?\*|:\*)?\))?$'
family='^Bash\((gh (pr|issue|api|repo|release|gist|label|workflow|secret|variable|alias|run|auth|-R|--repo)|git (push|-C|-c|remote|config|branch|clean|worktree)|rm|curl|wget)([ :)]|$)'
allow=$(rules allow)
before=$fails
while IFS= read -r r; do
  [ -n "$r" ] || continue
  case $r in
    'Bash(gh pr view *)' | 'Bash(gh pr checks *)' | 'Bash(gh pr diff *)' | 'Bash(gh pr list *)' | \
      'Bash(gh issue view *)' | 'Bash(gh issue list *)' | 'Bash(gh run view *)' | 'Bash(gh run list *)' | \
      'Bash(gh search *)' | 'Bash(gh repo view *)' | 'Bash(gh repo list *)') continue ;;
  esac
  if printf '%s\n' "$r" | grep -Eq -e "$broad" -e "$family"; then
    bad "allow: $r could approve a public or destructive command"
  fi
  case $r in
    Bash\(*\)) inner=${r#Bash(}; inner=${inner%)}
      case $inner in *'*'?*) bad "allow: $r has a * in mid-pattern" ;; esac ;;
  esac
done <<EOF
$allow
EOF
[ "$fails" -eq "$before" ] && ok "allow: no rule could approve a write"

finish
