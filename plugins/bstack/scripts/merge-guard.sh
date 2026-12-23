#!/usr/bin/env bash
# merge-guard.sh: Claude Code PreToolUse hook on Bash (hooks/hooks.json). In a bstack project
# (docs/approval.json at HEAD) it refuses `git merge … pm/<story>` into a non-story branch unless,
# for every story operand:
#   - docs/approval.json at HEAD says `approved`, and the story's record has no `Replaced by:`
#     line: nothing merges before sign-off or after the product shipped, nor a story that
#     another has replaced;
#   - its pm-exec records `gates: PASS <sha>` and `verifier: PASS <sha>` (or exactly `WAIVED`
#     with a verifier row in the plan's ## Waivers), each a full commit id on the branch, and no
#     commit after it (merges compared with their first parent) touches anything but PM records;
#   - it records `review: PASS <sha>` on the branch, and every commit after it touches only PM
#     records or is a clean merge (no change of its own) of a commit already on the target branch;
#   - it records `writer: PASS <sha>`, the technical writer's check of the diff against the plan's
#     Design, held to the review's rule (or exactly `WAIVED` with a technical writer row);
#   - the plan's `- Phase:` line asks for less (references/phases.md): a poc needs the gates
#     alone, a demo the gates and the review; any other phase, or no line, needs all four,
#     unless the plan says `- Size: small` or `- Size: medium`, which need the gates and the
#     review (a small or medium poc keeps the poc's gates alone). Those lines count under
#     `## Delivery` only, in backticks or not, and two that disagree are refused;
#   - `review: CARRIED <sha>` stands for PASS only where the plan says `- At the cap: carry` and
#     pm-exec's `rounds` has reached the cap (3, or 1 in a demo or a small or medium plan);
#   - it is the only story in the call and the only operand of its merge: stories integrate
#     one at a time, each gated on the tip, and nothing rides in beside one;
#   - its name means the local branch and nothing else: a tag of the same name is refused;
#   - the target branch holds nothing outside PM records and the secret scan's allowlist that
#     the story branch has not merged;
#   - docs/gate.txt, the integration gate, is not FAIL, unless pm-meta's tags hold fixes-gate.
# Refused outright, so the check cannot be misread: a story merge whose operand or repository it
# cannot read (a variable, a substitution in the branch, `cd` or `-C`), a story branch named
# through a remote (`origin/pm/…`), a merge whose history git cannot give, a story named after a
# message the word splitter cannot follow (a quote inside `$( )`), a story merge after a
# command that moves HEAD in the same call, a story whose record is one of two files with its
# id, and, where a bstack project may be involved, a story name passed through eval, xargs, a
# shell's -c, `git pull` or a git alias.
# A `git merge` with no operand merges the branch's upstream, and is checked as that branch; so
# are `@{u}` and `-`. An upstream that is several branches at once is refused.
# A merge that names anything but a story branch, such as a commit id, a tag or FETCH_HEAD, is
# refused when it would bring in work that only a story branch holds, here or on a remote, even
# with the gates recorded; so is one whose operand git cannot resolve yet.
# It does not check story work brought in by cherry-pick, rebase, reset, branch -f or a fetch
# refspec, nor a name that an earlier command in the same call moves onto story work.
# A message is data: what -m, --message, --title or --body are given, and the body of a heredoc
# that feeds `git` itself or a `$(cat <<…)` given to one of those options, decide nothing,
# whatever words they hold. Any other heredoc may feed a shell and is read as commands.
# It guards against mistakes, not an adversary with a shell.
# Exit 0 allows, exit 2 blocks with the reason on stderr. Bash 3.2 compatible.
# Only the user switches it off, by starting Claude Code with BSTACK_NO_ENFORCE=1.
set -uo pipefail
# PM records, and the operator's status, log and runbook, as references/state.md lists them:
# never a story's code. The charter is not among them: a change to it voids a recorded sha.
RECORD_RE='^docs/(stories/|evidence/|retros/|board/|ops/(status\.txt|log\.md|runbook\.md)$|(log|ledger|plan|handoff|go-no-go|completion-report|acceptance-differences)\.md$|(approval|acceptance)\.json$|gate\.txt$)'
# What the target branch may have gained since the story last merged it: PM records, and the
# secret scan's allowlist, which is committed there to clear a false positive (loop.md step 8).
TARGET_RE="$RECORD_RE|^\\.scan-secrets-allow\$"
SEP=$'\x1f'

