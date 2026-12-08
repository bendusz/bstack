#!/usr/bin/env bash
# log.sh "<message>": append "YYYY-MM-DD HH:MM  <message>" to the main checkout's docs/log.md.
# log.sh "<message>" ops: the same line, to docs/ops/log.md, the operator's log.
# Rejects an empty, multi-line or over-150-character message. Never stages or commits.
# log.sh --check: write nothing and say whether this copy is the newest bstack installed.
# Claude Code keeps each plugin version in its own folder, <cache>/<x.y.z>/, and a session keeps
# the path it started with. When a newer version sits beside this one, every call says so on
# stderr and still writes its line; --check exits 4. A copy that is not under a version folder,
# such as a checkout of the repository, has nothing to compare.
set -euo pipefail
die() { printf 'log.sh: %s\n' "$1" >&2; exit 1; }

semver='^[0-9]+\.[0-9]+\.[0-9]+$'
later() { # later <a> <b>: a is a later x.y.z than b
  local a1 a2 a3 b1 b2 b3
  IFS=. read -r a1 a2 a3 <<< "$1"; IFS=. read -r b1 b2 b3 <<< "$2"
  if [ "$a1" -ne "$b1" ]; then [ "$a1" -gt "$b1" ]; return; fi
  if [ "$a2" -ne "$b2" ]; then [ "$a2" -gt "$b2" ]; return; fi
  [ "$a3" -gt "$b3" ]
}
self=$(cd "$(dirname "$0")/.." 2>/dev/null && pwd) || self=''
mine=${self##*/}; newest=''
if [[ $mine =~ $semver ]]; then
  newest=$mine
  for d in "${self%/*}"/*/; do
    v=${d%/}; v=${v##*/}
    [[ $v =~ $semver ]] && [ -f "$d/scripts/log.sh" ] || continue
    if later "$v" "$newest"; then newest=$v; fi
  done
fi
stale() { [ -n "$newest" ] && [ "$newest" != "$mine" ]; }
warn() { printf 'log.sh: bstack %s is installed and this session still runs %s. Tell the user, finish the step you are on, then carry on in a new thread: /bstack:resume in a project, /bstack:overseer in a home repo.\n' "$newest" "$mine" >&2; }
if [ "$#" -eq 1 ] && [ "$1" = --check ]; then
  if stale; then warn; exit 4; fi
  if [ -n "$newest" ]; then printf 'bstack %s, the newest installed\n' "$mine"
  else printf 'bstack: not run from a versioned install, nothing to compare\n'; fi
  exit 0
fi
[ "$#" -eq 1 ] || { [ "$#" -eq 2 ] && [ "$2" = ops ]; } \
  || die "expected the message, and after it at most the word ops (got $#)"
msg=$1
[ -n "$msg" ] || die "message is empty"
case $msg in *$'\n'*) die "message contains a newline" ;; esac

# Count characters, not bytes: use the first UTF-8 locale under which a 2-byte probe is one
# character. If none works, the inherited locale's count stands (bytes at worst, so stricter).
len=${#msg}
for loc in C.UTF-8 en_US.UTF-8; do
  n=$( { LC_ALL=$loc; p=$'\303\251'; [ "${#p}" -eq 1 ] && printf '%s' "${#msg}"; } 2>/dev/null ) \
    && { len=$n; break; }
done
[ "$len" -le 150 ] || die "message is $len characters, the limit is 150"

common=$(git rev-parse --path-format=absolute --git-common-dir 2>/dev/null) \
  || die "not inside a git repository"
# Main checkout: the work tree the common dir names (a submodule's core.worktree), else its
# parent. Accept it only if it resolves to the same common dir, which rejects a bare repo.
top=$(git -C "$common" rev-parse --show-toplevel 2>/dev/null) || top=$(dirname "$common")
[ "$(git -C "$top" rev-parse --path-format=absolute --git-common-dir 2>/dev/null)" = "$common" ] \
  || die "cannot find the main checkout of $common"
log=$top/docs/log.md; head='# Decision log'
[ "$#" -eq 1 ] || { log=$top/docs/ops/log.md; head='# Operations log'; }
ts=$(date '+%Y-%m-%d %H:%M') && [ -n "$ts" ] || die "could not read the date"
mkdir -p "$(dirname "$log")" 2>/dev/null || die "cannot create $(dirname "$log")"
[ -f "$log" ] || { printf '%s\n' "$head" > "$log"; } 2>/dev/null || die "cannot create $log"
{ printf '%s  %s\n' "$ts" "$msg" >> "$log"; } 2>/dev/null || die "cannot write to $log"
if stale; then warn; fi
