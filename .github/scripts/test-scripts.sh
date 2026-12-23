#!/usr/bin/env bash
# test-scripts.sh: regression tests for the plugin's scripts in plugins/bstack/scripts/.
# Builds throwaway repositories under a temp directory. Every token below is fake and is put
# together at run time, so this file never contains one and never trips the scan itself.
# shellcheck disable=SC2016  # single-quoted $1 and backticks are for the child shell and Markdown
set -uo pipefail
root=$(cd "$(dirname "$0")/../.." && pwd)
scan=$root/plugins/bstack/scripts/scan-secrets.sh
logsh=$root/plugins/bstack/scripts/log.sh
guard=$root/plugins/bstack/scripts/merge-guard.sh
ledger=$root/plugins/bstack/scripts/ledger.sh
hygiene=$root/plugins/bstack/scripts/hygiene.sh
opsguard=$root/plugins/bstack/scripts/ops-guard.sh
notify=$root/plugins/bstack/scripts/notify.sh
wikiindex=$root/plugins/bstack/scripts/wiki-index.sh
fails=0; n=0
work=$(mktemp -d "${TMPDIR:-/tmp}/bstack-test.XXXXXX") || exit 2
trap 'rm -rf "$work"' EXIT

# expect <name> <wanted exit> <wanted output substring or ""> <command...>
expect() {
  local name=$1 want=$2 sub=$3 out st; shift 3
  n=$((n + 1))
  out=$("$@" 2>&1); st=$?
  if [ "$st" -ne "$want" ]; then
    fails=$((fails + 1)); printf 'FAIL %s: exit %s, wanted %s\n%s\n' "$name" "$st" "$want" "$out"
  elif [ -n "$sub" ] && ! grep -qF -- "$sub" <<< "$out"; then
    fails=$((fails + 1)); printf 'FAIL %s: output lacks "%s"\n%s\n' "$name" "$sub" "$out"
  else
    printf 'ok   %s\n' "$name"
  fi
}
commit() { git add -A && git commit -q -m "$1"; }
branch() { git switch -q -c "$1" "${2:-main}"; }

aws="AKIA""ABCDEFGHIJKLMNOP"
jwt="eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9"".eyJzdWIiOiIxMjM0NTY3ODkwIn0"".sig"
skk="sk""-ant-api03-abcdefghijklmnopqrstuvwxyz"
stripe="sk""_live_""4eC39HqLyjWDarjtT1zdp7dc"
gitlab="glpat""-abcdefghij0123456789"
npmt="npm""_abcdefghijklmnopqrstuvwxyz0123456789"
pypi="pypi""-AgEIcHlwaS5vcmc""abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ"
sendgrid="SG"".abcdefghijklmnopqrstuv"".abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQ"

cd "$work" && git init -q -b main repo && cd repo || exit 2
git config user.name test && git config user.email test@example.invalid
echo hello > a.txt && commit init
base=$(git rev-parse HEAD)

# --- range scans ---
branch clean; echo more >> a.txt; commit clean
expect "clean range" 0 "" bash "$scan" main..clean

branch removed; echo "key=$aws" > cfg.env; commit add; git rm -q cfg.env; commit rm
expect "a key removed in a later commit still blocks" 1 "cfg.env:1 aws-access-key" bash "$scan" main..removed
expect "the block names the mode and the allowlist" 1 "merge blocked" bash "$scan" main..removed
n=$((n + 1))
sout=$(bash "$scan" main..removed 2>&1)   # captured first: under pipefail the scan's exit 1 would decide
if grep -qF "$aws" <<< "$sout"; then
  fails=$((fails + 1)); echo "FAIL the hit output contains the value"
else echo "ok   the hit output omits the value"; fi

i=0
for t in "$stripe:stripe-key" "$gitlab:gitlab-token" "$npmt:npm-token" "$pypi:pypi-token" \
  "$sendgrid:sendgrid-key" "$skk:sk-api-key" "$jwt:jwt"; do
  i=$((i + 1)); branch "fmt$i"; echo "v=${t%:*}" > "f$i.env"; commit "fmt$i"
  expect "format ${t##*:}" 1 "f$i.env:1 ${t##*:}" bash "$scan" "main..fmt$i"
done

branch ident; echo "id = task-abcdefghijklmnopqrstuvwxyz0123" > ids.txt; commit ident
expect "an identifier containing sk- passes" 0 "" bash "$scan" main..ident

branch u16; printf 'k=%s\n' "$skk" | iconv -f utf-8 -t utf-16le > u16.txt; commit u16
expect "a UTF-16 file is read" 1 "u16.txt:1 sk-api-key" bash "$scan" main..u16

branch msg; echo z >> a.txt; commit "deploy with $aws"
expect "a commit message is scanned" 1 "(commit message):1 aws-access-key" bash "$scan" main..msg

# --- allowlist ---
branch fixture; mkdir -p "test/fix tures"; echo "t = '$jwt'" > "test/fix tures/jwt.txt"; commit fixture
expect "a fixture blocks without an allowlist line" 1 "jwt" bash "$scan" main..fixture
echo "jwt test/*" > .scan-secrets-allow; commit "allow on the story branch"
expect "a story branch cannot allow its own hit" 1 "jwt" bash "$scan" main..fixture
git switch -q main; printf '# fixtures\njwt test/*\n' > .scan-secrets-allow; commit "allow jwt fixtures"
expect "the base's allowlist line lets it pass" 0 "1 hit(s) allowed" bash "$scan" main..fixture
printf '# fixtures\njwt test/*' > .scan-secrets-allow; commit "the same line with no newline after it"
expect "an allowlist line with no newline after it still counts" 0 "1 hit(s) allowed" bash "$scan" main..fixture
branch wrongname; mkdir -p test; echo "k=$aws" > test/aws.txt; commit wrongname
expect "an allowlist line covers only its pattern" 1 "aws-access-key" bash "$scan" main..wrongname

# --- merges ---
git switch -q main; echo "legacy $aws" > legacy.txt; commit "a hit already on main"
branch story "$base"; echo story > story.txt; commit story
git merge -q --no-edit main
expect "a merge of main does not re-report main's hit" 0 "" bash "$scan" main..story
branch evil "$base"; echo e > e.txt; commit e
git merge -q --no-commit --no-ff main >/dev/null 2>&1; echo "new $aws" > sneaked.txt; commit "evil merge"
expect "a secret added in a merge commit blocks" 1 "sneaked.txt:1 aws-access-key" bash "$scan" main..evil

# --- usage ---
expect "no argument is an error" 2 "usage" bash "$scan"
expect "a single ref is an error" 2 "usage" bash "$scan" main
expect "a bad range is an error" 2 "bad range" bash "$scan" nosuch..main

# --- pre-push hook ---
git init -q --bare -b main ../remote.git && git remote add origin ../remote.git
cp "$scan" .git/hooks/pre-push && chmod 755 .git/hooks/pre-push
expect "push: the first commit goes out as the default branch" 0 "" git push -q origin "$base:refs/heads/main"
expect "push: a clean branch goes out" 0 "" git push -q origin clean
expect "push: a key in history blocks" 1 "push blocked" git push -q origin removed
git switch -q main
expect "push: a hit blocks" 1 "legacy.txt:1 aws-access-key" git push -q origin main:refs/heads/legacy
printf 'aws-access-key legacy.txt\n' >> .scan-secrets-allow
expect "push: a work tree allowlist line is ignored" 1 "legacy.txt:1 aws-access-key" git push -q origin main:refs/heads/legacy
commit "allow legacy on the pushed branch"
expect "push: a branch cannot allow its own hit" 1 "legacy.txt:1 aws-access-key" git push -q origin main:refs/heads/legacy
branch allowonly "$base"; printf 'aws-access-key legacy.txt\n' > .scan-secrets-allow; commit "allow legacy"
expect "push: the allowlist itself reaches the default branch" 0 "" git push -q origin allowonly:refs/heads/main
git switch -q main
expect "push: the default branch's allowlist is honoured" 0 "allowed" git push -q origin main:refs/heads/legacy
git worktree add -q ../wt -b wtb "$base"
( cd ../wt && echo "k=$aws" > w.env && git add w.env && git commit -q -m w )
expect "push: the hook runs from a linked worktree" 1 "w.env:1 aws-access-key" git -C ../wt push -q origin wtb

# A hook manager owns pre-push through core.hooksPath. Calling the installed copy, as the husky
# recipe does, keeps the scan; a manager hook without the call lets the push out unscanned.
mkdir -p ../managed && git config core.hooksPath ../managed
cat > ../managed/pre-push <<'HOOK'
#!/usr/bin/env sh
bash "$(git rev-parse --git-common-dir)/hooks/pre-push" "$@"
HOOK
chmod 755 ../managed/pre-push
expect "push: a manager hook that calls the copy blocks" 1 "w.env:1 aws-access-key" git -C ../wt push -q origin wtb:managed
printf '#!/usr/bin/env sh\nexit 0\n' > ../managed/pre-push
expect "push: a manager hook without the call skips the scan" 0 "" git -C ../wt push -q origin wtb:skipped
git config --unset core.hooksPath