block() { printf 'bstack merge guard: %s\n' "$1" >&2; exit 2; }
oneline() { tr '\n' ' ' | sed 's/ $//'; }
input=$(cat)
# Cheap exit on the raw input: nothing that could decode to a merge or a story name goes past it.
case $input in *merge*|*pm/S*|*'pm\/S'*|*'\u'*) ;; *) exit 0 ;; esac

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
cmd=$(field tool_input command) || block "cannot read the hook input: install jq, python3 or node"
case $cmd in *merge*|*pm/S*) ;; *) exit 0 ;; esac   # cheap exit, on the decoded command
case $cmd in *BSTACK_NO_ENFORCE*) block "BSTACK_NO_ENFORCE is the user's switch; never set it in a command" ;; esac
[ "${BSTACK_NO_ENFORCE:-}" = 1 ] && exit 0
cwd=$(field cwd); [ -n "$cwd" ] || cwd=$PWD

# Take the body out of every heredoc that is data: one that feeds `git` itself, a `$(cat <<…)`
# that a message option is given, or a `cat` that stands alone (`cat <<EOF > notes.md`). The
# delimiter line stays, so the words around it split as before. A body is kept when its heredoc
# feeds anything else (`bash <(cat <<…)` and `cat <<… | sh` run it), never ends, or is unquoted
# and holds a substitution. ops-guard.sh reads heredocs the same way.
messages_out() {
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
case $cmd in *'<<'*) cmd=$(messages_out <<< "$cmd") ;; esac

