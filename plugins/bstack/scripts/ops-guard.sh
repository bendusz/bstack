#!/usr/bin/env bash
# ops-guard.sh: Claude Code PreToolUse hook on Bash (hooks/hooks.json). It refuses a command the
# user has ruled out for agents in a repository. Two files list them under `## Never`, each read
# from HEAD: docs/ops/charter.md where the product is operated, and docs/plan.md where it is
# built. One list line each (`-`, `*` or `+`): an extended regular expression in backticks
# followed by the reason. A pattern that holds a backtick is written between double backticks. A
# command that matches one is refused. The section ends at the next heading of its level or
# above, and a list line inside a comment or a code fence counts like any other.
# `ops-guard.sh --list [file]` prints the patterns it enforces, from that file or from both at
# HEAD, so a setup or a doctor can see them. It names each pattern grep cannot compile on stderr
# and exits 1, as it does for a file it cannot read: such a pattern refuses nothing.
# `ops-guard.sh --try <commands file> [file]` runs nothing: for each line of the commands file it
# prints `refused` with the pattern that stops it, or `allowed`. The commands come in a file
# because a Bash call that spelt a refused one out would be refused itself.
#   - Every repository the call may act in answers: the one its cwd is in, the one the session
#     was started in (CLAUDE_PROJECT_DIR), and the one holding any path the command names, so
#     `cd product && …` and `product/bin/…` from a home repo meet the product's charter. A path
#     need not exist yet, may be quoted or escaped around a space, and one `cd` after another
#     is followed, as is one `git -C` after another and after a `cd`.
#   - Both files are read from HEAD, so an uncommitted edit changes nothing, and a worktree
#     answers to the branch it has checked out.
#   - A `git commit` is refused while either file in the index lacks a pattern that HEAD has:
#     only the user commits a change that takes a line out of `## Never`. The work tree's copy
#     is held to the same where the commit can take it: `-a`, a path that covers the file, or a
#     `git add` in the call. A commit of named paths that leave the file out is not held to it,
#     so the user's draft in the tree does not stop an operator's commit of its own records.
#     The hook runs before the call, so a call that commits is refused as well when one of its
#     other commands writes to such a file, or to a folder above it or everything (`git restore
#     docs`, `git checkout <rev> -- .`, `rm -r docs`): the change goes in one call and the
#     commit in the next, where it can be read. A commit message is data and writes nothing.
#   - A `git merge` or `git rebase` is refused when a commit it brings in has taken out a
#     pattern that both HEAD and their common ancestor hold: each commit a merge names, the one
#     a rebase goes onto, and the branch's upstream where none is named. A story branch (`pm/…`)
#     that takes in the tip of its integration branch is exempt: it only catches up with what
#     its base already carries.
#   - The whole command text is matched, so a message that quotes a refused command is refused
#     too, and the refusal says so. grep reads the command from a here-string: in a pipe, a
#     writer cut short would decide the status.
# It runs only where Claude Code runs its hooks: a child on another provider is not covered.
# It guards against mistakes, not an adversary with a shell: a command that reaches a repository
# through a variable, a symbolic link to a file or a bare clone, or moves HEAD to a commit with
# another charter, is not seen. Nor is a line taken out by a command that names neither the file
# nor a folder above it (a script, `git stash pop`), by `git pull`, a cherry-pick or a revert.
# Exit 0 allows, exit 2 blocks with the reason on stderr. Bash 3.2 compatible.
# Only the user switches it off, by starting Claude Code with BSTACK_NO_ENFORCE=1.
set -uo pipefail
SOURCES='docs/ops/charter.md docs/plan.md'

block() { printf 'bstack ops guard: %s\n' "$1" >&2; exit 2; }