# --- merge-guard.sh ---
# hook <cwd> <command> [env...]: feed the guard a PreToolUse payload, as Claude Code does.
hook() {
  local c=$1 s=$2; shift 2
  s=${s//\\/\\\\}; s=${s//\"/\\\"}
  printf '{"hook_event_name":"PreToolUse","tool_name":"Bash","cwd":"%s","tool_input":{"command":"%s"}}' "$c" "$s" \
    | env "$@" bash "$guard"
}
hookraw() { # hookraw <cwd> <JSON-encoded command, escapes as given>
  printf '{"tool_name":"Bash","cwd":"%s","tool_input":{"command":"%s"}}' "$1" "$2" | bash "$guard"
}
exec_line() { # exec_line <gates> <verifier> [review] [writer], both default the gates value: rewrite S1-1's pm-exec, commit on main
  git switch -q main
  sed -i.bak "s|<!-- pm-exec:.*|<!-- pm-exec: {\"status\":\"verified\",\"rounds\":0,\"gates\":\"$1\",\"review\":\"${3:-$1}\",\"verifier\":\"$2\",\"writer\":\"${4:-$1}\"} -->|" docs/stories/S1-1-a.md
  rm -f docs/stories/S1-1-a.md.bak; commit "state: $1 / $2"
}
cd "$work" && git init -q -b main mg && cd mg || exit 2
git config user.name test && git config user.email test@example.invalid
mkdir -p docs/stories src && echo '{"status":"approved"}' > docs/approval.json
printf '# Plan\n\n## Waivers\n| what | why | date | who | cost seen so far |\n|---|---|---|---|---|\n\n## Sign-off\n' > docs/plan.md
printf '# S1-1: a\n<!-- pm-meta: {"touches":["src/"]} --> <!-- "fixes-gate" -->\n\n## Execution\n<!-- pm-exec: {"status":"claimed","rounds":0} -->\n' > docs/stories/S1-1-a.md
echo base > src/a.txt && commit init
mg=$PWD
branch pm/S1-1-a; echo built >> src/a.txt; commit build; head1=$(git rev-parse HEAD)
git switch -q main
M="git merge --no-ff pm/S1-1-a"
expect "guard: other commands pass" 0 "" hook "$mg" "git status"
expect "guard: no gates record blocks" 2 "no 'gates: PASS" hook "$mg" "$M"
byname="brings in story work; merge the local pm/<story> branch by name"
short=$(git rev-parse --short "$head1")
expect "guard: a story tip by sha blocks" 2 "$byname" hook "$mg" "git merge $head1"
expect "guard: a short story sha blocks" 2 "$byname" hook "$mg" "git merge $short"
expect "guard: an expression on a story sha blocks" 2 "$byname" hook "$mg" "git merge $short^0"
expect "guard: a story sha after cd blocks" 2 "$byname" hook "$work" "cd mg && git merge $head1"
expect "guard: a story sha with -C blocks" 2 "$byname" hook "$work" "git -C mg merge $head1"
expect "guard: a story sha as the message passes" 0 "" hook "$mg" "git merge -m $head1 main"
expect "guard: a sha already in HEAD passes" 0 "" hook "$mg" "git merge $(git rev-parse main)"
git tag rc-try "$head1"
expect "guard: a tag on story work blocks" 2 "$byname" hook "$mg" "git merge rc-try"
git tag -d rc-try > /dev/null
expect "guard: a name git cannot resolve yet blocks" 2 "cannot read what 'no-such-ref' is" hook "$mg" "git fetch origin && git merge no-such-ref"
expect "guard: a merge with no upstream is git's to refuse" 0 "" hook "$mg" "git merge"
expect "guard: any other @{ name git cannot resolve blocks" 2 "cannot read what 'rc-try@{1}' is" hook "$mg" "git merge rc-try@{1}"
expect "guard: FETCH_HEAD after a fetch in the same call blocks" 2 "FETCH_HEAD after a fetch" hook "$mg" "git fetch origin feature && git merge FETCH_HEAD"
git update-ref refs/remotes/origin/main "$head1"
expect "guard: a story the remote's main already holds passes" 0 "" hook "$mg" "git merge --ff-only origin/main"
git update-ref -d refs/remotes/origin/main
branch pm/S1-8-r; echo remote > src/r.txt; commit "a story only a remote holds"; rsha=$(git rev-parse HEAD)
git switch -q main; git update-ref refs/remotes/origin/pm/S1-8-r "$rsha"; git branch -q -D pm/S1-8-r
expect "guard: a story only a remote holds blocks by sha" 2 "$byname" hook "$mg" "git merge $rsha"
git update-ref -d refs/remotes/origin/pm/S1-8-r
expect "guard: 'command git merge' is checked" 2 "no 'gates: PASS" hook "$mg" "command $M"
expect "guard: a merge in a subshell is checked" 2 "no 'gates: PASS" hook "$mg" "(git merge pm/S1-1-a)"
expect "guard: a split-quoted branch is checked" 2 "no 'gates: PASS" hook "$mg" "git merge \"pm/\"S1-1-a"
expect "guard: a JSON-escaped slash is decoded first" 2 "no 'gates: PASS" hookraw "$mg" 'git merge pm\/S1-1-a'
expect "guard: an operand it cannot read blocks" 2 "write the branch name out" hook "$mg" "git merge \"\$BR\""
exec_line "PASS $head1" "PASS $head1"
expect "guard: gates and verifier at the head pass" 0 "" hook "$mg" "$M"
expect "guard: even a gated story by sha blocks" 2 "$byname" hook "$mg" "git merge $head1"
echo '{"status":"pending","approved_at":null,"plan_commit":null,"approved_by":null}' > docs/approval.json; commit "the plan is pending again"
expect "guard: a plan that is not signed off blocks" 2 "says 'pending', not 'approved'" hook "$mg" "$M"
printf '{\n  "status": "shipped",\n  "shipped_sha": "%s"\n}\n' "$head1" > docs/approval.json; commit "shipped, on several lines"
expect "guard: a shipped record blocks, read across lines" 2 "says 'shipped', not 'approved'" hook "$mg" "$M"
echo '{"approved":true}' > docs/approval.json; commit "a record with no status"
expect "guard: a record with no status blocks" 2 "says 'nothing', not 'approved'" hook "$mg" "$M"
echo '{"status":"approved"}' > docs/approval.json; commit "approved again"
expect "guard: the approved record lets it through again" 0 "" hook "$mg" "$M"
printf 'Replaced by: S1-9\n' >> docs/stories/S1-1-a.md; commit "S1-1 is replaced"
expect "guard: a replaced story blocks, whatever it recorded" 2 "S1-1 was replaced (Replaced by: S1-9)" hook "$mg" "$M"
sed -i.bak '/^Replaced by:/d' docs/stories/S1-1-a.md; rm -f docs/stories/S1-1-a.md.bak; commit "S1-1 stands again"
expect "guard: a quoted message naming pm/ still finds the branch" 0 "" hook "$mg" "$M -m \"feat: merge pm/S1-1-a\""
expect "guard: a message that says pull is no git pull" 0 "" hook "$mg" "$M -m \"feat(sync): pull latest metrics\""
expect "guard: a message that says eval and bash -c runs neither" 0 "" hook "$mg" "$M -m \"feat(expr): add eval, run it with bash -c\""
expect "guard: a heredoc message with a HEAD-moving word passes" 0 "" hookraw "$mg" 'git merge --no-ff -F - pm/S1-1-a <<EOF\nfeat(auth): password reset\nEOF'
expect "guard: a story after a heredoc message with quotes is read" 0 "" hookraw "$mg" 'git merge --no-ff -m \"$(cat <<EOF\nfeat: handle \"parse(x)\"; then pull & eval\nEOF\n)\" pm/S1-1-a'
expect "guard: a pull request title that says pull passes" 0 "" hook "$mg" "gh pr create --head pm/S1-1-a --title \"feat: pull metrics\""
expect "guard: a log line that says git pull passes" 0 "" hook "$mg" "bash /plugin/scripts/log.sh \"S1-1: merged pm/S1-1-a after a git pull of main\""
expect "guard: a one-word message that says eval passes" 0 "" hook "$mg" "$M -m eval"
expect "guard: a one-word message that names a HEAD move passes" 0 "" hook "$mg" "$M -m reset"
git switch -q pm/S1-1-a; echo "- J1 label wording" > docs/acceptance-differences.md; commit "accept a difference"; git switch -q main
expect "guard: recording an accepted difference keeps the shas valid" 0 "" hook "$mg" "$M"
expect "guard: a sha partway along the story blocks" 2 "$byname" hook "$mg" "git merge $head1"
expect "guard: a sha expression reaching into a story blocks" 2 "$byname" hook "$mg" "git merge $(git rev-parse pm/S1-1-a)~1"
git switch -q pm/S1-1-a; mkdir -p docs/board; echo "# Board status" > docs/board/20261118-151500-status.md; commit "board minutes"; git switch -q main
expect "guard: board minutes keep the shas valid" 0 "" hook "$mg" "$M"
git switch -q pm/S1-1-a; echo "# Completion report" > docs/completion-report.md; commit "completion report"; git switch -q main
expect "guard: the completion report keeps the shas valid" 0 "" hook "$mg" "$M"
git switch -q pm/S1-1-a; mkdir -p docs/ops; echo "OK" > docs/ops/status.txt
echo "# Operations log" > docs/ops/log.md; echo "# Runbook" > docs/ops/runbook.md; commit "ops records"; git switch -q main
expect "guard: the operator's records keep the shas valid" 0 "" hook "$mg" "$M"
git switch -q pm/S1-1-a; echo "# Charter" > docs/ops/charter.md; commit "charter on a story branch"; git switch -q main
expect "guard: a charter changed on the story branch voids the shas" 2 "change docs/ops/charter.md" hook "$mg" "$M"
headc=$(git rev-parse pm/S1-1-a)
git switch -q pm/S1-1-a; git mv docs/ops/charter.md docs/handoff.md; commit "charter renamed to a record"
headr=$(git rev-parse HEAD); git switch -q main
exec_line "PASS $headc" "PASS $headc" "PASS $headr" "PASS $headr"
expect "guard: a charter renamed to a record still voids the gates" 2 "change docs/ops/charter.md" hook "$mg" "$M"
exec_line "PASS $head1" "PASS $head1"
git switch -q pm/S1-1-a; git reset -q --hard HEAD~2; git switch -q main
expect "guard: a message naming another story is not an operand" 0 "" hook "$mg" "git merge -m \"pm/S1-2-b\" pm/S1-1-a"
git branch -q pm/S1-2-b main
expect "guard: two stories in one merge block" 2 "one story per merge" hook "$mg" "git merge pm/S1-1-a pm/S1-2-b"
expect "guard: two story merges in one call block" 2 "one story per merge" hook "$mg" "git merge pm/S1-1-a && git merge pm/S1-2-b"
exec_line "PASS $head1" "PASS $head1" "none"
expect "guard: no review record blocks" 2 "no 'review: PASS" hook "$mg" "$M"
exec_line "PASS pm/S1-1-a" "PASS pm/S1-1-a"
expect "guard: a ref name is not a recorded sha" 2 "not a full commit id" hook "$mg" "$M"
exec_line "PASS $head1" "PASS $head1"
git switch -q pm/S1-1-a; echo tmp > src/tmp.txt; commit "add tmp"; git rm -q src/tmp.txt; commit "drop tmp"; git switch -q main
expect "guard: a change then its revert after the gated sha blocks" 2 "change src/tmp.txt" hook "$mg" "$M"
git switch -q pm/S1-1-a; echo more >> src/a.txt; commit "late change"; git switch -q main
expect "guard: a code commit after the gated sha blocks" 2 "later commits on pm/S1-1-a change src/a.txt" hook "$mg" "$M"
expect "guard: git -C from elsewhere is followed" 2 "later commits" hook "$work" "git -C $mg merge --no-ff pm/S1-1-a"
expect "guard: cd && merge is followed" 2 "later commits" hook "$work" "cd $mg && $M"
expect "guard: --git-dir from elsewhere blocks" 2 "use cd or -C" hook "$work" "git --git-dir=$mg/.git --work-tree=$mg merge --no-ff pm/S1-1-a"
expect "guard: --git-dir as its own word blocks" 2 "use cd or -C" hook "$work" "git --git-dir $mg/.git merge pm/S1-1-a"
expect "guard: GIT_DIR on the command blocks" 2 "use cd or -C" hook "$work" "GIT_DIR=$mg/.git git merge pm/S1-1-a"
expect "guard: an exported GIT_WORK_TREE blocks" 2 "use cd or -C" hook "$work" "export GIT_WORK_TREE=$mg; git merge pm/S1-1-a"
expect "guard: a chained -C is followed" 2 "later commits" hook "/" "git -C $work -C mg merge --no-ff pm/S1-1-a"
expect "guard: --git-dir without a story merge passes" 0 "" hook "$work" "git --git-dir=$mg/.git log -1"
head2=$(git rev-parse pm/S1-1-a); exec_line "PASS $head2" "PASS $head2"
git switch -q pm/S1-1-a; git merge -q --no-edit main; git switch -q main
expect "guard: a later merge that brings only PM records passes" 0 "" hook "$mg" "$M"
echo other > src/b.txt; commit "unrelated code on main"
expect "guard: main code the branch has not merged blocks" 2 "since pm/S1-1-a last merged it" hook "$mg" "$M"
git switch -q pm/S1-1-a; git merge -q --no-edit main; head3=$(git rev-parse HEAD); git switch -q main
exec_line "PASS $head3" "PASS $head3"
# Review at head3; then main moves on and the branch takes it in with a clean merge.
echo more-main > src/c.txt; commit "more code on main"
git switch -q pm/S1-1-a; git merge -q --no-edit main; head4=$(git rev-parse HEAD); git switch -q main
exec_line "PASS $head4" "PASS $head4" "PASS $head3"
expect "guard: a clean merge of the base after the review passes" 0 "" hook "$mg" "$M"
exec_line "PASS $head4" "PASS $head4" "PASS $head4" "PASS $head3"
expect "guard: a clean merge of the base after the writer's check passes" 0 "" hook "$mg" "$M"
git switch -q pm/S1-1-a; echo fix > src/d.txt; commit "builder fix after review"; head5=$(git rev-parse HEAD); git switch -q main
exec_line "PASS $head5" "PASS $head5" "PASS $head3"
expect "guard: a code commit after the reviewed sha blocks" 2 "review the head" hook "$mg" "$M"
exec_line "PASS $head5" "PASS $head5" "PASS $head5" "PASS $head3"
expect "guard: a code commit after the writer's sha blocks" 2 "dispatch the technical writer on the head" hook "$mg" "$M"
git switch -q pm/S1-1-a; git reset -q --hard "$head4"; echo evil > src/e.txt
git merge -q --no-ff --no-commit main 2>/dev/null; git add src/e.txt; git commit -q --no-edit -m "merge with a change of its own"
head6=$(git rev-parse HEAD); git switch -q main
exec_line "PASS $head6" "PASS $head6" "PASS $head3"
expect "guard: a merge with a change of its own after the review blocks" 2 "changes src/e.txt" hook "$mg" "$M"
git switch -q pm/S1-1-a; git reset -q --hard "$head4"; git switch -q main; head3=$head4
exec_line "PASS $head3" "PASS $head3"
printf 'FAIL %s 2026-01-01 00:00 3 failed\n' "$head3" > docs/gate.txt; commit "gate red"
git switch -q pm/S1-1-a; git merge -q --no-edit main; git switch -q main
expect "guard: a red integration gate blocks" 2 "integration gate is red" hook "$mg" "$M"
sed -i.bak 's|"touches"|"note":"fixes-gate","touches"|' docs/stories/S1-1-a.md; rm -f docs/stories/S1-1-a.md.bak; commit "note"
expect "guard: fixes-gate outside tags does not count" 2 "integration gate is red" hook "$mg" "$M"
sed -i.bak 's|"touches"|"tags":["fixes-gate"],"touches"|' docs/stories/S1-1-a.md; rm -f docs/stories/S1-1-a.md.bak; commit "tag fixes-gate"
expect "guard: a fixes-gate story merges on red" 0 "" hook "$mg" "$M"
printf 'PASS %s 2026-01-01 00:00\n' "$head3" > docs/gate.txt; commit "gate green"
exec_line "PASS $head3" "WAIVED"
printf '\n## Work log\n| verifier for S1-1 | not a waiver |\n' >> docs/plan.md; commit "a later section"
expect "guard: a waived verifier without a Waivers row blocks" 2 "no verifier row" hook "$mg" "$M"
sed -i.bak 's/^|---|---|---|---|---|$/&\n| verifier for S1-1 | docs only | 2026-01-01 | user | none yet |/' docs/plan.md
rm -f docs/plan.md.bak; commit "waive"
expect "guard: a waived verifier with a Waivers row passes" 0 "" hook "$mg" "$M"
exec_line "PASS $head3" "PASS $head3" "PASS $head3" "none"
expect "guard: no writer record blocks" 2 "no 'writer: PASS" hook "$mg" "$M"
exec_line "PASS $head3" "PASS $head3" "PASS $head3" "PASS pm/S1-1-a"
expect "guard: a ref name is not a writer sha" 2 "the writer record" hook "$mg" "$M"
exec_line "PASS $head3" "PASS $head3" "PASS $head3" "WAIVED"
expect "guard: a waived writer without a Waivers row blocks" 2 "no technical writer row" hook "$mg" "$M"
sed -i.bak 's/^|---|---|---|---|---|$/&\n| second reviewer for S1-1 | the technical writer reads it anyway | 2026-01-01 | user | none yet |/' docs/plan.md
rm -f docs/plan.md.bak; commit "a waiver of something else"
expect "guard: a role named in another row's reason waives nothing" 2 "no technical writer row" hook "$mg" "$M"
sed -i.bak 's/^|---|---|---|---|---|$/&\n| technical writer for S1-1 | docs only | 2026-01-01 | user | none yet |/' docs/plan.md
rm -f docs/plan.md.bak; commit "waive the writer"
expect "guard: a waived writer with a Waivers row passes" 0 "" hook "$mg" "$M"
side=$(git commit-tree "HEAD^{tree}" -m side)   # a commit in this repository, on no branch
exec_line "PASS $side" "PASS $head3"
expect "guard: a gates sha not on the branch blocks" 2 "not on pm/S1-1-a" hook "$mg" "$M"
expect "guard: the user's BSTACK_NO_ENFORCE=1 lets it through" 0 "" hook "$mg" "$M" BSTACK_NO_ENFORCE=1
expect "guard: BSTACK_NO_ENFORCE in the command blocks" 2 "the user's switch" hook "$mg" "BSTACK_NO_ENFORCE=1 $M"
for via in python3 node; do   # without jq, the guard reads its input through python3, then node
  command -v "$via" >/dev/null 2>&1 || { echo "skip guard via $via (not installed)"; continue; }
  mkdir -p "$work/bin-$via"
  for t in bash cat env git sed awk grep head tr "$via"; do ln -sf "$(command -v "$t")" "$work/bin-$via/$t"; done
  expect "guard: reads its input via $via" 2 "not on pm/S1-1-a" hook "$mg" "$M" PATH="$work/bin-$via"
done
mkdir -p "$work/bin-none"
for t in bash cat env git sed awk grep head tr; do ln -sf "$(command -v "$t")" "$work/bin-none/$t"; done
expect "guard: without a JSON reader, other commands still run" 0 "" hook "$mg" "ls -la" PATH="$work/bin-none"
expect "guard: without a JSON reader, a story merge blocks" 2 "install jq, python3 or node" hook "$mg" "$M" PATH="$work/bin-none"
expect "guard: an unreadable -C path blocks" 2 "cannot tell which repository" hook "$work" "git -C \"\$REPO\" merge pm/S1-1-a"
expect "guard: a cd inside an sh -c payload blocks" 2 "plain git merge" hook "$work" "sh -c 'cd $mg && git merge pm/S1-1-a'"
expect "guard: a glob in -C blocks" 2 "cannot tell which repository" hook "$work" "git -C $mg* merge pm/S1-1-a"
expect "guard: a -C path that is no repository blocks" 2 "is not a git repository" hook "$work" "git -C $work/nowhere merge pm/S1-1-a"
expect "guard: an unreadable cd blocks" 2 "cannot tell which repository" hook "$work" "cd \"\$REPO\" && git merge pm/S1-1-a"
git switch -q pm/S1-1-a
expect "guard: switching and merging in one call blocks" 2 "moves HEAD" hook "$mg" "git switch main && $M"
expect "guard: checkout main then a story sha blocks" 2 "$byname" hook "$mg" "git checkout main && git merge $head1"
expect "guard: a story name through sh -c blocks" 2 "plain git merge" hook "$mg" "sh -c 'git merge pm/S1-1-a'"
expect "guard: a shell flag group with c blocks" 2 "plain git merge" hook "$work" "cd $mg && bash -lc 'git merge pm/S1-1-a'"
expect "guard: a HEAD move in any position blocks" 2 "moves HEAD" hook "$mg" "if git checkout main; then git merge pm/S1-1-a; fi"
expect "guard: a story name through git pull blocks" 2 "plain git merge" hook "$mg" "git pull . pm/S1-1-a"
expect "guard: updating the story branch is not a story merge" 0 "" hook "$mg" "git merge main -m \"bring pm/S1-1-a up to date\""
git switch -q main
expect "guard: a story after a heredoc message is checked like any other" 2 "not on pm/S1-1-a" hookraw "$mg" 'git merge --no-ff -m \"$(cat <<EOF\nfeat: handle \"parse(x)\"\nEOF\n)\" pm/S1-1-a'
expect "guard: a story after a message it cannot split blocks" 2 "cannot read this merge" hook "$mg" "git merge --no-ff -m \"\$(printf 'a \"b(c)\" d')\" pm/S1-1-a"
expect "guard: a heredoc that feeds a shell is read as commands" 2 "not on pm/S1-1-a" hookraw "$mg" 'bash <<EOF\ngit merge --no-ff pm/S1-1-a\nEOF'
expect "guard: eval in a heredoc that feeds a shell blocks" 2 "plain git merge" hookraw "$mg" 'bash <<EOF\neval \"git merge pm/S1-1-a\"\nEOF'
expect "guard: a shell -c inside another command's string blocks" 2 "plain git merge" hook "$mg" "ssh host 'bash -c \"git merge pm/S1-1-a\"'"
expect "guard: a story name through xargs blocks" 2 "plain git merge" hook "$mg" "echo pm/S1-1-a | xargs git merge"
expect "guard: a story name through a git alias blocks" 2 "plain git merge" hook "$mg" "git -c alias.m=merge m pm/S1-1-a"
expect "guard: git pull behind another command blocks" 2 "plain git merge" hook "$mg" "timeout 30 git pull . pm/S1-1-a"
expect "guard: a merge behind another command is checked" 2 "not on pm/S1-1-a" hook "$mg" "timeout 30 git merge --no-ff pm/S1-1-a"
expect "guard: a cat heredoc that feeds a shell is read as commands" 2 "not on pm/S1-1-a" hookraw "$mg" 'bash <(cat <<EOF\ngit merge pm/S1-1-a\nEOF\n)'
expect "guard: a commit whose message names a story is not a merge" 0 "" hookraw "$mg" 'git commit -m \"$(cat <<EOF\nchore: note on \"pm/S1-1-a\" (merged)\nEOF\n)\"'
expect "guard: a story named through a remote blocks" 2 "as the local pm/<story> branch" hook "$mg" "git merge --no-ff origin/pm/S1-1-a"
expect "guard: a remote story beside a local one blocks" 2 "as the local pm/<story> branch" hook "$mg" "git merge origin/pm/S1-2-b pm/S1-1-a"
expect "guard: a branch with pull in its name is not git pull" 2 "no local branch pm/S1-1-pull-jobs" hook "$mg" "git merge --no-ff pm/S1-1-pull-jobs"
expect "guard: the story is found from a subdirectory" 2 "not on pm/S1-1-a" hook "$mg/src" "$M"
git init -q ../plain && git -C ../plain commit -q --allow-empty -m x
expect "guard: a repository without bstack passes" 0 "" hook "$work/plain" "git merge pm/S9-9-x"
git -C ../plain switch -q -c pm/S9-9-x
git -C ../plain commit -q --allow-empty -m story
plainsha=$(git -C ../plain rev-parse HEAD); git -C ../plain switch -q -
expect "guard: a story sha outside bstack passes" 0 "" hook "$work/plain" "git merge $plainsha"
expect "guard: sh -c outside a bstack project passes" 0 "" hook "$work/plain" "sh -c 'git merge pm/S9-9-x'"
expect "guard: the doctor's probe is refused anywhere" 2 "the user's switch" hook "$work" "BSTACK_NO_ENFORCE=1 git merge pm/S0-0-doctor"
cd "$work/repo" || exit 2

# The doctor's check feeds the guard a payload it must refuse. The live hook reads the doctor's
# own command first, so that command builds the switch's name in two halves.
doctor='v=BSTACK_NO; printf '"'"'{"cwd":"%s","tool_input":{"command":"%s_ENFORCE=1 git merge pm/S0-0-doctor"}}'"'"' "$PWD" "$v" | bash "/plugin/scripts/merge-guard.sh"'
expect "guard: the doctor's own command passes the live hook" 0 "" hook "$mg" "$doctor"
doctor_payload() { local v=BSTACK_NO; printf '{"cwd":"%s","tool_input":{"command":"%s_ENFORCE=1 git merge pm/S0-0-doctor"}}' "$mg" "$v" | bash "$guard"; }
expect "guard: the payload the doctor feeds it is refused" 2 "the user's switch" doctor_payload

# --- merge-guard.sh: the plan's phase and its cap ---
cd "$work" && git init -q -b main mgp && cd mgp || exit 2
git config user.name test && git config user.email test@example.invalid
mkdir -p docs/stories src && echo '{"status":"approved"}' > docs/approval.json
printf '# S1-1: a\n<!-- pm-meta: {"touches":["src/"]} -->\n\n## Execution\n<!-- pm-exec: {"status":"claimed","rounds":0} -->\n' > docs/stories/S1-1-a.md
plan() { # plan <phase> <at the cap> [size]: rewrite the plan's Delivery lines, commit on main
  printf '# Plan\n\n## Delivery\n- Phase: %s\n- Size: %s\n- At the cap: %s\n\n## Waivers\n| what | why | date | who | cost seen so far |\n|---|---|---|---|---|\n' "$1" "${3:-full}" "$2" > docs/plan.md
  commit "plan: $1, $2, ${3:-full}"
}
pexec() { # pexec <fields after rounds, each led by a comma> [rounds]: rewrite S1-1's pm-exec, commit on main
  sed -i.bak "s|<!-- pm-exec:.*|<!-- pm-exec: {\"status\":\"built\",\"rounds\":${2:-0}$1} -->|" docs/stories/S1-1-a.md
  rm -f docs/stories/S1-1-a.md.bak; commit "state"
}
echo base > src/a.txt && plan poc ask
mgp=$PWD
branch pm/S1-1-a; echo built >> src/a.txt; commit build; ph=$(git rev-parse HEAD); git switch -q main
expect "guard: a poc still needs its gates" 2 "no 'gates: PASS" hook "$mgp" "$M"
pexec ",\"gates\":\"PASS $ph\""
expect "guard: a poc merges on its gates alone" 0 "" hook "$mgp" "$M"
plan demo ask
expect "guard: a demo needs a review" 2 "no 'review: PASS" hook "$mgp" "$M"
pexec ",\"gates\":\"PASS $ph\",\"review\":\"PASS $ph\""
expect "guard: a demo merges on gates and review, with no verifier or writer" 0 "" hook "$mgp" "$M"
plan mvp ask
expect "guard: an mvp needs the verifier" 2 "no 'verifier: PASS" hook "$mgp" "$M"
pexec ",\"gates\":\"PASS $ph\",\"review\":\"CARRIED $ph\",\"verifier\":\"PASS $ph\",\"writer\":\"PASS $ph\""
expect "guard: a carried review is refused where the plan asks at the cap" 2 "does not say 'At the cap: carry'" hook "$mgp" "$M"
plan mvp carry
expect "guard: a carried review before the cap is refused" 2 "carry only at the cap" hook "$mgp" "$M"
pexec ",\"gates\":\"PASS $ph\",\"review\":\"CARRIED $ph\",\"verifier\":\"PASS $ph\",\"writer\":\"PASS $ph\"" 3
expect "guard: a carried review passes where the plan carries at the cap" 0 "" hook "$mgp" "$M"
plan mvp "one more"
expect "guard: one more round at the cap carries nothing" 2 "has 'one more'" hook "$mgp" "$M"
pexec ",\"gates\":\"PASS $ph\""
plan expansion ask small
expect "guard: a small plan still needs a review" 2 "no 'review: PASS" hook "$mgp" "$M"
pexec ",\"gates\":\"PASS $ph\",\"review\":\"PASS $ph\""
expect "guard: a small plan merges on gates and review, whatever its phase" 0 "" hook "$mgp" "$M"
mkdir -p "$work/bin-nodiff"   # a git that cannot compare the branches: the guard must refuse, not pass
printf '#!/bin/sh\nfor a in "$@"; do [ "$a" = diff ] && exit 128; done\nexec "%s" "$@"\n' "$(command -v git)" > "$work/bin-nodiff/git"
chmod +x "$work/bin-nodiff/git"
expect "guard: a comparison git cannot make blocks the merge" 2 "cannot compare main with pm/S1-1-a" hook "$mgp" "$M" PATH="$work/bin-nodiff:$PATH"
printf '#!/bin/sh\nfor a in "$@"; do [ "$a" = rev-list ] && exit 128; done\nexec "%s" "$@"\n' "$(command -v git)" > "$work/bin-nodiff/git"
expect "guard: a history git cannot read blocks the merge" 2 "cannot read the history" hook "$mgp" "$M" PATH="$work/bin-nodiff:$PATH"
expect "guard: unreadable history for a sha blocks" 2 "cannot read the history" hook "$mgp" "git merge $ph" PATH="$work/bin-nodiff:$PATH"
plan expansion ask
expect "guard: the same story at full size needs the verifier" 2 "no 'verifier: PASS" hook "$mgp" "$M"
plan poc ask small
pexec ",\"gates\":\"PASS $ph\""
expect "guard: a small poc still merges on its gates alone" 0 "" hook "$mgp" "$M"
plan mvp ask medium
expect "guard: a medium plan still needs a review" 2 "no 'review: PASS" hook "$mgp" "$M"
pexec ",\"gates\":\"PASS $ph\",\"review\":\"PASS $ph\""
expect "guard: a medium plan merges on gates and review, with no verifier or writer" 0 "" hook "$mgp" "$M"
pexec ",\"gates\":\"PASS $ph\",\"review\":\"CARRIED $ph\"" 1
expect "guard: a carried review in a medium plan needs the plan's carry line" 2 "does not say 'At the cap: carry'" hook "$mgp" "$M"
plan mvp carry medium
expect "guard: a medium plan carries at its cap of one round" 0 "" hook "$mgp" "$M"
pexec ",\"gates\":\"PASS $ph\",\"review\":\"CARRIED $ph\""
expect "guard: a medium plan carries nothing before that round" 2 "the cap is 1" hook "$mgp" "$M"
plan poc ask medium
pexec ",\"gates\":\"PASS $ph\""
expect "guard: a medium poc merges on its gates alone" 0 "" hook "$mgp" "$M"
printf '# Plan\n\n## Delivery\n- Phase: mvp\n- Size: medium\n- Size: small\n- At the cap: ask\n' > docs/plan.md
commit "plan: two sizes"
expect "guard: two sizes that disagree are refused" 2 "twice, with two values" hook "$mgp" "$M"
printf '# Plan\n\n## Delivery\n- Phase: mvp\n- Size: medium-sized\n- At the cap: ask\n' > docs/plan.md
commit "plan: a size that is no size"
expect "guard: medium-sized is no size, so the plan is full" 2 "no 'verifier: PASS" hook "$mgp" "$M"
printf '# Plan\n\n## Overview\n- Size: small-scale data, two tables\n\n## Delivery\n- Phase: prod\n- Size: full\n- At the cap: ask\n' > docs/plan.md
commit "plan: prod, full, with the word small in the overview"
pexec ",\"gates\":\"PASS $ph\",\"review\":\"PASS $ph\""
expect "guard: the word small in another line does not make the plan small" 2 "no 'verifier: PASS" hook "$mgp" "$M"
branch feed; echo other > src/other; commit other; other=$(git rev-parse HEAD)
git branch deadbeef; git switch -q main
expect "guard: an ordinary sha passes" 0 "" hook "$mgp" "git merge $other"
expect "guard: a four-letter hex branch passes" 0 "" hook "$mgp" "git merge feed"
expect "guard: a longer hex branch passes" 0 "" hook "$mgp" "git merge deadbeef"
branch pm/S1-2-b
expect "guard: another story's sha into a story passes" 0 "" hook "$mgp" "git merge $ph"
git switch -q pm/S1-1-a; git merge -q --no-edit feed; git switch -q main
expect "guard: an ordinary sha merged into a story passes" 0 "" hook "$mgp" "git merge $other"
expect "guard: the story merge commit by sha blocks" 2 "$byname" hook "$mgp" "git merge $(git rev-parse pm/S1-1-a)"
cd "$mg" || exit 2

# --- merge-guard.sh: what a merge names, the plan's section and the story's record ---
cd "$work" && git init -q -b main mgo && cd mgo || exit 2
git config user.name test && git config user.email test@example.invalid
mkdir -p docs/stories src && echo '{"status":"approved"}' > docs/approval.json
oplan() { # oplan <Delivery lines> [waiver rows] [text before Delivery]: rewrite the plan, commit on main
  printf '# Plan\n\n%s## Delivery\n%s\n## Waivers\n| what | why | date | who | cost seen so far |\n|---|---|---|---|---|\n%s' "${3:-}" "$1" "${2:-}" > docs/plan.md
  commit plan
}
ostory() { # ostory <id> <slug> <fields after rounds> [status]: write that story's record, commit on main
  printf '# %s: a\n<!-- pm-meta: {"touches":["src/"]} -->\n\n## Execution\n<!-- pm-exec: {"status":"%s","rounds":0%s} -->\n' "$1" "${4:-built}" "$3" > "docs/stories/$1-$2.md"
  commit "story $1-$2"
}
D=$'- Phase: prod\n- Size: full\n- At the cap: ask\n'
echo base > src/a.txt; oplan "$D"; mgo=$PWD; ostory S1-1 a ""
branch pm/S1-1-a; echo built >> src/a.txt; commit build; oh=$(git rev-parse HEAD); git switch -q main
expect "guard: a line continuation before the story is followed" 2 "no 'gates: PASS" hookraw "$mgo" 'git merge --no-ff \\\npm/S1-1-a'
all=",\"gates\":\"PASS $oh\",\"review\":\"PASS $oh\",\"verifier\":\"PASS $oh\",\"writer\":\"PASS $oh\""
ostory S1-1 a "$all"
expect "guard: the gated story alone passes" 0 "" hook "$mgo" "$M"
git branch -q extra main
expect "guard: another branch beside the story is refused" 2 "a story merges alone" hook "$mgo" "$M extra"
expect "guard: a redirect after the story is no operand" 0 "" hook "$mgo" "$M 2>&1 | tail -3"
git tag pm/S1-1-a extra
expect "guard: a tag named like the story is refused" 2 "does not mean the local branch" hook "$mgo" "$M"
expect "guard: the full ref name still means the branch" 0 "" hook "$mgo" "git merge --no-ff refs/heads/pm/S1-1-a"
git tag -d pm/S1-1-a > /dev/null
ostory S1-2 b ""; git branch -q pm/S1-2-b main
git config branch.main.remote . && git config branch.main.merge refs/heads/pm/S1-2-b
expect "guard: a merge with no operand is checked as the upstream story" 2 "S1-2: pm-exec has no 'gates: PASS" hook "$mgo" "git merge --no-ff"
expect "guard: git merge --abort is no merge of the upstream" 0 "" hook "$mgo" "git merge --abort"
expect "guard: a bare merge after a move of HEAD is refused where a story is an upstream" 2 "after a command that moves HEAD" hook "$mgo" "git switch main && git merge"
git config branch.main.merge refs/heads/extra
expect "guard: a merge with no operand of another upstream passes" 0 "" hook "$mgo" "git merge --no-ff"
expect "guard: and after a move of HEAD too" 0 "" hook "$mgo" "git switch main && git merge"
git config --unset branch.main.merge; git config --unset branch.main.remote
expect "guard: a merge with no operand outside a bstack project passes" 0 "" hook "$work/repo" "git merge"
ostory S1-1 a ",\"gates\":\"PASS $oh\""
expect "guard: a prod plan asks for the verifier" 2 "no 'verifier: PASS" hook "$mgo" "$M"
oplan "$D" "" $'## Overview\n- Phase: poc was last quarter\n- Size: small\n\n'
expect "guard: a Phase line outside Delivery decides nothing" 2 "no 'verifier: PASS" hook "$mgo" "$M"
oplan $'- Phase: `poc`\n- Size: `full`\n- At the cap: `ask`\n'
expect "guard: a value in backticks is read" 0 "" hook "$mgo" "$M"
oplan $'- Phase: poc\n- Phase: prod\n- Size: full\n'
expect "guard: two Phase lines that disagree are refused" 2 "twice, with two values" hook "$mgo" "$M"
ostory S1-1 a ",\"gates\":\"PASS $oh\",\"review\":\"PASS $oh\",\"verifier\":\"WAIVED\",\"writer\":\"WAIVED\""
oplan "$D" $'| verifier for S1-1, technical writer for S1-4 | x | d | user | 0 |\n'
expect "guard: a waiver for another story in the same cell is not this story's" 2 "no technical writer row for S1-1" hook "$mgo" "$M"
oplan "$D" $'| verifier and technical writer for S1-1 | x | d | user | 0 |\n'
expect "guard: one clause that names both roles and the story waives both" 0 "" hook "$mgo" "$M"
oplan "$D"; ostory S1-1 a "$all"
expect "guard: a message joined to --message= is a message" 0 "" hook "$mgo" "$M --message=\"feat: pull data\""
expect "guard: a message joined to -m is a message" 0 "" hook "$mgo" "$M -m\"feat: pull data\""
expect "guard: a title joined to --title= is a message" 0 "" hook "$mgo" "gh pr create --head pm/S1-1-a --title=\"feat: pull data\" --body=\"an eval of the pull\""
ostory S1-1 0ld ",\"gates\":\"PASS 0000000000000000000000000000000000000000\"" merged
expect "guard: of two records with one id, the branch's own is read" 0 "" hook "$mgo" "$M"
git mv docs/stories/S1-1-a.md docs/stories/S1-1-renamed.md; commit "record renamed"
expect "guard: two records with one id and neither the branch's is refused" 2 "a story id is used once" hook "$mgo" "$M"
git mv docs/stories/S1-1-renamed.md docs/stories/S1-1-a.md; git rm -q docs/stories/S1-1-0ld.md; commit "one record again"
git switch -q pm/S1-1-a; git merge -q main -m "take main in"; oh2=$(git rev-parse HEAD); git switch -q main
ostory S1-1 a ",\"gates\":\"PASS $oh2\",\"review\":\"PASS $oh2\",\"verifier\":\"PASS $oh2\",\"writer\":\"PASS $oh2\""
printf 'aws-access-key legacy.txt\n' > .scan-secrets-allow; commit "allow a false positive"
expect "guard: the scan's allowlist committed on the target keeps the merge open" 0 "" hook "$mgo" "$M"
echo more > src/other.txt; commit "code on the target"
expect "guard: code committed on the target still closes it" 2 "main changed src/other.txt" hook "$mgo" "$M"
git switch -q pm/S1-1-a; printf 'aws-access-key src/a.txt\n' > .scan-secrets-allow; commit "allow on the story branch"; git switch -q main
expect "guard: an allowlist changed on the story branch voids the gates" 2 "change .scan-secrets-allow" hook "$mgo" "$M"

# --- merge-guard.sh: the ways a shell and git name a merge ---
cd "$work" && git init -q -b main mgq && cd mgq || exit 2
git config user.name test && git config user.email test@example.invalid
mkdir -p docs/stories src && echo '{"status":"approved"}' > docs/approval.json
echo base > src/a.txt; oplan "$D"; mgq=$PWD; ostory S1-1 a ""; ostory S1-2 b ""
branch pm/S1-1-a; echo built >> src/a.txt; commit build; qh=$(git rev-parse HEAD); git switch -q main
git branch -q pm/S1-2-b main; git branch -q extra main
qall=",\"gates\":\"PASS $qh\",\"review\":\"PASS $qh\",\"verifier\":\"PASS $qh\",\"writer\":\"PASS $qh\""
ostory S1-1 a "$qall"
expect "guard: a redirect before the story hides nothing" 2 "S1-2: pm-exec has no 'gates: PASS" hook "$mgq" "git merge --no-ff 2>&1 pm/S1-2-b"
expect "guard: a branch after a redirect is still a second operand" 2 "a story merges alone" hook "$mgq" "$M 2>&1 extra"
expect "guard: 2>&1 and &> are no operands" 0 "" hook "$mgq" "$M 2>&1 && git log -1 &> /dev/null"
expect "guard: a comment after the story is no operand" 0 "" hook "$mgq" "$M # the release"
expect "guard: a subshell's cd ends with it" 2 "S1-2: pm-exec has no 'gates: PASS" hook "$mgq" "(cd ../repo && git status --short) && git merge --no-ff pm/S1-2-b"
git config branch.main.remote . && git config branch.main.merge refs/heads/pm/S1-2-b
expect "guard: a comment is no operand of a merge that names none" 2 "S1-2: pm-exec has no 'gates: PASS" hook "$mgq" "git merge --no-ff # the upstream"
expect "guard: @{u} is checked as the upstream story" 2 "S1-2: pm-exec has no 'gates: PASS" hook "$mgq" "git merge --no-ff @{u}"
expect "guard: @{upstream} is checked as the upstream story" 2 "S1-2: pm-exec has no 'gates: PASS" hook "$mgq" "git merge --no-ff @{upstream}"
expect "guard: a story and then a merge of the upstream story are two stories" 2 "one story per merge" hook "$mgq" "$M && git merge --no-ff"
expect "guard: a merge that names none in a repository it cannot read is refused here" 2 "cannot tell which repository" hook "$mgq" 'git -C "$PWD" merge'
git config branch.main.merge refs/heads/extra && git config --add branch.main.merge refs/heads/pm/S1-2-b
expect "guard: an upstream of several branches is refused" 2 "several branches at once" hook "$mgq" "git merge --no-ff"
git config --unset-all branch.main.merge; git config --unset branch.main.remote
git switch -q pm/S1-2-b; git switch -q main
expect "guard: - is checked as the branch before this one" 2 "S1-2: pm-exec has no 'gates: PASS" hook "$mgq" "git merge -"
expect "guard: a heredoc that a lone cat writes to a file is data" 0 "" hookraw "$mgq" 'cat <<'"'"'EOF'"'"' > notes.md\ngit merge --no-ff pm/S1-2-b\nEOF'
expect "guard: a heredoc that cat pipes to a shell is read" 2 "S1-2: pm-exec has no 'gates: PASS" hookraw "$mgq" 'cat <<'"'"'EOF'"'"' | sh\ngit merge --no-ff pm/S1-2-b\nEOF'
ostory S1-1 a ",\"gates\":\"PASS $qh\""
oplan $'- Phase: poc-like\n- Size: full\n'
expect "guard: a word that only starts like a phase is none" 2 "no 'verifier: PASS" hook "$mgq" "$M"
oplan $'- Phase: poc\n- Phase:\tprod\n'
expect "guard: a second Phase line after a tab is read" 2 "twice, with two values" hook "$mgq" "$M"
ostory S1-1 a ",\"gates\":\"PASS $qh\",\"review\":\"PASS $qh\""
oplan $'- Phase: mvp\n- Size: `small`\n'
expect "guard: a size in backticks is read" 0 "" hook "$mgq" "$M"
ostory S1-1 a ",\"gates\":\"PASS $qh\",\"review\":\"CARRIED $qh\",\"verifier\":\"PASS $qh\",\"writer\":\"PASS $qh\""
sed -i.bak 's/"rounds":0/"rounds":3/' docs/stories/S1-1-a.md; rm -f docs/stories/S1-1-a.md.bak; commit "three rounds"
oplan $'- Phase: mvp\n- Size: full\n- At the cap: `carry`\n'
expect "guard: a cap in backticks is read" 0 "" hook "$mgq" "$M"
ostory S1-1 a ",\"gates\":\"PASS $qh\",\"review\":\"PASS $qh\",\"verifier\":\"WAIVED\",\"writer\":\"WAIVED\""
oplan "$D" $'| verifier for S1-1 and technical writer for S1-4 | x | d | user | 0 |\n'
expect "guard: a clause that names two stories waives for neither" 2 "no verifier row for S1-1" hook "$mgq" "$M"
oplan "$D"; ostory S1-1 a "$qall"
expect "guard: what --cleanup is given is no operand" 0 "" hook "$mgq" "git merge --no-ff --cleanup verbatim pm/S1-1-a"
expect "guard: a redirect after -- is no operand" 0 "" hook "$mgq" "git merge --no-ff -- pm/S1-1-a 2>&1"
expect "guard: << inside quotes opens no heredoc" 2 "S1-2: pm-exec has no 'gates: PASS" hookraw "$mgq" 'git log -n 1 --grep=\"<<EOF\"\ngit merge --no-ff pm/S1-2-b\ncat <<EOF\ndone\nEOF'
git config branch.main.remote . && git config branch.main.merge pm/S1-2-b
expect "guard: an upstream written without refs/heads/ is a story all the same" 2 "after a command that moves HEAD" hook "$mgq" "git switch main && git merge --no-ff"
git config --unset branch.main.merge; git config --unset branch.main.remote

# --- ledger.sh (in the merge-guard repository, where S1-1 has a pm-exec) ---
cd "$mg" || exit 2
W="builder=claude-opus-5-6 reviewer=gpt-6.3-astra"
printf '# S1-3: a again\nReplaces: S1-1\n<!-- pm-exec: {"status":"merged","rounds":2} -->\n' > docs/stories/S1-3-a.md
printf '# S1-4: a, third try\nReplaces: S1-3\n<!-- pm-exec: {"status":"merged","rounds":1} -->\n' > docs/stories/S1-4-a.md
expect "ledger: appends a row" 0 "" bash "$ledger" S1-1 merged 0 0 1 "$W" "12->30"
expect "ledger: first-pass for a merged story with no review round" 0 "| S1-1 | merged | S1-1 | 0 | 0 | y | 0 | 1 | $W | 12->30 |" cat docs/ledger.md
expect "ledger: rows for a replaced story too" 0 "" bash "$ledger" S1-3 replaced 1 0 0 "$W" n/a
expect "ledger: tests-stage rounds do not spoil first-pass; lineage follows Replaces" 0 "| S1-4 | merged | S1-1 | 1 | 0 | y |" \
  sh -c 'bash "$1" S1-4 merged 0 0 0 "$2" n/a && cat docs/ledger.md' sh "$ledger" "$W"
expect "ledger: a blocked story is never first-pass" 0 "| S1-3 | blocked | S1-1 | 2 | 0 | n |" \
  sh -c 'bash "$1" S1-3 blocked 0 0 0 "$2" n/a && cat docs/ledger.md' sh "$ledger" "$W"
expect "ledger: review rounds cannot exceed all rounds" 1 "more than the story's" bash "$ledger" S1-4 merged 2 0 0 "$W" n/a
expect "ledger: an unknown status is refused" 1 "is not merged, blocked" bash "$ledger" S1-1 held 0 0 0 "$W" n/a
expect "ledger: the old five-argument form is a usage error" 1 "usage" bash "$ledger" S1-1 0 0 "$W" n/a n/a
expect "ledger: the models need role=model" 1 "is not <role>=<model>" bash "$ledger" S1-1 merged 0 0 0 "builder 14m" n/a
expect "ledger: empty models are refused" 1 "is not <role>" bash "$ledger" S1-1 merged 0 0 0 "   " n/a
expect "ledger: minutes from an older session are taken and left out" 0 "| S1-4 | merged | S1-1 | 1 | 1 | n | 0 | 0 | $W | n/a |" \
  sh -c 'bash "$1" S1-4 merged 1 0 0 "builder=claude-opus-5-6:14m reviewer=gpt-6.3-astra:6m" n/a && tail -1 docs/ledger.md' sh "$ledger"
expect "ledger: the header names the models" 0 "| reruns | model per role | parity |" head -3 docs/ledger.md
expect "ledger: a pipe cannot break the table" 1 "parity" bash "$ledger" S1-1 merged 0 0 0 "$W" "a|b->c"
expect "ledger: an unknown story is refused" 1 "no docs/stories/S7-7" bash "$ledger" S7-7 merged 0 0 0 "$W" n/a
cp docs/stories/S1-1-a.md docs/stories/S1-1-twin.md
expect "ledger: two records with one id are refused" 1 "a story id is used once" bash "$ledger" S1-1 merged 0 0 0 "$W" n/a
expect "ledger: and so where the lineage passes through that id" 1 "start with S1-1-" bash "$ledger" S1-3 replaced 1 0 0 "$W" n/a
rm -f docs/stories/S1-1-twin.md
rm -f docs/stories/S1-3-a.md docs/stories/S1-4-a.md

# --- hygiene.sh ---
cd "$work" && git init -q -b main hy && cd hy || exit 2
git config user.name test && git config user.email test@example.invalid
mkdir -p docs/stories && printf -- '- Integration branch: `dev`\n' > docs/plan.md
printf 'tmp/\nnode_modules/\n' > .gitignore && echo x > AGENTS.md && commit init
expect "hygiene: a tidy project passes" 0 "ok   leftovers: none" bash "$hygiene"
expect "hygiene: a flag without its value is a usage error" 2 "usage" bash "$hygiene" --main
expect "hygiene: --max-ahead needs a number" 2 "usage" bash "$hygiene" --max-ahead x
head -c 40000 /dev/zero | tr '\0' x > AGENTS.md
expect "hygiene: a large AGENTS.md warns" 1 "WARN size: AGENTS.md is 40000 bytes" bash "$hygiene"
git checkout -q AGENTS.md
branch dev; for k in 1 2 3; do echo "$k" > "f$k"; commit "dev $k"; done; git tag v0.1
git switch -q main
expect "hygiene: drift past the limit warns" 1 "WARN drift: dev is 3 commits ahead" bash "$hygiene" --max-ahead 2
expect "hygiene: a tag missing from main warns" 1 "v0.1(not on main)" bash "$hygiene"
git merge -q --no-edit dev
printf '<!-- pm-exec: {"status":"merged","branch":"dev","worktree":"/nowhere"} -->\n' > docs/stories/S1-1-x.md; commit story
expect "hygiene: a merged story's branch warns" 1 "branch:dev" bash "$hygiene"
mkdir -p tmp node_modules/pkg && echo 'echo hi' > tmp/fix-state.sh && echo 'x' > node_modules/pkg/index.js
expect "hygiene: an ignored PM script warns" 1 "tmp/fix-state.sh" bash "$hygiene"
n=$((n + 1))
hout=$(bash "$hygiene")
if grep -q node_modules <<< "$hout"; then fails=$((fails + 1)); echo "FAIL hygiene: dependencies are not scripts"
else echo "ok   hygiene: dependencies are not scripts"; fi
rm -rf tmp node_modules docs/stories/S1-1-x.md
expect "hygiene: current files carry no legacy" 0 "ok   legacy: none" bash "$hygiene"
printf -- '- FR-006: withdrawn, not reused\n' >> docs/plan.md
printf 'line one\n- ~~old rule~~ new rule\n' > AGENTS.md
expect "hygiene: a withdrawn line in the plan warns" 1 "WARN legacy: old text at docs/plan.md:2" bash "$hygiene"
expect "hygiene: struck-through text in AGENTS.md warns" 1 "AGENTS.md:2;" bash "$hygiene"
printf 'The API formerly returned XML.\n' > README.md
git checkout -q docs/plan.md AGENTS.md
expect "hygiene: a README is the reviewer's, not this check's" 0 "ok   legacy: none" bash "$hygiene"
cd "$work/repo" || exit 2

# --- log.sh ---
expect "log: writes a line" 0 "" bash "$logsh" "first line"
expect "log: the file has the heading and the line" 0 "first line" cat docs/log.md
expect "log: 150 two-byte characters fit" 0 "" bash "$logsh" "$(printf 'é%.0s' $(seq 1 150))"
expect "log: 151 characters are refused" 1 "limit is 150" bash "$logsh" "$(printf 'x%.0s' $(seq 1 151))"
expect "log: a newline is refused" 1 "newline" bash "$logsh" "two
lines"
expect "log: an empty message is refused" 1 "empty" bash "$logsh" ""
( cd ../wt && bash "$logsh" "from a worktree" )
expect "log: a worktree writes the main checkout's file" 0 "from a worktree" tail -1 docs/log.md
expect "log: ops writes the operator's log" 0 "" bash "$logsh" "G1 missed, restarted" ops
expect "log: the operator's log has its heading" 0 "# Operations log" head -1 docs/ops/log.md
expect "log: the operator's line is the last of its log" 0 "G1 missed, restarted" tail -1 docs/ops/log.md
expect "log: the operator's line is not in the decision log" 1 "" grep -q "G1 missed" docs/log.md
expect "log: another second word is refused" 1 "at most the word ops" bash "$logsh" "a line" other
# A session keeps the plugin path it started with. Two installed versions side by side:
mkdir -p "$work/cache/2.9.0/scripts" "$work/cache/2.10.0/scripts" "$work/cache/notes/scripts"
cp "$logsh" "$work/cache/2.9.0/scripts/log.sh"; cp "$logsh" "$work/cache/2.10.0/scripts/log.sh"
cp "$logsh" "$work/cache/notes/scripts/log.sh"
expect "log: the repository's own copy has nothing to compare" 0 "not run from a versioned install" bash "$logsh" --check
expect "log: --check on the newest version passes" 0 "bstack 2.10.0, the newest installed" bash "$work/cache/2.10.0/scripts/log.sh" --check
expect "log: --check on an older version is exit 4" 4 "bstack 2.10.0 is installed and this session still runs 2.9.0" bash "$work/cache/2.9.0/scripts/log.sh" --check
expect "log: --check wrote nothing" 1 "" grep -q -e "--check" docs/log.md
expect "log: an older version still writes its line, and says so" 0 "carry on in a new thread" bash "$work/cache/2.9.0/scripts/log.sh" "from an old session"
expect "log: the old session's line is in the log" 0 "from an old session" tail -1 docs/log.md
newest_quiet() { bash "$work/cache/2.10.0/scripts/log.sh" "from the newest" 2>&1 | wc -c | tr -d ' '; }
expect "log: the newest version says nothing" 0 "0" newest_quiet
cd ../remote.git || exit 2
expect "log: a bare repository is refused" 1 "main checkout" bash "$logsh" bare
cd "$work" || exit 2
expect "log: outside a repository is refused" 1 "not inside a git repository" bash "$logsh" nogit

# --- notify.sh ---
# A stub curl on PATH records what it was given: its arguments, then the body from stdin.
mkdir -p "$work/bin" && nf=$work/notify-file && sent=$work/notify-sent
printf '#!/bin/sh\n{ printf "%%s\\n" "$@"; cat; printf "\\n"; } >> "%s"\ncase " $* " in *fail.invalid*) exit 22 ;; esac\n' "$sent" > "$work/bin/curl"
chmod 755 "$work/bin/curl"
ntf() { PATH="$work/bin:$PATH" BSTACK_NOTIFY_FILE=$nf bash "$notify" "$@"; }
quiet() { ntf "$@" 2>&1 | grep -c invalid; }   # how many output lines name a host
expect "notify: no file means no channel" 3 "no channel is set" ntf "work stopped"
printf '# my channels\n\n' > "$nf"
expect "notify: a file of comments means no channel" 3 "no channel is set" ntf "work stopped"
printf 'json content https://hooks.invalid/a b\ntext https://push.invalid/topic\nrun printf "%%s" > "%s/ran"\n' "$work" >> "$nf"
expect "notify: --check counts the channels and sends nothing" 0 "3 channels" ntf --check
expect "notify: --check sent nothing" 1 "" test -e "$sent"
expect "notify: every channel takes the message" 0 "sent to 3 of 3" ntf 'Q4 "release" needs you \ storefront'
expect "notify: the JSON body escapes quotes and backslashes" 0 '{"content":"Q4 \"release\" needs you \\ storefront"}' cat "$sent"
expect "notify: the URL keeps its spaces and follows --" 0 'https://hooks.invalid/a b' cat "$sent"
expect "notify: the text channel posts the message itself" 0 'text/plain' cat "$sent"
expect "notify: the run channel gets the message as one argument" 0 'Q4 "release" needs you \ storefront' cat "$work/ran"
printf 'json  content   https://hooks.invalid/a\r\ntext   https://push.invalid/topic\r\n' > "$nf"
expect "notify: a CRLF file with wide gaps still sends" 0 "sent to 2 of 2" ntf "work stopped"
expect "notify: the URL of such a line carries no gap or return" 0 'https://push.invalid/topic' cat "$sent"
printf 'text\thttps://push.invalid/topic\njson\tcontent\thttps://hooks.invalid/a\n' > "$nf"
expect "notify: a tab separates as a space does" 0 "sent to 2 of 2" ntf "work stopped"
printf 'run\tprintf '"'"'x\ty:%%s'"'"' > %s\n' "$work/tabbed" > "$nf"
expect "notify: a run channel's own tab stays" 0 "sent to 1 of 1" ntf "work stopped"
expect "notify: and reaches the command as written" 0 "" grep -q "$(printf 'x\ty:work stopped')" "$work/tabbed"
printf 'run cat >/dev/null; true\nrun true\n' > "$nf"
expect "notify: a run channel that reads its input leaves the next channel" 0 "sent to 2 of 2" ntf "work stopped"
printf 'json content https://fail.invalid/x\nmail someone\njson 9bad https://hooks.invalid/a\n' > "$nf"
expect "notify: every channel failing is exit 1" 1 "line 1 (json) failed" ntf "work stopped"
expect "notify: an unknown kind is named by its line" 1 "line 2: not a json, text or run channel" ntf "work stopped"
expect "notify: a json line with a bad field is named by its line" 1 "line 3: json needs a field name and a URL" ntf "work stopped"
expect "notify: it never prints a URL" 1 "0" quiet "work stopped"
expect "notify: a newline is refused" 2 "newline" ntf "two
lines"
expect "notify: an empty message is refused" 2 "empty" ntf ""
expect "notify: two arguments are refused" 2 "expected one argument" ntf a b

# --- ops-guard.sh ---
# ohook <cwd> <command> [env...]: feed the ops guard a PreToolUse payload.
ohook_from() { local from=$1; shift; ( cd "$from" && ohook "$@" ); }   # ohook, run from <dir>
ohook() {
  local c=$1 s=$2; shift 2
  s=${s//\\/\\\\}; s=${s//\"/\\\"}
  printf '{"hook_event_name":"PreToolUse","tool_name":"Bash","cwd":"%s","tool_input":{"command":"%s"}}' "$c" "$s" \
    | env "$@" bash "$opsguard"
}
cd "$work" && git init -q -b main og && cd og || exit 2
git config user.name test && git config user.email test@example.invalid
echo hello > a.txt && commit init
og=$PWD
expect "ops guard: no charter, every command passes" 0 "" ohook "$og" "terraform apply"
mkdir -p docs/ops src
printf '# Charter\n\n## Free\n- `make restart`: staging only\n' > docs/ops/charter.md; commit "charter without Never"
expect "ops guard: a charter with no Never section passes" 0 "" ohook "$og" "terraform apply"
{
  printf '\n## Never\n<!-- one per line -->\n'
  printf -- '- `terraform +(apply|destroy)`: infrastructure is the user'"'"'s\n'
  printf -- '- `[unclosed`: a pattern that does not compile\n'
  printf -- '* `--live( |$)`: sends to real customers\n'
  printf -- '+ `kubectl +delete`: a plus as the list marker\n'
  printf -- '- `` echo `date` > /srv ``: a pattern that holds a backtick\n'
  printf '\n## Notes\n- `git status`: listed after the section, so not refused\n'
} >> docs/ops/charter.md; commit "charter with Never"
expect "ops guard: a listed command is refused" 2 "under ## Never" ohook "$og" "terraform apply -auto-approve"
expect "ops guard: the refusal names the pattern" 2 'terraform +(apply|destroy)' ohook "$og" "cd infra && terraform   destroy"
expect "ops guard: a pattern after one that does not compile still refuses" 2 "--live" ohook "$og" "./bin/send-invoices --live"
expect "ops guard: another command passes" 0 "" ohook "$og" "terraform plan"
expect "ops guard: a line of ## Free is not a refusal" 0 "" ohook "$og" "make restart"
expect "ops guard: a list after the section is not a refusal" 0 "" ohook "$og" "git status"
expect "ops guard: a subdirectory answers to the same charter" 2 "under ## Never" ohook_from "$work" "$og/src" "terraform apply"
expect "ops guard: a + list marker is read" 2 "kubectl +delete" ohook "$og" "kubectl delete pod web"
expect "ops guard: a pattern between double backticks is read" 2 "under ## Never" ohook "$og" "echo \`date\` > /srv"
expect "ops guard: --list prints what HEAD enforces" 1 "kubectl +delete" bash "$opsguard" --list
expect "ops guard: --list names a pattern that does not compile" 1 'cannot compile `[unclosed`' bash "$opsguard" --list
expect "ops guard: --list leaves that pattern out of what it prints" 1 "" bash -c "bash '$opsguard' --list 2>/dev/null | grep -F unclosed"
printf '##\tNever ##\n- `only-in-the-file`\n##\tFree\n- `free-line`\n\n## Never\n* `second-section`\n# Appendix\n- `appendix-line`\n' > "$work/draft.md"
expect "ops guard: --list reads the file it is given, and a section ends at a heading of its level or above" 0 "" \
  bash -c "[ \"\$(bash '$opsguard' --list '$work/draft.md' | tr '\n' ,)\" = only-in-the-file,second-section, ]"
expect "ops guard: --list fails on a file it cannot read" 1 "cannot read" bash "$opsguard" --list "$work/absent.md"
oraw() { printf '{"cwd":"%s","tool_input":{"command":"%s"}}' "$1" "$2" | bash "$opsguard"; }   # JSON escapes as given
long=$(printf 'echo %s\\n' $(seq 1 60000))
expect "ops guard: a match on the first line of a very long command is refused" 2 "under ## Never" oraw "$og" "terraform apply\\n$long"
expect "ops guard: input it cannot read is refused where a charter is" 2 "cannot read the hook input" \
  bash -c "cd '$work' && printf '{\"cwd\":\"%s\", broken' '$og' | bash '$opsguard'"
expect "ops guard: input it cannot read passes where no charter is" 0 "" \
  bash -c "cd '$work' && printf '{\"cwd\":\"%s\", broken' '$work' | bash '$opsguard'"
expect "ops guard: a message quoting a refused command is refused" 2 "say it in other words" ohook "$og" "git commit -m \"asked the user to run terraform apply\""
printf '# Charter\n' > docs/ops/charter.md
expect "ops guard: an uncommitted edit of the charter changes nothing" 2 "under ## Never" ohook "$og" "terraform apply"
git checkout -q -- docs/ops/charter.md
expect "ops guard: setting the switch in a command is refused" 2 "the user's switch" ohook "$og" "BSTACK_NO_ENFORCE=1 terraform plan"
expect "ops guard: the user's switch turns it off" 0 "" ohook "$og" "terraform apply" BSTACK_NO_ENFORCE=1
expect "ops guard: reading the switch passes" 0 "" ohook "$og" "printenv BSTACK_NO_ENFORCE"
expect "ops guard: a ~ path without HOME passes" 0 "" ohook "$og" "ls ~/docs" -u HOME
# another repository reached from outside: a home folder with the product nested in it
mkdir "$work/home" && cd "$work/home" && git init -q -b main . || exit 2
git config user.name test && git config user.email test@example.invalid
echo home > README.md && commit init
git clone -q "$og" product
expect "ops guard: cd into a product meets its charter" 2 "under ## Never" ohook "$work/home" "cd product && terraform apply"
expect "ops guard: a subshell that cds is seen" 2 "under ## Never" ohook "$work/home" "(cd \"product\"; terraform destroy)"
expect "ops guard: a path into a product meets its charter" 2 "--live" ohook "$work/home" "product/a.txt --live"
expect "ops guard: a path after = names the repository" 2 "under ## Never" ohook "$work/home" "env CONFIG=product/a.txt terraform apply"
expect "ops guard: the home repo's own commands pass" 0 "" ohook "$work/home" "terraform apply"
many=$(printf 'w%s ' $(seq 1 300))
expect "ops guard: a path after hundreds of words is still seen" 2 "under ## Never" ohook "$work/home" "echo $many; cd product && terraform apply"
expect "ops guard: a command that only names the product passes" 0 "" ohook "$work/home" "git -C product status"
expect "ops guard: a path that does not exist yet names its repository" 2 "under ## Never" ohook "$work/home" "touch product/new/file.txt # terraform apply"
expect "ops guard: one cd after another is followed" 2 "under ## Never" ohook "$work" "cd home && cd product && terraform apply"
git clone -q "$og" "Project Two"
expect "ops guard: a quoted path with a space is one path" 2 "under ## Never" ohook "$work/home" "cd 'Project Two' && terraform apply"
expect "ops guard: an escaped space stays in its path" 2 "under ## Never" ohook "$work/home" "cd Project\\ Two && terraform apply"
rm -rf "Project Two"
# thousands of paths: the hook has 30 seconds
quick() { local s=$SECONDS st; "$@"; st=$?; [ $((SECONDS - s)) -lt 10 ] || { echo "took $((SECONDS - s)) s"; return 99; }; return $st; }
mkdir "$work/many" && cd "$work/many" && git init -q -b main . || exit 2
dirs=$(printf 'dir%s ' $(seq 1 3000))
# shellcheck disable=SC2086  # one directory a word
mkdir $dirs
expect "ops guard: a command naming 3000 directories is decided in time" 0 "" quick ohook "$work/many" "du -sh $dirs"
cd "$work/home" || exit 2
expect "ops guard: the session's project answers from another cwd" 2 "under ## Never" ohook "$work" "terraform apply" CLAUDE_PROJECT_DIR="$og"
# taking a line out of ## Never is the user's commit
cd "$og" || exit 2
grep -v 'terraform' docs/ops/charter.md > c.tmp && mv c.tmp docs/ops/charter.md
expect "ops guard: a commit of a charter that lost a line is refused" 2 "Only the user commits" ohook "$og" "git commit -am \"ops: charter\""
expect "ops guard: git -C … commit is a commit" 2 "Only the user commits" ohook "$work" "git -C og commit -am x"
expect "ops guard: a commit behind a quoted option is a commit" 2 "Only the user commits" ohook "$og" "git -c core.editor=\"a|b\" 'commit' -am x"
expect "ops guard: git log --committer is not a commit" 0 "" ohook "$og" "git log --committer=Ben"
expect "ops guard: HEAD^{commit} is not a commit" 0 "" ohook "$og" "git rev-parse HEAD^{commit}"
git add docs/ops/charter.md && git checkout -q HEAD -- a.txt
git show HEAD:docs/ops/charter.md > docs/ops/charter.md
expect "ops guard: a staged charter that lost a line is refused" 2 "Only the user commits" ohook "$og" "git commit -m \"ops: charter\""
git reset -q --hard HEAD
awk '{ print } /^## Never/ { print "- `kubectl delete`: the cluster is the user\047s" }' docs/ops/charter.md > c.tmp \
  && mv c.tmp docs/ops/charter.md
git add docs/ops/charter.md
expect "ops guard: a commit that only adds lines passes" 0 "" ohook "$og" "git commit -m \"ops: one more line\""
git reset -q --hard HEAD

# a repository that is built, not operated: the plan carries the list
cd "$work" && git init -q -b main ogp && cd ogp || exit 2
git config user.name test && git config user.email test@example.invalid
mkdir docs && printf '# Plan\n\n## Environments\n| environment | where |\n' > docs/plan.md && commit "plan without Never"
ogp=$PWD
expect "ops guard: a plan with no Never section passes" 0 "" ohook "$ogp" "git push --force origin main"
{
  printf '\n## Never\n<!-- What no agent runs here. -->\n'
  printf -- '- `git +([^;&|]* +)?push( +[^;&|]*)? +(--force|-[a-zA-Z]*f[a-zA-Z]*|["'"'"']?\\+[^ ;&|]+)([ ;&|)]|$)`: a forced push rewrites what others have\n'
  printf -- '- `rm +(-[a-zA-Z-]+ +)+["'"'"']?(/|~|\\$HOME|\\$\\{HOME\\})["'"'"']?/?\\*?["'"'"']?([ ;&|)]|$)`: deletes the home folder or the disk\n'
  printf '\n## Scope\n- `git status`: listed after the section, so not refused\n'
} >> docs/plan.md; commit "plan with Never"
expect "ops guard: a plan's list refuses a forced push and names the plan" 2 "ogp/docs/plan.md. No agent runs this here" ohook "$ogp" "git push --force origin main"
expect "ops guard: -f after the remote is a forced push" 2 "under ## Never" ohook "$ogp" "cd . && git push origin main -f"
expect "ops guard: a forced push followed by another command is refused" 2 "under ## Never" ohook "$ogp" "git push -f; echo done"
expect "ops guard: a forced push through git -C is refused" 2 "under ## Never" ohook "$ogp" "git -C . push --force origin main"
expect "ops guard: -f joined to another short flag is a forced push" 2 "under ## Never" ohook "$ogp" "git push -fu origin main"
expect "ops guard: a delete of the home folder followed by another command is refused" 2 "under ## Never" ohook "$ogp" "rm -rf ~/; echo done"
expect "ops guard: a push that forces nothing passes" 0 "" ohook "$ogp" "git push -u origin fix-f"
expect "ops guard: --force-with-lease passes" 0 "" ohook "$ogp" "git push --force-with-lease origin fix"
expect "ops guard: a + before the refspec is a forced push" 2 "under ## Never" ohook "$ogp" "git push origin +fix:main"
printf 'git push origin +feature:main\ngit push --force-with-lease origin fix\ngit push -fu origin main\ngit push origin "+feature:main"\n' > "$work/try-template.txt"
tpl=$root/plugins/bstack/templates/plan.md.template
expect "ops guard: the plan template's list refuses a + refspec" 0 'refused  git push origin +feature:main' bash "$opsguard" --try "$work/try-template.txt" "$tpl"
expect "ops guard: and a joined -f" 0 'refused  git push -fu origin main' bash "$opsguard" --try "$work/try-template.txt" "$tpl"
expect "ops guard: and a refspec in quotes" 0 'refused  git push origin "+feature:main"' bash "$opsguard" --try "$work/try-template.txt" "$tpl"
expect "ops guard: and leaves a push with a lease" 0 'allowed  git push --force-with-lease origin fix' bash "$opsguard" --try "$work/try-template.txt" "$tpl"
expect "ops guard: a recursive delete of the home folder is refused" 2 "under ## Never" ohook "$ogp" "rm -rf ~/"
expect "ops guard: a quoted \$HOME is the home folder" 2 "under ## Never" ohook "$ogp" 'rm -fr "$HOME"'
expect "ops guard: a stray space after / is refused" 2 "under ## Never" ohook "$ogp" "rm -rf / tmp/build"
expect "ops guard: a delete below a folder passes" 0 "" ohook "$ogp" "rm -rf ./build /tmp/x ~/code/x"
expect "ops guard: everything in the home folder is the home folder" 2 "under ## Never" ohook "$ogp" "rm -rf ~/*"
expect "ops guard: everything on the disk is the disk" 2 "under ## Never" ohook "$ogp" "rm -rf /*"
expect "ops guard: everything below a folder passes" 0 "" ohook "$ogp" "rm -rf /tmp/build/* ~/code/x/*"
printf 'rm -rf /*\nrm -rf ~/*\nrm -rf $HOME/*\nrm -rf ${HOME}\nrm -rf "$HOME"/*\nrm -rf "${HOME}/"\nrm -rf /tmp/build/*\nrm -rf ~/code/x\n' > "$work/try-rm.txt"
expect "ops guard: the plan template's list refuses everything on the disk" 0 'refused  rm -rf /*  by' bash "$opsguard" --try "$work/try-rm.txt" "$tpl"
expect "ops guard: and everything in the home folder" 0 'refused  rm -rf ~/*  by' bash "$opsguard" --try "$work/try-rm.txt" "$tpl"
expect "ops guard: and everything under \$HOME" 0 'refused  rm -rf $HOME/*  by' bash "$opsguard" --try "$work/try-rm.txt" "$tpl"
expect "ops guard: and \$HOME in braces" 0 'refused  rm -rf ${HOME}  by' bash "$opsguard" --try "$work/try-rm.txt" "$tpl"
expect "ops guard: and a star after the quoted \$HOME" 0 'refused  rm -rf "$HOME"/*  by' bash "$opsguard" --try "$work/try-rm.txt" "$tpl"
expect "ops guard: and the braces in quotes" 0 'refused  rm -rf "${HOME}/"  by' bash "$opsguard" --try "$work/try-rm.txt" "$tpl"
expect "ops guard: and leaves everything below a folder" 0 'allowed  rm -rf /tmp/build/*' bash "$opsguard" --try "$work/try-rm.txt" "$tpl"
expect "ops guard: and a folder below the home folder" 0 'allowed  rm -rf ~/code/x' bash "$opsguard" --try "$work/try-rm.txt" "$tpl"
expect "ops guard: a list after the plan's section is not a refusal" 0 "" ohook "$ogp" "git status"
expect "ops guard: --list prints the plan's patterns" 0 'push( +' bash "$opsguard" --list
git switch -q -c pm/S1-1-a; mkdir src && echo x > src/a.txt && commit "story work"
expect "ops guard: a story branch answers to the plan it carries" 2 "under ## Never" ohook "$ogp/src" "git push -f"
git switch -q main
mkdir -p docs/ops && printf '# Charter\n\n## Never\n- `terraform +destroy`: the user'"'"'s\n' > docs/ops/charter.md; commit "charter beside the plan"
expect "ops guard: with both files, the charter's line is refused and named" 2 "$ogp/docs/ops/charter.md" ohook "$ogp" "terraform destroy"
expect "ops guard: with both files, the plan's line is still refused" 2 "$ogp/docs/plan.md" ohook "$ogp" "git push -f"
expect "ops guard: --list prints both files' patterns" 0 "" \
  bash -c "[ \"\$(bash '$opsguard' --list | wc -l | tr -d ' ')\" = 3 ]"
grep -v 'a forced push rewrites' docs/plan.md > p.tmp && mv p.tmp docs/plan.md
expect "ops guard: a commit of a plan that lost a line is refused" 2 "the docs/plan.md to be committed lacks" ohook "$ogp" "git commit -am \"plan: next phase\""
git checkout -q -- docs/plan.md
printf -- '- FR-009: one more requirement\n' >> docs/plan.md
expect "ops guard: a commit that changes the plan elsewhere passes" 0 "" ohook "$ogp" "git commit -am \"plan: FR-009\""
git checkout -q -- docs/plan.md
expect "ops guard: the user's switch turns the plan's list off" 0 "" ohook "$ogp" "git push -f" BSTACK_NO_ENFORCE=1
# the hook runs before the call: a call that changes the file and commits cannot be read
expect "ops guard: an edit of the plan and a commit in one call is refused" 2 "commits in one go" ohook "$ogp" "sed -i.bak '/forced push/d' docs/plan.md && git commit -am \"plan: tidy\""
expect "ops guard: a redirect into the plan and a commit in one call is refused" 2 "commits in one go" ohook "$ogp" "git show HEAD~1:docs/plan.md > docs/plan.md; git commit -am x"
expect "ops guard: a checkout of the plan and a commit in one call is refused" 2 "commits in one go" ohook "$ogp" "git checkout HEAD~1 -- docs/plan.md && git commit -m x"
expect "ops guard: git add of the plan and a commit in one call passes" 0 "" ohook "$ogp" "git add docs/plan.md && git commit -m \"plan: FR-009 in docs/plan.md\""
expect "ops guard: reading the plan and committing in one call passes" 0 "" ohook "$ogp" "grep -c Never docs/plan.md; cat docs/plan.md > /dev/null && git commit -m x --allow-empty"
expect "ops guard: an edit whose script holds a semicolon is still seen" 2 "commits in one go" ohook "$ogp" "sed -i.bak '1d;3d' docs/plan.md && git commit -am docs"
expect "ops guard: printing the plan with sed and committing passes" 0 "" ohook "$ogp" "sed -n '1,40p' docs/plan.md && git commit -m docs --allow-empty"
expect "ops guard: copying the plan elsewhere and committing passes" 0 "" ohook "$ogp" "cp docs/plan.md /tmp/plan.bak; git commit -m docs --allow-empty"
expect "ops guard: copying over the plan and committing is refused" 2 "commits in one go" ohook "$ogp" "cp /tmp/plan.bak docs/plan.md; git commit -am docs"
# a merge or a rebase that brings in another commit's removal of a line
git branch -q before "$(git rev-list --max-parents=0 HEAD)"
git switch -q -c feature main; grep -v 'a forced push rewrites' docs/plan.md > p.tmp && mv p.tmp docs/plan.md
commit "plan without the forced push line"; git switch -q main
echo more > main.txt; commit "main moves on"
expect "ops guard: a merge of a branch that took a line out is refused" 2 "has taken" ohook "$ogp" "git merge --no-ff feature"
expect "ops guard: the refusal names the file the line left" 2 "out of docs/plan.md" ohook "$work" "git -C ogp merge feature"
expect "ops guard: a rebase onto that branch is refused" 2 "has taken" ohook "$ogp" "git rebase feature"
expect "ops guard: git merge-base reads and passes" 0 "" ohook "$ogp" "git merge-base HEAD feature"
expect "ops guard: git log --merges reads and passes" 0 "" ohook "$ogp" "git log --merges feature"
expect "ops guard: a merge of a branch cut before the line was written passes" 0 "" ohook "$ogp" "git merge --no-ff before"
expect "ops guard: a merge of a branch that changed nothing there passes" 0 "" ohook "$ogp" "git merge --no-ff pm/S1-1-a"
git switch -q pm/S1-1-a
expect "ops guard: a story branch taking another branch in is held to the list" 2 "has taken" ohook "$ogp" "git merge feature"
git switch -q -c pm/S1-2-b main; printf -- '\n## Delivery\n- Integration branch: `feature`\n' >> docs/plan.md; commit "a plan that integrates on feature"
expect "ops guard: a story branch taking its integration branch in passes" 0 "" ohook "$ogp" "git merge feature"
git switch -q main
git config branch.main.remote . && git config branch.main.merge refs/heads/feature
expect "ops guard: a merge that names no commit takes the upstream" 2 "has taken" ohook "$ogp" "git merge"
expect "ops guard: a rebase that names no commit takes the upstream" 2 "has taken" ohook "$ogp" "git rebase"
expect "ops guard: git merge --abort names nothing" 0 "" ohook "$ogp" "git merge --abort"
git config --unset branch.main.merge; git config --unset branch.main.remote
expect "ops guard: a merge split over two lines is read" 2 "has taken" oraw "$ogp" 'git merge --no-ff \\\nfeature'
# a write to a folder above the file, or to everything, and a commit in one call
expect "ops guard: restoring the folder above the plan and committing is refused" 2 "commits in one go" ohook "$ogp" "git restore --source=feature docs && git commit -am sync"
expect "ops guard: checking everything out of a branch and committing is refused" 2 "commits in one go" ohook "$ogp" "git checkout feature -- . && git commit -am sync"
expect "ops guard: removing the folder above the plan and committing is refused" 2 "commits in one go" ohook "$ogp" "rm -rf docs && git commit -am tidy"
expect "ops guard: a script given the plan's name and a commit is refused" 2 "commits in one go" ohook "$ogp" "bash tools/rewrite.sh docs/plan.md && git commit -am x"
expect "ops guard: a new branch and a commit in one call passes" 0 "" ohook "$ogp" "git checkout -b topic && git commit -m x --allow-empty"
expect "ops guard: removing another folder and committing passes" 0 "" ohook "$ogp" "rm -rf dist/* build && git add -A && git commit -m tidy"
expect "ops guard: an arrow in a commit message writes nothing" 0 "" ohook "$ogp" "git commit --allow-empty -m \"docs: parity 98 -> docs/plan.md\""
# what a commit can take: the user's draft in the work tree stops only a commit that would take it
echo OK > docs/ops/status.txt; echo first > docs/ops/log.md; commit "the operator's records"
grep -v 'a forced push rewrites' docs/plan.md > p.tmp && mv p.tmp docs/plan.md
printf '# Charter\n\n## Never\n' > docs/ops/charter.md; echo DOWN > docs/ops/status.txt
expect "ops guard: a commit of named paths leaves the user's draft of the plan alone" 0 "" ohook "$ogp" "git commit -m \"ops: G1 down\" -- docs/ops/status.txt docs/ops/log.md"
expect "ops guard: and so with those paths staged in the same call" 0 "" ohook "$ogp" "git add docs/ops/status.txt && git commit -m \"ops: G1 down\" -- docs/ops/status.txt"
expect "ops guard: a commit of what is staged leaves the draft alone" 0 "" ohook "$ogp" "git commit -m \"docs: note\""
expect "ops guard: a commit of paths that cover the plan is held to the draft" 2 "to be committed lacks" ohook "$ogp" "git commit -m docs -- docs"
expect "ops guard: git add -A and a commit take the draft" 2 "to be committed lacks" ohook "$ogp" "git add -A && git commit -m docs"
expect "ops guard: a commit inside a shell's -c is held to the work tree" 2 "to be committed lacks" ohook "$ogp" "bash -c 'git commit -m docs'"
expect "ops guard: git add -A of one path takes that path alone" 0 "" ohook "$ogp" "git add -A docs/ops/status.txt && git commit -m status"
expect "ops guard: a heredoc message is data to a commit of named paths" 0 "" oraw "$ogp" 'git commit -F - -- docs/ops/status.txt <<'"'"'EOF'"'"'\nops: status after the last commit -> docs/plan.md\nEOF'
expect "ops guard: a message with an arrow and a path leaves a commit of named paths alone" 0 "" ohook "$ogp" "git commit -m \"fix(ops): parity 98 -> docs/ops/charter.md\" -- docs/ops/status.txt"
git add docs/plan.md docs/ops/charter.md   # now the draft is staged
expect "ops guard: brackets in a message hide no staged draft" 2 "to be committed lacks" ohook "$ogp" "git commit -m \"chore(plan): tidy\""
expect "ops guard: nor with git add -A before it" 2 "to be committed lacks" ohook "$ogp" "git add -A && git commit -m \"chore(plan): tidy\""
expect "ops guard: a redirect after the message is no path" 2 "to be committed lacks" ohook "$ogp" "git commit -m tidy 2>&1"
expect "ops guard: :/ covers every file" 2 "to be committed lacks" ohook "$ogp" "git commit -m tidy -- :/"
expect "ops guard: a path below -C is read from there" 2 "to be committed lacks" ohook "$ogp" "git -C docs commit -m tidy -- ops/charter.md"
expect "ops guard: a heredoc message hides no staged draft" 2 "to be committed lacks" oraw "$ogp" 'git commit -F - <<'"'"'EOF'"'"'\nplan: sync\nEOF'
expect "ops guard: the file -nF is given is no path" 2 "to be committed lacks" ohook "$ogp" "git commit -nF /tmp/msg.txt"
expect "ops guard: a doubled slash names the same file" 2 "to be committed lacks" ohook "$ogp" "git commit -m sync -- docs//plan.md"
git reset -q --hard HEAD
mkdir -p "$work/grp" && git clone -q "$ogp" "$work/grp/prod"
expect "ops guard: one -C after another is followed" 2 "under ## Never" ohook "$work" "git -C grp -C prod push -f"
expect "ops guard: a -C after a cd is followed" 2 "under ## Never" ohook "$work" "cd grp && git -C prod push -f"
mkdir -p "$work/my group" && git clone -q "$ogp" "$work/my group/prod"
expect "ops guard: a quoted folder with a blank is followed" 2 "under ## Never" ohook "$work" "git -C \"my group\" -C prod push -f"
expect "ops guard: and after a cd" 2 "under ## Never" ohook "$work" "cd \"my group\" && git -C prod push -f"
# what a shell lets a merge look like
expect "ops guard: a redirect before the branch hides nothing" 2 "has taken" ohook "$ogp" "git merge --no-ff 2>&1 feature"
expect "ops guard: an apostrophe in a heredoc message hides no merge after it" 2 "has taken" oraw "$ogp" 'git commit --allow-empty -F - <<'"'"'EOF'"'"'\nDon'"'"'t change it\nEOF\ngit merge feature'
expect "ops guard: an escaped quote in a message hides no branch" 2 "has taken" ohook "$ogp" "git merge --no-ff -m \"6\\\" pipe\" feature"
expect "ops guard: a name split over two lines is one name" 2 "has taken" oraw "$ogp" 'git merge fea\\\nture'
expect "ops guard: restoring :/ and committing is refused" 2 "commits in one go" ohook "$ogp" "git restore --source=feature -- :/ && git commit -am sync"
expect "ops guard: -C . names no folder to write" 0 "" ohook "$ogp" "git -C . checkout -b topic && git commit -am init"
expect "ops guard: a rebase onto a branch that took a line out is refused" 2 "has taken" ohook "$ogp" "git rebase --onto=feature before"
expect "ops guard: a rebase that only leaves such a branch out passes" 0 "" ohook "$ogp" "git rebase --onto main feature"
git switch -q feature; git switch -q main
expect "ops guard: - is the branch before this one" 2 "has taken" ohook "$ogp" "git merge -"
git config branch.main.remote . && git config branch.main.merge refs/heads/feature
expect "ops guard: a comment is no commit named" 2 "has taken" ohook "$ogp" "git merge # the upstream"
git config branch.main.merge refs/heads/before && git config --add branch.main.merge refs/heads/feature
expect "ops guard: an upstream of several branches is refused" 2 "several branches at once" ohook "$ogp" "git merge"
git config --unset-all branch.main.merge; git config --unset branch.main.remote
git switch -q -c pm/S1-3-c main; printf -- '\n## Overview\n- Integration branch: feature\n\n## Delivery\n- Integration branch: main\n' >> docs/plan.md; commit "feature named outside Delivery"
expect "ops guard: an integration branch named outside Delivery exempts nothing" 2 "has taken" ohook "$ogp" "git merge feature"
git switch -q main
expect "ops guard: a write inside if … then is seen" 2 "commits in one go" ohook "$ogp" "if git restore --source=feature docs; then git commit -am sync; fi"
expect "ops guard: a write behind timeout is seen" 2 "commits in one go" ohook "$ogp" "timeout 30 git restore --source=feature docs && git commit -am sync"
expect "ops guard: what --git-dir is given is no subcommand" 2 "has taken" ohook "$ogp" "git --git-dir .git merge feature"
expect "ops guard: an escaped quote opens no quote" 2 "has taken" ohook "$ogp" "echo \\\" && git merge feature"
expect "ops guard: a new branch whose name ends like a folder writes nothing" 0 "" ohook "$ogp" "git checkout -b fix/docs && git commit --allow-empty -m x"
expect "ops guard: a subshell's cd ends with it" 2 "under ## Never" ohook "$work" "(cd elsewhere && ls); cd grp && git -C prod push -f"
expect "ops guard: an option after cd is no folder" 2 "under ## Never" ohook "$work" "cd -P grp && git -C prod push -f"
# --try: what the list would do with a command, without running it
printf 'git push --force origin main\ngit push origin main\n\nrm -rf "$HOME"\n' > "$work/try.txt"
expect "ops guard: --try names the pattern that refuses a line" 0 'refused  git push --force origin main  by `git +' bash "$opsguard" --try "$work/try.txt"
expect "ops guard: --try says what is allowed" 0 "allowed  git push origin main" bash "$opsguard" --try "$work/try.txt"
printf '## Never\n- `rm +-rf`: a draft\n' > "$work/draft-never.md"
expect "ops guard: --try reads the list of the file it is given" 0 'refused  rm -rf "$HOME"  by `rm +-rf`' bash "$opsguard" --try "$work/try.txt" "$work/draft-never.md"
expect "ops guard: --try with that file allows what HEAD refuses" 0 "allowed  git push --force origin main" bash "$opsguard" --try "$work/try.txt" "$work/draft-never.md"
expect "ops guard: --try without a commands file is wrong use" 1 "needs a file of commands" bash "$opsguard" --try
expect "ops guard: a call that uses --try passes the live hook" 0 "" ohook "$ogp" "bash /plugin/scripts/ops-guard.sh --try tmp/never-try.txt docs/plan.md"
cd "$work" || exit 2

# --- wiki-index.sh ---
# index <name> <wanted line, whole> / noindex <name> <text>: what the written index holds.
index() { expect "$1" 0 "" grep -qxF -- "$2" "$wh/wiki/index.md"; }
noindex() { expect "$1" 1 "" grep -qF -- "$2" "$wh/wiki/index.md"; }
expect "wiki index: outside a repository it asks for the home repo" 2 "name the home repo" bash "$wikiindex"
git init -q -b main "$work/wikihome"; wh=$work/wikihome; cd "$wh" || exit 2
expect "wiki index: a home with no wiki gets an index of no pages" 0 "0 pages, written" bash "$wikiindex"
index "wiki index: the index says it is never edited" "<!-- Written by wiki-index.sh from the line under each page's title. Change the page and run it again: never edit this file. -->"
mkdir -p wiki/raw && echo source > wiki/raw/note.md
printf '# Money\nStandard: amounts are integer pence,\nconverted at the edge.\n\nMore.\n' > wiki/money.md
printf -- '---\ntags: x\n---\n\n# Billing [contract]\n\ncontract:   storefront calls billing\r\n\n## Detail\n' > wiki/billing-contract.md
printf 'Words the user wrote.\nA second line.\n' > wiki/eu-only.md
printf '# Release days\n\n## When\nTuesdays\n' > wiki/release-days.md
printf '# Words\nGlossary: what the three share\n' > 'wiki/the glossary.md'
printf '# Retro\nLesson: gate before merge\n' > wiki/z.md
expect "wiki index: pages with no kind are named" 0 "eu-only.md, release-days.md" bash "$wikiindex"
index "wiki index: a wrapped line is one line, under its kind" "- [Money](money.md): amounts are integer pence, converted at the edge."
index "wiki index: front matter, brackets, case and a carriage return are no obstacle" "- [Billing contract](billing-contract.md): storefront calls billing"
index "wiki index: a page with no title takes its file's name, under Other" "- [eu-only](eu-only.md): Words the user wrote. A second line."
index "wiki index: a page with no line under its title is still listed" "- [Release days](release-days.md)"
index "wiki index: a file name with a space still links" "- [Words](<the glossary.md>): what the three share"
noindex "wiki index: a source under raw/ is no page" "note"
expect "wiki index: the headings come in one order" 0 "" bash -c \
  "[ \"\$(grep '^## ' wiki/index.md | tr '\n' ',')\" = '## Contracts between products,## Standards,## Glossary,## Lessons,## Other,' ]"
expect "wiki index: a second run writes nothing" 0 "6 pages, unchanged" bash "$wikiindex"
mv wiki/z.md wiki/lessons.md
rm wiki/release-days.md; echo 'a line by hand' >> wiki/index.md
expect "wiki index: a renamed page, a deleted one and a hand edit are put right" 0 "5 pages, written" bash "$wikiindex"
index "wiki index: the renamed page is listed under its new name" "- [Retro](lessons.md): gate before merge"
noindex "wiki index: the old name is gone" "z.md"
noindex "wiki index: the deleted page is gone" "release-days"
noindex "wiki index: the hand edit is gone" "a line by hand"
expect "wiki index: it stages nothing" 0 "" bash -c "[ -z \"\$(git diff --cached --name-only)\" ]"
cd "$work" || exit 2
expect "wiki index: a named folder is read from anywhere" 0 "5 pages, unchanged" bash "$wikiindex" "$wh"
cd "$wh" || exit 2
kept='# Wiki

## Standards
- [money](money.md): the line someone wrote by hand
'
printf '%s' "$kept" > wiki/index.md
expect "wiki index: an index kept by hand is left alone" 1 "Put each line into its page first" bash "$wikiindex"
expect "wiki index: and its lines are still there" 0 "" grep -qF "the line someone wrote by hand" wiki/index.md
expect "wiki index: --replace writes over it" 0 "5 pages, written" bash "$wikiindex" --replace
noindex "wiki index: then the hand-kept line is gone" "the line someone wrote by hand"
for line in '1. [Money](money.md) kept by number' '  - [Money](money.md): kept on an indented line' \
  'See [the words](<the glossary.md>) and more' '- [Money](money.md "the title"): kept with a title' \
  'See [Money](<money.md> "title") keep me' '- [Money](money.md#money): kept with a fragment' \
  "- [Money](money.md 'the title'): kept with a title in single quotes" 'A note somebody typed, with no link in it'; do
  printf '# Wiki\n\n%s\n' "$line" > wiki/index.md
  expect "wiki index: a hand-kept link is seen in: $line" 1 "Put each line into its page first" bash "$wikiindex"
done
printf '# Wiki\n\n[Money][m] kept by reference\n\n[m]: money.md "Money"\n' > wiki/index.md
expect "wiki index: a hand-kept link by reference is seen" 1 "Put each line into its page first" bash "$wikiindex"
printf '# Wiki\n\n[Money][m] kept by reference\n\n[m]:\n  money.md\n' > wiki/index.md
expect "wiki index: and one whose target stands on the next line" 1 "Put each line into its page first" bash "$wikiindex"
printf '# Wiki\n\n## Contracts between products\n- [<page>](<file>.md): <one line>\n\n## Standards\n' > wiki/index.md
expect "wiki index: an index that links no page here is written anew unasked" 0 "5 pages, written" bash "$wikiindex"
expect "wiki index: a third argument is wrong use" 2 "usage" bash "$wikiindex" --replace "$wh" more
cd "$work" || exit 2

printf '%s checks, %s failed\n' "$n" "$fails"
[ "$fails" -eq 0 ]