# Split the command into words as the shell would quote them, with SEP between simple commands,
# `SEP(` where a subshell or a substitution opens and `SEP)` where it closes. A `#` that opens a
# word starts a comment, and the `&` of a redirect (`2>&1`, `&>`) separates nothing.
words=()
tokenize() {
  local s=$1 n=${#1} i=0 c q='' cur='' have=0
  while [ "$i" -lt "$n" ]; do
    c=${s:i:1}
    if [ -n "$q" ]; then
      if [ "$c" = "$q" ]; then q=''
      elif [ "$q" = '"' ] && [ "$c" = "\\" ]; then i=$((i + 1)); [ "${s:i:1}" = $'\n' ] || cur+=${s:i:1}
      else cur+=$c; fi
    else
      case $c in
        \'|\") q=$c; have=1 ;;
        \\) i=$((i + 1)); if [ "${s:i:1}" != $'\n' ]; then cur+=${s:i:1}; have=1; fi ;;   # a line continuation joins
        ' '|$'\t') [ "$have" = 1 ] && words+=("$cur"); cur=''; have=0 ;;
        '#') if [ "$have" = 1 ]; then cur+=$c
             else while [ "$((i + 1))" -lt "$n" ] && [ "${s:i+1:1}" != $'\n' ]; do i=$((i + 1)); done; fi ;;
        '&') if [ "$have" = 1 ] && [ "${cur:${#cur}-1}" = '>' ] || [ "${s:i+1:1}" = '>' ]; then cur+=$c; have=1
             else [ "$have" = 1 ] && words+=("$cur"); cur=''; have=0; words+=("$SEP"); fi ;;
        '('|')') [ "$have" = 1 ] && words+=("$cur"); cur=''; have=0; words+=("$SEP$c") ;;
        $'\n'|';'|'|') [ "$have" = 1 ] && words+=("$cur"); cur=''; have=0; words+=("$SEP") ;;
        *) cur+=$c; have=1 ;;
      esac
    fi
    i=$((i + 1))
  done
  [ "$have" = 1 ] && words+=("$cur")
  words+=("$SEP")
}
resolve() { # resolve <dir> <path>; "?" when either cannot be read (expansions, globs, ~name)
  case $1 in "?"*) printf '?'; return ;; esac
  case $2 in *[\$\`*?[\{]*|"~"[!/]*) printf '?'; return ;; esac
  case $2 in /*) printf '%s' "$2" ;; "~"*) printf '%s' "$HOME${2#\~}" ;; *) printf '%s' "$1/$2" ;; esac
}
bstack() { [ "$1" = "?" ] || git -C "$1" cat-file -e HEAD:docs/approval.json 2>/dev/null; }

# For each `git … merge …`: print "<repo dir>\t<operand>" for every operand that names a story
# branch, "?<operand>" for one it cannot read, "+<operand>" for any other operand of a merge
# that names a story, and "=<operand>" for every operand of a merge that names none, which
# story_of looks up: `@{u}`, `@{-1}` for `-`, `@{upstream}` for a merge with no operand at all,
# a commit id, a tag or another branch.
# It also prints "!\tindirect" when a command runs through eval, xargs, a shell's -c, `git pull`
# or a git alias, and "!\tredirect" when one names git's own repository options. Those are read
# word by word: a message, and what log.sh or notify.sh are given, is prose and decides neither.
scan() {
  local dir=$cwd w k g sub op moved=0 ind=0 red=0 mv=0 j prose prev nops story ctl sep
  local c=() extra=() refs=() dirs=() x
  for w in "${words[@]}"; do
    case $w in "$SEP"|"$SEP("|"$SEP)") sep=$w ;; *) c+=("$w"); continue ;; esac
    j=0; prose=0
    while [ "$j" -lt "${#c[@]}" ]; do
      case ${c[j]} in log.sh|notify.sh|*/log.sh|*/notify.sh) prose=1 ;; esac
      j=$((j + 1))
    done
    j=0; prev=''
    while [ "$j" -lt "${#c[@]}" ]; do
      w=${c[j]}; j=$((j + 1))
      if [[ $prev =~ ^(-[A-Za-z]*m|--message|--title|--body|--notes)$ ]]; then prev=''; continue; fi   # a message
      prev=$w
      if [[ $w =~ ^(-[A-Za-z]*m|--(message|title|body|notes)=) ]]; then continue; fi   # and one joined to its option
      case $w in
        eval|xargs|*/xargs|alias.*) ind=1 ;;
        switch|checkout|reset|rebase|worktree|stash|bisect|update-ref|symbolic-ref) mv=1 ;;
        sh|bash|zsh|dash|ksh|*/sh|*/bash|*/zsh|*/dash|*/ksh)
          if [[ ${c[j]:-} =~ ^-[A-Za-z]*c$ ]]; then ind=1; fi ;;
        --git-dir|--git-dir=*|--work-tree|--work-tree=*|GIT_DIR=*|GIT_WORK_TREE=*) red=1 ;;
        *[[:space:]]*)   # a quoted payload: read as text, unless it is prose
          if [ "$prose" = 0 ]; then
            if [[ $w =~ $indirect ]]; then ind=1; fi
            if [[ $w =~ $redirect ]]; then red=1; fi
          fi ;;
      esac
    done
    k=0
    while [ "$k" -lt "${#c[@]}" ]; do   # prefixes: keywords, assignments, command, env and the like
      case ${c[k]} in
        if|then|else|elif|do|while|until|'!'|'{'|command|exec|time|nohup|env|-*) k=$((k + 1)) ;;
        *=*) if [[ ${c[k]} =~ ^[A-Za-z_][A-Za-z0-9_]*= ]]; then k=$((k + 1)); else break; fi ;;
        *) break ;;
      esac
    done
    if [ "${c[k]:-}" = cd ] && [ -n "${c[k+1]:-}" ]; then dir=$(resolve "$dir" "${c[k+1]}"); c=(); fi
    # git, wherever it stands: `timeout 30 git …` and `sudo git …` run it all the same
    while [ "$k" -lt "${#c[@]}" ] && [ "${c[k]}" != git ] && [[ ${c[k]} != */git ]]; do k=$((k + 1)); done
    if [ "$k" -lt "${#c[@]}" ]; then
      g=$dir; k=$((k + 1))
      while [[ ${c[k]:-} == -* ]]; do
        case ${c[k]} in
          -C) g=$(resolve "$g" "${c[k+1]:-}"); k=$((k + 2)) ;;
          -c|--git-dir|--work-tree|--namespace) k=$((k + 2)) ;;
          *) k=$((k + 1)) ;;
        esac
      done
      sub=${c[k]:-}; k=$((k + 1)); op=0; nops=0; story=0; ctl=0; extra=(); refs=()
      case $sub in switch|checkout|reset|rebase|worktree|stash|bisect|update-ref|symbolic-ref) moved=1 ;; esac
      [ "$sub" != pull ] || ind=1
      while [ "$sub" = merge ] && [ "$k" -lt "${#c[@]}" ]; do
        w=${c[k]}; k=$((k + 1))
        case $w in   # a redirect is no operand, before `--` or after it
          [0-9]\>*|[0-9]\<*|\>*|\<*|\&\>*) if [[ $w == *[\<\>] ]]; then k=$((k + 1)); fi; continue ;;
        esac
        if [ "$op" = 0 ]; then
          case $w in
            --) op=1; continue ;;
            -m|-F|-s|-X|--message|--file|--strategy|--strategy-option|--into-name|--cleanup) k=$((k + 1)); continue ;;
            --abort|--continue|--quit) ctl=1; continue ;;
            -) w='@{-1}' ;;
            -*) continue ;;
          esac
        fi
        nops=$((nops + 1))
        case $w in
          *'$'*|*'`'*) printf '%s\t?%s\t%s\n' "$g" "$w" "$moved"; story=1 ;;
          pm/*|refs/heads/pm/*) printf '%s\t%s\t%s\n' "$g" "$w" "$moved"; story=1 ;;
          */pm/S[0-9]*) printf '%s\t?%s\t%s\n' "$g" "$w" "$moved"; story=1 ;;   # a remote's copy of a story
          *) extra+=("$w"); refs+=("$w") ;;
        esac
      done
      if [ "$story" = 1 ] && [ "${#extra[@]}" -gt 0 ]; then printf '%s\t+%s\t%s\n' "$g" "${extra[0]}" "$moved"; fi
      if [ "$story" = 0 ] && [ "${#refs[@]}" -gt 0 ]; then
        for x in "${refs[@]}"; do printf '%s\t=%s\t%s\n' "$g" "$x" "$moved"; done
      fi
      if [ "$sub" = merge ] && [ "$nops" = 0 ] && [ "$ctl" = 0 ]; then printf '%s\t=@{upstream}\t%s\n' "$g" "$moved"; fi
    fi
    c=()
    # a subshell's cd ends with it
    if [ "$sep" = "$SEP(" ]; then dirs+=("$dir")
    elif [ "$sep" = "$SEP)" ] && [ "${#dirs[@]}" -gt 0 ]; then
      dir=${dirs[${#dirs[@]}-1]}; unset "dirs[${#dirs[@]}-1]"
    fi
  done
  [ "$ind" = 0 ] || printf '!\tindirect\n'
  [ "$red" = 0 ] || printf '!\tredirect\n'
  [ "$mv" = 0 ] || printf '!\tmoved\n'
}
tokenize "$cmd"
indirect='(^|[^A-Za-z0-9_-])(eval|xargs|pull|(sh|bash|zsh|dash|ksh)[[:space:]]+-[A-Za-z]*c)([^A-Za-z0-9_-]|$)|alias\.'
# Allowed only when the cwd is not a bstack project and nothing in the text, quoted payloads
# included, could point git elsewhere.
elsewhere='(^|[^A-Za-z0-9_-])(cd|pushd|-C|--git-dir|--work-tree|GIT_DIR|GIT_WORK_TREE)([^A-Za-z0-9_-]|$)'
# git's own repository options and environment are not followed: refused on a story merge.
redirect='(^|[^A-Za-z0-9_-])(--git-dir|--work-tree|GIT_DIR|GIT_WORK_TREE)([^A-Za-z0-9_-]|$)'
found=$(scan)
targets=$(grep -v '^!' <<< "$found" | grep -v "$(printf '\t')=")
byref=$(grep "$(printf '\t')=" <<< "$found")
if [[ $cmd =~ pm/S[0-9]+-[0-9]+ ]] && [[ $found == *'!'$'\t'indirect* ]] && { bstack "$cwd" || [[ $cmd =~ $elsewhere ]]; }; then
  block "a story branch named through eval, sh -c, git pull or an alias; merge it with a plain git merge"
fi
if [ -z "$targets" ]; then
  # No operand found. A `git merge` that names a story after a substitution or a heredoc is one
  # the splitter above cannot follow (a quote inside the message ends its word early), so it is
  # refused where a bstack project may be involved instead of passing unchecked.
  gitmerge='(^|[^A-Za-z0-9_/.-])git([[:space:]]+-[^[:space:]]+([[:space:]]+[^-[:space:]][^[:space:]]*)?)*[[:space:]]+merge([[:space:]]|$)'
  if [[ $cmd =~ pm/S[0-9]+-[0-9]+ ]] && [[ $cmd =~ $gitmerge ]] \
     && [[ $cmd == *\$\(* || $cmd == *'<<'* || $cmd == *\`* ]] \
     && { bstack "$cwd" || [[ $cmd =~ $elsewhere ]]; }; then
    block "cannot read this merge: name the story branch before the message, and give the message with a plain -m or -F <file>"
  fi
  [ -n "$byref" ] || exit 0
fi
if [[ $found == *'!'$'\t'moved* ]]; then   # a HEAD-moving word anywhere in the call, whatever its position
  targets=$(printf '%s\n' "$targets" | awk 'BEGIN { FS = OFS = "\t" } NF { $3 = 1; print }')
  byref=$(printf '%s\n' "$byref" | awk 'BEGIN { FS = OFS = "\t" } NF { $3 = 1; print }')
fi

# Count the commits that only story branches hold: reachable from a pm/ branch or tag, here or
# on a remote, and from no other branch. Excluding the operand as well lowers the count exactly
# when it would bring in some of that work. A story that a remote's other branches already
# hold, as after a pull request merged, is not counted.
story_count() {
  local repo=$1 moved=$2; shift 2
  # After a checkout the current HEAD may be the very story about to be merged.
  [ "$moved" = 1 ] || set -- HEAD "$@"
  git -C "$repo" rev-list --count --branches='pm/*' --remotes='*/pm/*' --tags='pm/*' \
    --not --exclude='pm/*' --branches --exclude='*/pm/*' --remotes "$@" 2>/dev/null
}

# story_of <repo dir> <operand> <1 if HEAD moves first>: the local story branch that an operand
# means, as its full ref, or nothing when it is no story. An operand that is no story branch
# and would still bring in story work is refused here.
story_of() {
  local g=$1 op=$2 cur='' ups full before after
  if [ "$g" = "?" ]; then
    bstack "$cwd" && block "cannot tell which repository the merge of '$op' runs in; write the cd or -C path out"
    return 0
  fi
  git -C "$g" rev-parse --git-dir >/dev/null 2>&1 || return 0
  bstack "$g" || return 0
  if [ "$3" = 0 ]; then
    cur=$(git -C "$g" symbolic-ref --short -q HEAD)
    case $cur in pm/*) return 0 ;; esac
    case $op in "@{u}"|"@{upstream}")
      if [ -n "$cur" ] && [ "$(git -C "$g" config --get-all "branch.$cur.merge" 2>/dev/null | grep -c .)" -gt 1 ]; then
        block "this merge takes the upstream of $cur, which is several branches at once; name the one branch you merge"
      fi ;;
    esac
    full=$(git -C "$g" rev-parse --symbolic-full-name "$op" 2>/dev/null) || full=''
    case $full in
      refs/heads/pm/S[0-9]*) printf '%s' "$full"; return 0 ;;
      refs/remotes/*/pm/S[0-9]*) block "this merge takes '$op', which is ${full#refs/remotes/}, a remote's copy of a story; merge the local pm/<story> branch by name" ;;
    esac
  elif [[ $op == *'@{'* ]]; then   # HEAD moves first, so what the operand means is not known yet
    ups=$(git -C "$g" config --get-regexp '^branch\..*\.merge$' 2>/dev/null)
    if [[ $op == *'@{-'* ]] || grep -qE ' (refs/heads/)?pm/S[0-9]' <<< "$ups"; then
      block "a merge of '$op' after a command that moves HEAD, where it may mean a story branch; name what you merge"
    fi
    return 0
  fi
  # Whatever else it names: a commit id, a tag, another branch, FETCH_HEAD.
  if [ "$op" = FETCH_HEAD ] && [[ $cmd =~ (^|[^A-Za-z0-9_-])fetch([^A-Za-z0-9_-]|$) ]]; then
    block "FETCH_HEAD after a fetch in the same call is not known yet; fetch first, then merge in a separate call"
  fi
  if ! git -C "$g" rev-parse -q --verify "$op^{commit}" >/dev/null 2>&1; then
    # no upstream, no previous branch: git refuses that itself. Only the three forms scan() writes.
    case $op in "@{u}"|"@{upstream}"|"@{-1}") return 0 ;; esac
    block "cannot read what '$op' is in this repository; if an earlier command in the call fetches or makes it, merge in a separate call"
  fi
  if ! before=$(story_count "$g" "$3") || ! after=$(story_count "$g" "$3" "$op^{commit}"); then
    block "cannot read the history of '$op'; merge the local pm/<story> branch by name"
  fi
  [ "$before" = "$after" ] || block "'$op' brings in story work; merge the local pm/<story> branch by name"
}
while IFS=$'\t' read -r gd b mv; do
  [ -n "$gd" ] || continue
  r=$(story_of "$gd" "${b#=}" "$mv") || exit 2
  [ -z "$r" ] || targets=$(printf '%s\n%s\t%s\t%s' "$targets" "$gd" "$r" "$mv" | grep -v '^$')
done <<< "$byref"
[ -n "$targets" ] || exit 0
if [[ $found == *'!'$'\t'redirect* ]]; then
  block "a story merge with --git-dir, --work-tree, GIT_DIR or GIT_WORK_TREE; use cd or -C to name the repository"
fi

diff_covers() { # diff_covers <label> <sha> <remedy>: as covers, but a clean merge of the base is allowed
  local sha=$2 c p1 p2 t extra revs names
  [[ $sha =~ ^[0-9a-f]{40}([0-9a-f]{24})?$ ]] && [ "$(git -C "$g" cat-file -t "$sha" 2>/dev/null)" = commit ] \
    || block "$id: the $1 record '$sha' is not a commit id in this repository"
  git -C "$g" merge-base --is-ancestor "$sha" "$head" 2>/dev/null \
    || block "$id: the $1 sha $sha is not on $br; $3 $head"
  revs=$(git -C "$g" rev-list --first-parent "$sha..$head" 2>/dev/null) || block "$id: cannot read the history of $br after $sha"
  for c in $revs; do
    read -r _ p1 p2 _ <<< "$(git -C "$g" rev-list --parents -n 1 "$c")"
    if [ -n "${p2:-}" ] && git -C "$g" merge-base --is-ancestor "$p2" HEAD \
       && t=$(git -C "$g" merge-tree --write-tree "$p1" "$p2" 2>/dev/null | head -1) \
       && [ "$t" = "$(git -C "$g" rev-parse "$c^{tree}")" ]; then continue; fi
    names=$(git -C "$g" diff-tree --no-commit-id --no-renames --name-only -r "${p1:-$c}" "$c" 2>/dev/null) || block "$id: cannot read what $c changes on $br"
    extra=$(printf '%s\n' "$names" | grep -v '^$' | grep -vE "$RECORD_RE" | head -3 | oneline)
    [ -z "$extra" ] || block "$id: $1 passed at $sha, but a later commit on $br changes $extra; $3 $head"
  done
}

waived() { # waived <role word>: the plan's ## Waivers has a row whose `what` names that role and this story
  # together: a cell that lists several, "verifier for S1-3, writer for S1-4", is read a clause at a
  # time, and a clause that names two stories waives for neither
  local rows   # captured first: in a pipe, a writer cut short by grep -q would decide the status
  rows=$(git -C "$g" show HEAD:docs/plan.md 2>/dev/null | awk '$0 == "## Waivers" { f = 1; next } /^## / { f = 0 } f' \
    | grep '^|' | awk -F'|' '{
        n = split($2, c, /[,;]/)
        for (i = 1; i <= n; i++) { t = c[i]; if (gsub(/S[0-9]+-[0-9]+/, "&", t) <= 1) print c[i] }
      }' | grep -i "$1")
  grep -qiE "(^|[^0-9A-Za-z-])$id([^0-9]|$)|all stories" <<< "$rows"
}

covers() { # covers <label> <sha>: a full commit id on the head, and nothing after it but PM records
  local sha=$2 extra names
  [[ $sha =~ ^[0-9a-f]{40}([0-9a-f]{24})?$ ]] \
    || block "$id: the $1 record '$sha' is not a full commit id; record the sha it ran at"
  [ "$(git -C "$g" cat-file -t "$sha" 2>/dev/null)" = commit ] \
    || block "$id: the $1 sha $sha is not a commit in this repository"
  git -C "$g" merge-base --is-ancestor "$sha" "$head" 2>/dev/null \
    || block "$id: the $1 sha $sha is not on $br; run it again on the head $head"
  names=$(git -C "$g" log --format= --name-only --no-renames --first-parent --diff-merges=first-parent "$sha..$head" 2>/dev/null) \
    || block "$id: cannot read the history of $br after $sha"
  extra=$(printf '%s\n' "$names" | grep -v '^$' | grep -vE "$RECORD_RE" | sort -u | head -3 | oneline)
  [ -z "$extra" ] || block "$id: $1 ran at $sha, but later commits on $br change $extra; run it again on $head"
}

check() { # check <repo dir> <operand as written> <1 if an earlier command in the call moves HEAD>
  local asw=$2
  g=$1 br=${asw#refs/heads/}
  [ "$g" != "?" ] || block "cannot tell which repository the merge of $br runs in; write the cd or -C path out"
  git -C "$g" rev-parse --git-dir >/dev/null 2>&1 || block "$g is not a git repository; check the cd or -C path"
  bstack "$g" || return 0   # not a bstack project
  [ "$3" = 1 ] && block "a story merge after a command that moves HEAD; switch, then merge in a separate call"
  local cur story file meta tags exec gates ver rev wri extra plan phase size cap need rounds capn names appr reduced
  cur=$(git -C "$g" symbolic-ref --short -q HEAD)
  case $cur in pm/*) return 0 ;; esac   # bringing a story branch up to date is not a story merge
  appr=$(git -C "$g" show HEAD:docs/approval.json 2>/dev/null | tr -d '\n' | sed -nE 's/.*"status" *: *"([^"]*)".*/\1/p')
  [ "$appr" = approved ] || block "docs/approval.json says '${appr:-nothing}', not 'approved': a story merges only under a signed-off plan"
  case $br in
    "?"*) block "cannot read the merge operand '${br#?}'; write the branch name out, as the local pm/<story> branch" ;;
    "+"*) block "a story merge that also names '${br#+}': a story merges alone, so that what was gated is all that comes in" ;;
  esac
  head=$(git -C "$g" rev-parse -q --verify "refs/heads/$br^{commit}") || block "no local branch $br"
  [ "$(git -C "$g" rev-parse -q --verify "$asw^{commit}" 2>/dev/null)" = "$head" ] \
    || block "'$asw' does not mean the local branch $br here (a tag of the same name?); remove the other, or merge refs/heads/$br"
  id=$(printf '%s' "${br#pm/}" | grep -oE '^S[0-9]+-[0-9]+')
  [ -n "$id" ] || block "$br does not name a story (pm/S<sprint>-<n>-<slug>)"
  story=$(git -C "$g" ls-tree --full-tree --name-only HEAD docs/stories/ | grep -E "^docs/stories/$id-[^/]*\.md$")
  [ -n "$story" ] || block "no docs/stories/$id-*.md committed on $cur"
  if [ "$(grep -c . <<< "$story")" -gt 1 ]; then   # two records with one id: the branch's own name decides
    grep -qxF "docs/stories/${br#pm/}.md" <<< "$story" \
      || block "$id: $(grep -c . <<< "$story") files under docs/stories/ start with $id-, and none is ${br#pm/}.md; a story id is used once in a repository"
    story=docs/stories/${br#pm/}.md
  fi
  file=$(git -C "$g" show "HEAD:$story")
  appr=$(grep -m1 '^Replaced by:' <<< "$file")
  [ -z "$appr" ] || block "$id was replaced ($appr); merge the story that replaced it"
  meta=$(printf '%s\n' "$file" | grep -m1 'pm-meta:' | sed -nE 's/.*pm-meta: *(\{[^}]*\}).*/\1/p')
  tags=$(printf '%s' "$meta" | sed -nE 's/.*"tags": *\[([^]]*)\].*/\1/p')
  exec=$(printf '%s\n' "$file" | grep -m1 'pm-exec:')
  [ -n "$exec" ] || block "$story has no pm-exec line committed on $cur"
  gates=$(printf '%s' "$exec" | sed -nE 's/.*"gates": *"([^"]*)".*/\1/p')
  ver=$(printf '%s' "$exec" | sed -nE 's/.*"verifier": *"([^"]*)".*/\1/p')
  rev=$(printf '%s' "$exec" | sed -nE 's/.*"review": *"([^"]*)".*/\1/p')
  wri=$(printf '%s' "$exec" | sed -nE 's/.*"writer": *"([^"]*)".*/\1/p')
  rounds=$(printf '%s' "$exec" | sed -nE 's/.*"rounds": *([0-9]+).*/\1/p')

  # What the plan's phase asks of a story; a plan with no Phase line asks for everything, and
  # a small or medium plan for the gates and the review, except in a poc, which keeps the poc's
  # gates alone. Size is `full`, `medium` or `small` as a whole word: `small-scale` in some
  # other line is none of them.
  # Only the lines under ## Delivery count, with or without backticks round the value.
  plan=$(git -C "$g" show HEAD:docs/plan.md 2>/dev/null | awk '/^## Delivery[ \t]*$/ { f = 1; next } /^##? / { f = 0 } f')
  # A value is one of the words the template gives, whole: `poc-like` is no phase.
  # shellcheck disable=SC2016  # the backticks are literal Markdown
  phase=$(sed -nE 's/^- Phase:[[:space:]]*`?(poc|demo|mvp|prod|expansion)`?([^a-z-].*)?$/\1/p' <<< "$plan" | sort -u)
  # shellcheck disable=SC2016
  size=$(sed -nE 's/^- Size:[[:space:]]*`?(full|medium|small)`?([^a-z-].*)?$/\1/p' <<< "$plan" | sort -u)
  # shellcheck disable=SC2016
  cap=$(sed -nE 's/^- At the cap:[[:space:]]*`?(ask|one more|carry)`?([^a-z-].*)?$/\1/p' <<< "$plan" | sort -u)
  case "$phase$size$cap" in *$'\n'*) block "docs/plan.md ## Delivery gives Phase, Size or At the cap twice, with two values; keep one line of each" ;; esac
  case $phase in poc) need='' ;; demo) need=review ;; *) need='review verifier writer' ;; esac
  case $size in small|medium) reduced=1 ;; *) reduced=0 ;; esac
  if [ "$reduced" = 1 ] && [ -n "$need" ]; then need=review; fi
  capn=3; if [ "$phase" = demo ] || [ "$reduced" = 1 ]; then capn=1; fi

  case $gates in
    "PASS "*) covers gates "${gates#PASS }" ;;
    *) block "$id: pm-exec has no 'gates: PASS <sha>' (has '${gates:-nothing}'); run the gates on the merged tree, record the sha, commit" ;;
  esac
  case " $need " in *' verifier '*)
    case $ver in
      "PASS "*) covers verifier "${ver#PASS }" ;;
      WAIVED) waived verifier || block "$id: verifier WAIVED, but docs/plan.md ## Waivers has no verifier row for $id" ;;
      *) block "$id: pm-exec has no 'verifier: PASS <sha>' (has '${ver:-nothing}')" ;;
    esac ;;
  esac
  case " $need " in *' review '*)
    case $rev in
      "PASS "*) diff_covers review "${rev#PASS }" "review the head" ;;
      "CARRIED "*)
        [ "$cap" = carry ] || block "$id: review CARRIED, but docs/plan.md does not say 'At the cap: carry' (has '${cap:-nothing}')"
        [ "${rounds:-0}" -ge "$capn" ] || block "$id: review CARRIED after ${rounds:-0} fix rounds, and the cap is $capn; carry only at the cap"
        diff_covers review "${rev#CARRIED }" "review the head" ;;
      *) block "$id: pm-exec has no 'review: PASS <sha>' (has '${rev:-nothing}'); record the reviewed head" ;;
    esac ;;
  esac
  case " $need " in *' writer '*)
    case $wri in
      "PASS "*) diff_covers writer "${wri#PASS }" "dispatch the technical writer on the head" ;;
      WAIVED) waived writer || block "$id: writer WAIVED, but docs/plan.md ## Waivers has no technical writer row for $id" ;;
      *) block "$id: pm-exec has no 'writer: PASS <sha>' (has '${wri:-nothing}'); dispatch the technical writer on the head (loop.md step 8)" ;;
    esac ;;
  esac
  names=$(git -C "$g" diff --no-renames --name-only "$head...HEAD" 2>/dev/null) || block "$id: cannot compare $cur with $br"
  extra=$(printf '%s\n' "$names" | grep -v '^$' | grep -vE "$TARGET_RE" | head -3 | oneline)
  [ -z "$extra" ] || block "$cur changed $extra since $br last merged it; merge $cur into $br, gate again"
  if [ "$(git -C "$g" show HEAD:docs/gate.txt 2>/dev/null | awk 'NR==1{print $1}')" = FAIL ] \
     && ! grep -q '"fixes-gate"' <<< "$tags"; then
    block "the integration gate is red (docs/gate.txt: FAIL); only a story tagged fixes-gate may merge"
  fi
}

if [ "$(printf '%s\n' "$targets" | cut -f2 | grep -v '^[?+]' | sed 's|^refs/heads/||' | sort -u | wc -l)" -gt 1 ]; then
  while IFS=$'\t' read -r gd _; do
    if [ "$gd" = "?" ] || bstack "$gd"; then
      block "one story per merge: integrate them one at a time, each gated on the new tip"
    fi
  done <<< "$targets"
fi
while IFS=$'\t' read -r gd b mv; do [ -z "$gd" ] || check "$gd" "$b" "$mv"; done <<< "$targets"
exit 0