field() { # field <key>...: a string at that path in the hook input, else empty
  if command -v jq >/dev/null 2>&1; then
    local p; p=$(printf '.%s' "$@"); printf '%s' "$input" | jq -r "$p // empty | strings"
  elif command -v python3 >/dev/null 2>&1; then
    printf '%s' "$input" | python3 -c 'import json,sys
d=json.load(sys.stdin)
for k in sys.argv[1:]: d=d.get(k) if isinstance(d,dict) else None
print(d if isinstance(d,str) else "")' "$@"
  elif command -v node >/dev/null 2>&1; then
    printf '%s' "$input" | node -e 'let s="";process.stdin.on("data",c=>s+=c).on("end",()=>{
let d=JSON.parse(s);for(const k of process.argv.slice(1))d=d&&typeof d==="object"?d[k]:undefined;
process.stdout.write(typeof d==="string"?d:"")})' "$@"
  else return 9; fi
}
patterns() { # stdin: a charter. stdout: the patterns of its ## Never section, one a line
  awk '
    /^##[[:space:]]+Never[[:space:]#]*$/ { f = 1; next }
    /^##?[[:space:]]/ { f = 0 }
    f && /^[[:space:]]*[-*+][[:space:]]*`/ {
      s = $0; sub(/^[[:space:]]*[-*+][[:space:]]*/, "", s)
      d = (substr(s, 1, 2) == "``") ? "``" : "`"
      s = substr(s, length(d) + 1); i = index(s, d)
      if (i > 1) {
        q = substr(s, 1, i - 1)
        if (d == "``") { sub(/^ /, "", q); sub(/ $/, "", q) }
        if (q != "") print q
      }
    }'
}
listed() { git -C "$1" show "HEAD:$2" 2>/dev/null | patterns; }   # listed <repository root> <file>
never() { local f; for f in $SOURCES; do listed "$1" "$f"; done; }   # never <repository root>

if [ "${1:-}" = --list ]; then
  if [ -n "${2:-}" ]; then
    [ -f "$2" ] && [ -r "$2" ] || { printf 'bstack ops guard: cannot read %s\n' "$2" >&2; exit 1; }
    pats=$(patterns < "$2")
  else pats=$(never "$PWD"); fi
  st=0
  while IFS= read -r pat; do
    [ -n "$pat" ] || continue
    rc=0; grep -Eq -e "$pat" <<<'' 2>/dev/null || rc=$?
    if [ "$rc" -gt 1 ]; then
      printf 'bstack ops guard: grep -E cannot compile %s, so it refuses nothing\n' "\`$pat\`" >&2; st=1
    else printf '%s\n' "$pat"; fi
  done <<EOF
$pats
EOF
  exit "$st"
fi

if [ "${1:-}" = --try ]; then
  [ -n "${2:-}" ] && [ -f "$2" ] && [ -r "$2" ] \
    || { printf 'bstack ops guard: --try needs a file of commands, one a line\n' >&2; exit 1; }
  if [ -n "${3:-}" ]; then
    [ -f "$3" ] && [ -r "$3" ] || { printf 'bstack ops guard: cannot read %s\n' "$3" >&2; exit 1; }
    pats=$(patterns < "$3")
  else pats=$(never "$PWD"); fi
  while IFS= read -r line || [ -n "$line" ]; do
    line=${line%$'\r'}; [ -n "$line" ] || continue
    hit=''
    while IFS= read -r pat; do
      [ -n "$pat" ] || continue
      if grep -Eq -e "$pat" <<<"$line" 2>/dev/null; then hit=$pat; break; fi
    done <<EOF
$pats
EOF
    if [ -n "$hit" ]; then printf 'refused  %s  by %s\n' "$line" "\`$hit\`"
    else printf 'allowed  %s\n' "$line"; fi
  done < "$2"
  exit 0
fi

input=$(cat)
if ! cmd=$(field tool_input command); then
  # The input cannot be read: no jq, python3 or node, or it is not JSON. Refuse only where
  # there is something to guard, taking the cwd from the raw text.
  [ "${BSTACK_NO_ENFORCE:-}" = 1 ] && exit 0
  raw=$(sed -n 's/.*"cwd"[[:space:]]*:[[:space:]]*"\([^"]*\)".*/\1/p' <<EOF
$input
EOF
)
  raw=${raw%%$'\n'*}
  for d in "$raw" "$PWD" "${CLAUDE_PROJECT_DIR:-}"; do
    [ -n "$d" ] || continue
    [ -z "$(never "$d")" ] || block "cannot read the hook input: it needs jq, python3 or node"
  done
  exit 0
fi
cwd=$(field cwd); [ -n "$cwd" ] || cwd=$PWD

