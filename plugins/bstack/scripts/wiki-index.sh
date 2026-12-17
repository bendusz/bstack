#!/usr/bin/env bash
# wiki-index.sh [--replace] [<home repo>]: write wiki/index.md from the pages beside it, so
# that no one keeps the index by hand. Without a folder it takes the repository it is run in.
# A page is wiki/<topic>.md. Its title is its first "# " line, else its file name, and its line
# in the index is the paragraph under that title. A paragraph that opens "Contract:",
# "Standard:", "Glossary:" or "Lesson:" puts the page under that heading and gives up the
# word. Any other page goes under "Other", and the script names it.
# An index that lacks this script's mark was kept by hand, unless it holds nothing but headings
# and placeholders. It is left as it is, exit 1, so that its lines can go into the pages first;
# --replace writes over it.
# Writes nothing when the index is already right. Never stages or commits.
set -euo pipefail
export LC_ALL=C   # one order of pages on every machine
die() { printf 'wiki-index.sh: %s\n' "$1" >&2; exit 2; }
usage='usage: wiki-index.sh [--replace] [<home repo>]'

replace=0
if [ "${1:-}" = --replace ]; then replace=1; shift; fi
[ "$#" -le 1 ] || die "$usage"
if [ "$#" -eq 1 ]; then
  case $1 in -*) die "$usage" ;; esac
  [ -d "$1" ] || die "no folder $1"
  top=$1
else
  top=$(git rev-parse --show-toplevel 2>/dev/null) || die "not inside a repository: name the home repo"
fi
wiki=$top/wiki; index=$wiki/index.md
mark='Written by wiki-index.sh'

if [ -f "$index" ] && [ "$replace" -eq 0 ] && ! grep -qF "$mark" "$index"; then
  # Someone wrote it. Only a skeleton holds nothing to lose: blank lines, headings, comments and
  # lines whose link still has a placeholder between angle brackets, as in `[<page>](<file>.md)`.
  # Any other line may be a note, or a link in a form this script does not read.
  kept=$(grep -vE '^[[:space:]]*$|^#|^[[:space:]]*<!--.*-->[[:space:]]*$|\[<[^]]*>\]\(<[^)]*>[^)]*\)' "$index" || true)
  if [ -n "$kept" ]; then
    printf '%s\n' "wiki-index.sh: wiki/index.md was kept by hand and is left as it is, because writing it anew would lose its lines. Put each line into its page first, as the line under the page's title: \"<Contract|Standard|Glossary|Lesson>: <the line>\". Then run wiki-index.sh --replace." >&2
    exit 1
  fi
fi

# row <page>: "<kind> TAB <file> TAB <title> TAB <line>"
row() {
  F=${1##*/} awk '
    { sub(/\r$/, ""); gsub(/\t/, " ") }
    NR == 1 && $0 == "---" { fm = 1; next }
    fm { if ($0 == "---" || $0 == "...") fm = 0; next }
    st == 3 { next }
    /^ *$/ { if (st == 2) st = 3; next }
    st == 0 && /^# / { title = substr($0, 3); st = 1; next }
    /^#+ / { st = 3; next }
    { sub(/^ +/, ""); sub(/ +$/, ""); line = (st == 2 ? line " " : "") $0; st = 2 }
    END {
      file = ENVIRON["F"]; kind = "other"; low = tolower(line)
      n = split("contract standard glossary lesson", k, " ")
      for (i = 1; i <= n; i++) if (index(low, k[i] ":") == 1) {
        kind = k[i]; line = substr(line, length(k[i]) + 2); sub(/^ +/, "", line); break
      }
      sub(/^ +/, "", title); sub(/ +$/, "", title); gsub(/[][]/, "", title)
      if (title == "") { title = file; sub(/\.md$/, "", title) }
      if (file ~ /[ ()]/) file = "<" file ">"
      printf "%s\t%s\t%s\t%s\n", kind, file, title, line
    }' "$1"
}
heading() {
  case $1 in
    contract) printf 'Contracts between products' ;;
    standard) printf 'Standards' ;;
    glossary) printf 'Glossary' ;;
    lesson) printf 'Lessons' ;;
    *) printf 'Other' ;;
  esac
}

rows=''; pages=0
for p in "$wiki"/*.md; do
  [ -f "$p" ] && [ "$p" != "$index" ] || continue
  rows+=$(row "$p")$'\n'; pages=$((pages + 1))
done

out=$(
  printf '# Wiki\n\nWhat holds across the products of this home repo, one line per page.\n'
  printf '<!-- %s from the line under each page'"'"'s title. Change the page and run it again: never edit this file. -->\n' "$mark"
  for k in contract standard glossary lesson other; do
    sec=$(awk -F'\t' -v k="$k" '$1 == k { print "- [" $3 "](" $2 ")" ($4 == "" ? "" : ": " $4) }' <<< "$rows")
    [ -z "$sec" ] || printf '\n## %s\n%s\n' "$(heading "$k")" "$sec"
  done
)

if [ -f "$index" ] && [ "$(cat "$index")" = "$out" ]; then
  did=unchanged
else
  mkdir -p "$wiki"
  printf '%s\n' "$out" > "$index"
  did=written
fi
printf 'wiki/index.md: %s pages, %s\n' "$pages" "$did"
loose=$(awk -F'\t' '$1 == "other" { printf "%s%s", (n++ ? ", " : ""), $2 }' <<< "$rows")
[ -z "$loose" ] || printf 'under Other, for want of a line that opens Contract:, Standard:, Glossary: or Lesson: under the title: %s\n' "$loose"
