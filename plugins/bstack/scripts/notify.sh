#!/usr/bin/env bash
# notify.sh "<message>": send one line to every channel in the user's notify file, so a role can
# reach the user when work stops on them. notify.sh --check: count the channels and send nothing.
# The file is the user's own and sits outside every repository: $BSTACK_NOTIFY_FILE, else
# ${XDG_CONFIG_HOME:-$HOME/.config}/bstack/notify. One channel a line; blank lines and lines that
# start with # are skipped:
#   json <field> <url>   POST {"<field>":"<message>"} as application/json
#   text <url>           POST the message as the body, text/plain
#   run <command>        run the command through sh with the message as its last argument
# Exit 0 when at least one channel took the message, 3 when no channel is set (the caller then
# uses the host's own notification), 1 when every channel failed, 2 on bad usage. A channel is
# named by its line number and kind, never by its URL. Bash 3.2 compatible.
set -uo pipefail
die() { printf 'notify.sh: %s\n' "$1" >&2; exit 2; }
[ "$#" -eq 1 ] || die "expected one argument, the message or --check (got $#)"
file=${BSTACK_NOTIFY_FILE:-${XDG_CONFIG_HOME:-$HOME/.config}/bstack/notify}
check=0; msg=''; esc=''
if [ "$1" = --check ]; then check=1
else
  [ -n "$1" ] || die "message is empty"
  case $1 in *$'\n'*) die "message contains a newline" ;; esac
  msg=$(printf '%s' "$1" | tr -d '\000-\037')
  esc=${msg//\\/\\\\}; esc=${esc//\"/\\\"}
fi
none() { printf 'notify.sh: no channel is set in %s\n' "$file" >&2; exit 3; }
[ -r "$file" ] || none

post() { # post <content type> <url>, the body on stdin: never on the command line, where @ reads a file
  command -v curl >/dev/null 2>&1 || return 1
  curl -fsS --max-time 15 -o /dev/null -H "Content-Type: $1" --data-binary @- -- "$2" 2>/dev/null
}
channels=0; sent=0; n=0
while IFS= read -r line || [ -n "$line" ]; do
  n=$((n + 1)); line=${line%$'\r'}
  case $line in ''|'#'*) continue ;; esac
  # blanks and tabs part the fields, however many; what follows them stays as written
  kind=${line%%[ $'\t']*}; rest=${line#"$kind"}; field=''; url=''
  [ -z "$rest" ] && rest=$line || rest=${rest#"${rest%%[! $'\t']*}"}
  case $kind in
    json) field=${rest%%[ $'\t']*}; url=${rest#"$field"}
      [ -z "$url" ] && url=$rest || url=${url#"${url%%[! $'\t']*}"}
      if ! [[ $field =~ ^[A-Za-z_][A-Za-z0-9_]*$ ]] || [ "$url" = "$rest" ] || [ -z "$url" ]; then
        printf 'notify.sh: line %s: json needs a field name and a URL\n' "$n" >&2; continue
      fi ;;
    text) url=$rest ;;
    run) ;;
    *) printf 'notify.sh: line %s: not a json, text or run channel\n' "$n" >&2; continue ;;
  esac
  if [ "$rest" = "$line" ] || [ -z "$rest" ]; then
    printf 'notify.sh: line %s: %s has nothing after it\n' "$n" "$kind" >&2; continue
  fi
  channels=$((channels + 1))
  [ "$check" = 1 ] && continue
  ok=1
  case $kind in
    json) printf '{"%s":"%s"}' "$field" "$esc" | post 'application/json' "$url" || ok=0 ;;
    text) printf '%s' "$msg" | post 'text/plain; charset=utf-8' "$url" || ok=0 ;;
    run) sh -c "$rest \"\$1\"" notify "$msg" </dev/null >/dev/null 2>&1 || ok=0 ;;   # never the notify file on its stdin
  esac
  if [ "$ok" = 1 ]; then sent=$((sent + 1)); else printf 'notify.sh: line %s (%s) failed\n' "$n" "$kind" >&2; fi
done < "$file"

[ "$channels" -gt 0 ] || none
if [ "$check" = 1 ]; then printf '%s channels in %s\n' "$channels" "$file"; exit 0; fi
[ "$sent" -gt 0 ] || exit 1
printf 'sent to %s of %s channels\n' "$sent" "$channels"