# heredocs_out: the command with the body taken out of every heredoc that is data: one that feeds
# `git` itself, a `$(cat <<…)` given to a message option, or a `cat` that stands alone. The
# delimiter line stays. A body is kept when its heredoc feeds anything else (`bash <<…` runs
# it), never ends, or is unquoted and holds a substitution. The same reader as merge-guard.sh's.
heredocs_out() {
  awk -v q="'" '
    function feeds(pre,   i, c, n, w, seg) {
      seg = pre; fd = ""
      for (i = length(pre); i > 0; i--) {
        c = substr(pre, i, 1)
        if (c == ";" || c == "&" || c == "|" || c == "(" || c == "`") { seg = substr(pre, i + 1); fd = c; break }
      }
      n = split(seg, w, /[ \t]+/)
      for (i = 1; i <= n; i++) {
        if (w[i] == "" || w[i] ~ /^[A-Za-z_][A-Za-z0-9_]*=/) continue
        sub(/^.*\//, "", w[i]); return w[i]
      }
      return ""
    }
    # mask: the line with what stands inside quotes, after a backslash or in a comment turned
    # into x, so that only a `<<` the shell itself reads starts a heredoc. A `$(` inside double
    # quotes opens shell text again, and the delimiter after `<<` is kept as written.
    function mask(line,   i, n, c, o, t, j, d, k, len) {
      n = length(line); o = ""
      for (i = 1; i <= n; i++) {
        c = substr(line, i, 1)
        if (mq == q) { if (c == q) { mq = ""; o = o c } else o = o "x"; continue }
        if (c == "\\") { o = o "xx"; i++; continue }
        if (mq == "\"") {
          if (c == "\"") { mq = ""; o = o c }
          else if (c == "$" && substr(line, i + 1, 1) == "(") { stk[++sp] = "\""; mq = ""; o = o "$("; i++ }
          else o = o "x"
          continue
        }
        if (c == q || c == "\"") { mq = c; o = o c; continue }
        if (c == "#" && (o == "" || o ~ /[ \t]$/)) break
        if (c == "(") { stk[++sp] = ""; o = o c; continue }
        if (c == ")") { if (sp > 0) { mq = stk[sp]; sp-- } o = o c; continue }
        if (c == "<" && substr(line, i + 1, 1) == "<" && substr(line, i + 2, 1) != "<" && substr(line, i - 1, 1) != "<") {
          t = substr(line, i); match(t, /^<<-?[ \t]*/); j = RLENGTH
          d = substr(t, j + 1, 1)
          if (d == q || d == "\"") { k = index(substr(t, j + 2), d); len = k ? j + 1 + k : length(t) }
          else { len = j; if (match(substr(t, j + 1), /^\\?[A-Za-z_][A-Za-z0-9_.-]*/)) len = j + RLENGTH }
          o = o substr(t, 1, len); i += len - 1; continue
        }
        o = o c
      }
      return o
    }
    function flush(   i) {
      if (!strip[hd] || keep) for (i = 1; i <= nb; i++) print body[i]
      nb = 0; keep = 0
    }
    BEGIN {
      re = "<<-?[ \t]*(" q "[^" q "]+" q "|\"[^\"]+\"|\\\\?[A-Za-z_][A-Za-z0-9_.-]*)"; hd = 1; tl = 0
      msg = "(^|[ \t])(-[A-Za-z]*m|--message|--body|--title|--notes)(=|[ \t]+)\"?[$][(][ \t]*cat[ \t]+$"
      alone = "^[ \t]*(>>?[ \t]*[^ \t;&|<>()]+)?[ \t]*$"
    }
    hd <= tl {
      t = $0; if (dash[hd]) sub(/^\t+/, "", t)
      if (t == delim[hd]) { flush(); print; hd++; next }
      body[++nb] = $0
      if (!quoted[hd] && $0 ~ /\$\(|`/) keep = 1
      next
    }
    {
      print
      ml = mask($0); rest = ml; off = 0
      while (match(rest, re)) {
        s = RSTART; l = RLENGTH
        tok = substr(rest, s, l); pre = substr(ml, 1, off + s - 1); after = substr(rest, s + l)
        if (substr(pre, length(pre), 1) != "<") {
          d = tok; sub(/^<<-?[ \t]*/, "", d)
          tl++; dash[tl] = (tok ~ /^<<-/); quoted[tl] = (d ~ /^[\\"\047]/)
          gsub(/[\\"\047]/, "", d); delim[tl] = d
          w = feeds(pre)
          strip[tl] = (w == "git" || (w == "cat" && ((after ~ /^[ \t]*$/ && pre ~ msg) || (fd != "(" && fd != "`" && fd != "|" && after ~ alone))))
        }
        off += s + l - 1; rest = after
      }
    }
    END { if (hd <= tl) for (i = 1; i <= nb; i++) print body[i] }'
}

# segments: the call cut into its simple commands, one a line, at each `;`, `&`, `|`, parenthesis
# and newline that stands outside quotes; a parenthesis is a line of its own. The quotes themselves are dropped, and a blank inside
# them becomes \001, so a quoted string stays one word whatever it holds. A backslash keeps the
# next character as it is, and at the end of a line joins the next. A `#` that opens a word
# starts a comment, and the `&` of a redirect (`2>&1`, `&>`) cuts nothing.
segments() {
  heredocs_out <<<"$cmd" | awk -v sq="'" '
    function lit(ch) { return (ch == " " || ch == "\t") ? "\001" : ch }
    {
      n = length($0); cont = 0
      for (i = 1; i <= n; i++) {
        c = substr($0, i, 1)
        if (q == sq) { if (c == sq) q = ""; else out = out lit(c); continue }
        if (c == "\\") {
          if (i == n) { cont = 1; break }
          i++; out = out lit(substr($0, i, 1)); continue
        }
        if (q != "") { if (c == q) q = ""; else out = out lit(c); continue }
        if (c == sq || c == "\"") { q = c; continue }
        if (c == "#" && (out == "" || out ~ /[ \t]$/)) break
        if (c == "&" && (out ~ />$/ || substr($0, i + 1, 1) == ">")) { out = out c; continue }
        if (c == "(" || c == ")") { print out; print c; out = ""; continue }
        if (c == ";" || c == "&" || c == "|") { print out; out = ""; continue }
        out = out c
      }
      if (cont) next
      if (q != "") out = out "\001"
      else { print out; out = "" }
    }
    END { if (out != "") print out }'
}
segs=$(segments)

# The repositories this call may act in, one root a line. A root is the nearest directory at or
# above a path that holds `.git`, found without starting git: a command may name thousands of
# paths, and the hook has 30 seconds.
roots=''; seen=''; ldir=''; lroot=''
up() { # up <dir>: set t to the nearest of it and its parents that holds .git, else to ''
  t=$1
  while :; do
    [ -e "$t/.git" ] && return 0
    case $t in */*) t=${t%/*} ;; *) t=''; return 0 ;; esac
  done
}
add() { # add <absolute path>: note the repository that holds it, or would once it exists
  local p=$1 d t
  if [ -e "$p/.git" ]; then t=$p
  else
    d=${p%/*}
    if [ "$d" != "$ldir" ]; then up "$d"; ldir=$d; lroot=$t; fi
    t=$lroot
  fi
  [ -n "$t" ] || return 0
  case "
$seen
" in *"
$t
"*) return 0 ;; esac
  seen="$seen
$t"
  t=$(cd "$t" 2>/dev/null && pwd -P) || return 0
  case "
$roots
" in *"
$t
"*) ;; *) roots="$roots
$t" ;; esac
}
path() { # path <word of the command>: add the path it names, read from the cwd
  local w=$1
  case $w in *$'\001'*) w=${w//$'\001'/ } ;; esac
  case $w in ''|-*|*[\$\`*?]*) return 0 ;; esac
  case $w in /*) add "$w" ;; "~"/*) add "${HOME:-}${w#\~}" ;; *) add "$cwd/$w" ;; esac
}
add "$cwd/."
[ -z "${CLAUDE_PROJECT_DIR:-}" ] || add "$CLAUDE_PROJECT_DIR/."
# Every word of the command, however long it is. Quotes, separators and `=` become line breaks,
# so `-chdir=infra`, `"cd" 'product'` and `(cd product; …)` each yield their path, and a space
# after a backslash stays in its word. Each distinct word is looked at once.
# shellcheck disable=SC2001  # sed stays linear on a very long command; ${cmd//…} in bash 3.2 does not
words=$(sed $'s/\\\\ /\001/g' <<<"$cmd" | tr ' \t;&|()<>"'"'"'=' '[\n*]')
while IFS= read -r w; do path "$w"; done <<EOF
$(sort -u <<<"$words")
EOF
# A quoted string with a space in it, whole, and each `cd` taken from where the one before led,
# and each `-C` from where the `cd` and the `-C` before it led. A subshell's `cd` ends with it.
more=$(
  grep -oE "\"[^\"]* [^\"]*\"|'[^']* [^']*'" <<<"$cmd" | sed 's/^.//; s/.$//'
  awk '{
      if ($0 == "(") { held[++depth] = v; next }
      if ($0 == ")") { if (depth > 0) v = held[depth--]; gc = v; next }
      m = split($0, t, /[ \t]+/)
      for (j = 1; j <= m; j++) {
        w = t[j]; if (w == "") continue
        gsub(/\001/, " ", w)
        if (p && w ~ /^-/) continue
        if (p) { p = 0; v = (w ~ /^[\/~]/ || v == "") ? w : v "/" w; print v; gc = v; continue }
        if (c) { c = 0; gc = (w ~ /^[\/~]/ || gc == "") ? w : gc "/" w; print gc; continue }
        if (w == "cd" || w == "pushd") p = 1
        else if (w == "git" || w ~ /\/git$/) gc = v
        else if (w == "-C") c = 1
      }
    }' <<<"$segs"
)
while IFS= read -r w; do path "$w"; done <<EOF
$more
EOF

# Is there anything to guard?
any=0
while IFS= read -r r; do
  [ -n "$r" ] || continue
  [ -z "$(never "$r")" ] || { any=1; break; }
done <<EOF
$roots
EOF
[ "$any" = 1 ] || exit 0
case $cmd in *BSTACK_NO_ENFORCE=*) block "BSTACK_NO_ENFORCE is the user's switch; never set it in a command" ;; esac
[ "${BSTACK_NO_ENFORCE:-}" = 1 ] && exit 0

# Any `git` followed by `commit` counts as a commit, however it is quoted or split: a wrong yes
# costs one refusal. Only `--committer` and `^{commit}`, which read, are taken out first. A
# merge or a rebase taken up again with `--continue` commits too.
commit=0
case $(sed -e 's/--committer//g' -e 's/\^{commit}//g' <<<"$cmd") in *git*commit*|*git*--continue*) commit=1 ;; esac

# Shared by the two readers below. words() splits a segment into t[1..m] and, in a `git commit`,
# empties what -m or --message is given: a message is data. covers(word) is true for a path that
# is the file, a folder above it, everything (`.`, a `:` pathspec), a glob that could reach it,
# or the end of its path, as a command run from a folder below the root would write it.
AWKLIB='
  function setup(file,   d) {
    f = file; b = f; sub(/^.*\//, "", b); np = 0; d = f
    while (sub(/\/[^\/]*$/, "", d)) par[++np] = d
    gitcommit = "(^|[ \t(/])git([ \t]+-[^ \t]+([ \t]+[^- \t][^ \t]*)?)*[ \t]+commit([ \t]|$)"
  }
  function ends(t, p) { return t == p || (length(t) > length(p) && substr(t, length(t) - length(p)) == "/" p) }
  function covers(tok,   t, pre, i) {
    t = tok
    if (t ~ /^:/) return 1
    gsub(/\/+/, "/", t); sub(/\/$/, "", t); sub(/^\.\//, "", t)
    if (t == "." || t ~ /\.\./) return 1
    if (t == "") return 0
    if (t ~ /[*?[]/) { pre = t; sub(/[*?[].*$/, "", pre); return (pre == "" || index(f, pre) == 1 || pre ~ /^\//) }
    if (ends(t, f) || ends(f, t)) return 1
    for (i = 1; i <= np; i++) if (ends(t, par[i]) || ends(par[i], t)) return 1
    return 0
  }
  function redirect(tok) { return tok ~ /^[0-9]*[<>]/ || tok ~ /^&>/ }
  function gitopt(tok) { return tok == "-C" || tok == "-c" || tok ~ /^--(git-dir|work-tree|namespace|exec-path)$/ }
  function words(line,   j, s) {
    m = split(line, t, /[ \t]+/)
    if (line ~ gitcommit) for (j = 1; j <= m; j++) {
      if (t[j] ~ /^(-[A-Za-z]*m|--message)$/) { if (j < m) t[j + 1] = "" }
      else if (t[j] ~ /^--message=/) t[j] = "--message"
      else if (t[j] ~ /^-[A-Za-z]*m./) t[j] = substr(t[j], 1, index(t[j], "m"))
    }
    s = ""; for (j = 1; j <= m; j++) if (t[j] != "") s = s " " t[j]
    return s
  }'

# writes <file>: true when a command of this call changes the file it names: an editor in
# place, a copy or a redirect into it, a move or a removal, a script given its name, or a git
# command that rewrites the work tree. So does a removal, a move, a recursive copy or such a git
# command that names a folder above the file, or everything. Reading it, `git add` and `git
# commit` do not count. A file of that name elsewhere does: a wrong yes costs one refusal.
writes() {
  awk -v file="$1" "$AWKLIB"'
    BEGIN {
      setup(file); e = b; gsub(/\./, "\\.", e)
      named = "(^|[^A-Za-z0-9_.-])" e "([^A-Za-z0-9_.-]|$)"
      into = ">[ \t]*[^ \t<>]*" e "([^A-Za-z0-9_.-]|$)"
      gitw = "^(checkout|restore|mv|rm|apply|am|stash|reset|revert|cherry-pick)$"
    }
    {
      s = words($0); isnamed = (s ~ named)
      if (isnamed && s ~ into) hit = 1
      c = ""; k = 0; inplace = 0; rec = 0; last = ""; wide = 0; g = 0
      for (j = 1; j <= m; j++) if (t[j] == "git" || t[j] ~ /\/git$/) { g = j; break }
      for (j = 1; j <= m; j++) {
        if (t[j] == "") continue
        if (redirect(t[j])) { if (t[j] ~ /[<>]$/) j++; continue }
        last = t[j]
        if (t[j] ~ /^-[A-Za-z]*i/ || t[j] ~ /^--in-place/) inplace = 1
        if (t[j] ~ /^-[A-Za-z]*[rRa]/ || t[j] == "--recursive" || t[j] == "--archive") rec = 1
        if (c == "" && t[j] !~ /^[A-Za-z_][A-Za-z0-9_]*=/ && t[j] !~ /^(command|exec|env|time|nohup|sudo|timeout|nice|if|then|else|elif|do|while|until|!|\{|[0-9]+[smhd]?)$/) { c = t[j]; k = j }
        else if (c != "" && t[j] !~ /^-/ && covers(t[j])) wide = 1
      }
      sub(/^.*\//, "", c)
      if (g) {   # git: only what follows a subcommand that rewrites files is a path it writes
        gw = 0; cmd = ""
        for (j = g + 1; j <= m; j++) {
          if (t[j] == "") continue
          if (redirect(t[j])) { if (t[j] ~ /[<>]$/) j++; continue }
          if (cmd == "") {
            if (gitopt(t[j])) { j++; continue }
            if (t[j] ~ /^-/) continue
            cmd = t[j]; continue
          }
          if (t[j] ~ /^(-b|-B|--orphan)$/) { j++; continue }
          if (t[j] !~ /^-/ && covers(t[j])) gw = 1
        }
        if (cmd ~ gitw && (isnamed || gw)) hit = 1
      } else {
        if (isnamed) {
          if (c ~ /^(mv|rm|tee|truncate|patch|ed|ex|vi|vim|python[0-9.]*|node|sh|bash|zsh|dash|ksh)$/) hit = 1
          if (c ~ /^(sed|gsed|perl|ruby)$/ && inplace) hit = 1
          if (c ~ /^(cp|install|ln)$/ && last ~ named) hit = 1
          if (c == "dd" && s ~ ("of=[^ \t]*" e)) hit = 1
        }
        if (wide && c ~ /^(mv|rm|rsync)$/) hit = 1
        if (wide && c == "cp" && rec && covers(last)) hit = 1
      }
    }
    END { exit hit ? 0 : 1 }' <<<"$segs"
}

# scope <file>: what the commits of this call can take of the file. `none`: each names paths
# that leave it out. `index`: what is staged now. `all`: the work tree too (`-a`, a path that
# covers it, a `git add` or another git command that changes the index in the same call), and
# whenever a commit cannot be read as one.
scope() {
  awk -v file="$1" "$AWKLIB"'
    BEGIN { setup(file); level = 0 }
    {
      raw = $0; gsub(/--committer|\^\{commit\}/, "", raw)
      s = words($0); g = 0; cmd = ""
      for (j = 1; j <= m; j++) if (t[j] == "git" || t[j] ~ /\/git$/) { g = j; break }
      if (g) for (j = g + 1; j <= m; j++) {
        if (gitopt(t[j])) { j++; continue }
        if (t[j] == "" || t[j] ~ /^-/) continue
        cmd = t[j]; k = j; break
      }
      if (cmd == "commit") {
        lv = 1; paths = 0; cov = 0; dd = 0
        for (j = k + 1; j <= m; j++) {
          w = t[j]; if (w == "") continue
          if (redirect(w)) { if (w ~ /[<>]$/) j++; continue }
          if (!dd) {
            if (w == "--") { dd = 1; continue }
            if (w ~ /^--pathspec-from-file/ || w ~ /^--(all|include|patch|interactive)$/ || (w ~ /^-[A-Za-z]+$/ && w ~ /[aip]/)) lv = 2
            if (w ~ /^-[A-Za-z]*[FCct]$/ || w ~ /^--(file|author|date|fixup|squash|reuse-message|reedit-message|template|cleanup|trailer)$/) { j++; continue }
            if (w ~ /^-/) continue
          }
          paths++; if (covers(w)) cov = 1
        }
        if (lv < 2 && paths) lv = cov ? 2 : 0
        if (lv > level) level = lv
      } else if (cmd == "add" || cmd == "stage") {
        all = 0; named = 0
        for (j = k + 1; j <= m; j++) {
          w = t[j]; if (w == "") continue
          if (redirect(w)) { if (w ~ /[<>]$/) j++; continue }
          if (w == "--") continue
          if (w ~ /^-/) { if (w ~ /^-[A-Za-z]*[Aup]/ || w ~ /^--(all|update|patch|interactive|renormalize|pathspec-from-file)/) all = 1; continue }
          named++; if (covers(w)) adds = 1
        }
        if (all && !named) adds = 1
      } else if (cmd ~ /^(checkout|restore|reset|stash|apply|am|rm|mv|read-tree|update-index|merge|pull|rebase|cherry-pick|revert)$/) adds = 1
      else if (!g && (raw ~ /commit/ || raw ~ /--continue/)) level = 2
      else if (!g && raw ~ /git/ && raw ~ /add|stage/) adds = 1
      if (g && raw ~ /--continue/) level = 2
    }
    END { if (level == 1 && adds) level = 2; print (level == 2 ? "all" : level == 1 ? "index" : "none") }' <<<"$segs"
}

# incoming <repository root>: the commits a `git merge` or `git rebase` of this call brings in,
# one a line. A merge brings in every commit it names, a rebase the one it goes onto (`--onto`,
# else the first it names), and either the branch's upstream when it names none. `-` is the
# branch before this one. `!multi` stands for an upstream that is several branches at once.
# `git merge-base` and `git log --merges` read and name none.
incoming() {
  local w o cur
  awk '{
      m = split($0, t, /[ \t]+/); g = 0; n = 0; ctl = 0; onto = ""; cmd = ""
      for (j = 1; j <= m; j++) {
        if (t[j] == "") continue
        if (!g) { if (t[j] == "git" || t[j] ~ /\/git$/) g = 1; continue }
        if (g == 1) {
          if (t[j] == "-C" || t[j] == "-c" || t[j] ~ /^--(git-dir|work-tree|namespace|exec-path)$/) { j++; continue }
          if (t[j] ~ /^-/) continue
          if (t[j] != "merge" && t[j] != "rebase") break
          cmd = t[j]; g = 2; continue
        }
        if (t[j] ~ /^[0-9]*[<>]/ || t[j] ~ /^&>/) { if (t[j] ~ /[<>]$/) j++; continue }
        if (t[j] == "--onto") { onto = t[j + 1]; j++; continue }
        if (t[j] ~ /^--onto=/) { onto = substr(t[j], 8); continue }
        if (t[j] ~ /^(-m|-s|-X|-x|-F|--message|--file|--exec|--strategy|--strategy-option|--into-name|--cleanup)$/) { j++; continue }
        if (t[j] ~ /^--(continue|abort|skip|quit|edit-todo|show-current-patch)$/) { ctl = 1; continue }
        if (t[j] == "-") { op[++n] = "@{-1}"; continue }
        if (t[j] ~ /^-/) continue
        op[++n] = t[j]
      }
      if (g != 2 || ctl) next
      if (cmd == "rebase") {
        if (onto != "") print onto; else if (n) print op[1]; else print "@{upstream}"
      } else {
        for (j = 1; j <= n; j++) print op[j]
        if (!n) print "@{upstream}"
      }
    }' <<<"$segs" | sort -u | while IFS= read -r w; do
    case $w in "@{u}"|"@{upstream}")
      cur=$(git -C "$1" symbolic-ref --short -q HEAD)
      if [ -n "$cur" ] && [ "$(git -C "$1" config --get-all "branch.$cur.merge" 2>/dev/null | grep -c .)" -gt 1 ]; then
        printf '!multi\n'; continue
      fi ;;
    esac
    o=$(git -C "$1" rev-parse -q --verify "$w^{commit}" 2>/dev/null) || continue
    printf '%s\n' "$o"
  done | sort -u
}

while IFS= read -r r; do
  [ -n "$r" ] || continue
  others=''; int=''
  case $cmd in *merge*|*rebase*)
    others=$(incoming "$r")
    case $(git -C "$r" symbolic-ref --short -q HEAD) in pm/*)   # a story branch: what its integration branch holds is its base
      # shellcheck disable=SC2016  # the backticks are literal Markdown
      int=$(git -C "$r" show HEAD:docs/plan.md 2>/dev/null | awk '/^## Delivery[ \t]*$/ { f = 1; next } /^##? / { f = 0 } f' \
        | sed -nE 's/^- Integration branch:[[:space:]]*`?([^`[:space:]]+)`?.*/\1/p' | head -1)
      [ -n "$int" ] || { int=main; git -C "$r" rev-parse -q --verify refs/heads/main >/dev/null 2>&1 || int=master; }
      int=$(git -C "$r" rev-parse -q --verify "refs/heads/$int^{commit}" 2>/dev/null) ;;
    esac ;;
  esac
  for f in $SOURCES; do
    pats=$(listed "$r" "$f"); [ -n "$pats" ] || continue
    if [ "$commit" = 1 ]; then
      if writes "$f"; then
        block "refused: this call changes $f and commits in one go, and $r/$f has lines under ## Never. Make the change in one call and commit in the next, so that what is committed can be read."
      fi
      sc=$(scope "$f")
      staged=$(git -C "$r" show ":$f" 2>/dev/null | patterns)
      tree=$(patterns < "$r/$f" 2>/dev/null)
    fi
    for o in $others; do
      [ "$o" != '!multi' ] || block "refused: this merge or rebase names no commit, and the branch's upstream is several branches at once. $r/$f has lines under ## Never: name the one commit you bring in."
      base=$(git -C "$r" merge-base HEAD "$o" 2>/dev/null) || continue
      [ "$base" != "$o" ] || continue
      [ "$o" != "$int" ] || continue
      was=$(git -C "$r" show "$base:$f" 2>/dev/null | patterns)
      now=$(git -C "$r" show "$o:$f" 2>/dev/null | patterns)
      while IFS= read -r pat; do
        [ -n "$pat" ] || continue
        if grep -Fxq -e "$pat" <<<"$was" && ! grep -Fxq -e "$pat" <<<"$now"; then
          block "refused: $(git -C "$r" rev-parse --short "$o") has taken \`$pat\` out of $f, which is under ## Never in $r/$f at HEAD, and this would bring that in. Only the user takes a line out of ## Never: they run this merge, or the line goes back first."
        fi
      done <<EOF
$pats
EOF
    done
    while IFS= read -r pat; do
      [ -n "$pat" ] || continue
      if [ "$commit" = 1 ] && [ "$sc" != none ]; then
        if ! grep -Fxq -e "$pat" <<<"$staged" || { [ "$sc" = all ] && ! grep -Fxq -e "$pat" <<<"$tree"; }; then
          block "refused: the $f to be committed lacks \`$pat\`, which is under ## Never in $r/$f at HEAD. Only the user commits a change that takes a line out of ## Never."
        fi
      fi
      if grep -Eq -e "$pat" <<<"$cmd" 2>/dev/null; then
        block "refused: \`$pat\` is under ## Never in $r/$f. No agent runs this here; the user does. Do not rephrase or wrap it to get past this. A command that only mentions it, such as a log line or a commit message, is refused too: say it in other words."
      fi
    done <<EOF
$pats
EOF
  done
done <<EOF
$roots
EOF
exit 0
