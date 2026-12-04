#!/bin/sh
# Runs the same org gate CI runs, then the repo's own checks (one command per line in .pr-checks).
set -e
base="${1:-$(gh repo view --json defaultBranchRef -q .defaultBranchRef.name)}"
git fetch -q --no-tags origin "+refs/heads/$base:refs/remotes/origin/$base"
gate="$(mktemp -d)/org_gate.py"
gh api -H "Accept: application/vnd.github.raw" repos/shipthisco/.github/contents/scripts/org_gate.py > "$gate"
python3 -I "$gate" "$(git merge-base "origin/$base" HEAD)"
[ -f .pr-checks ] || exit 0
grep -vE '^\s*(#|$)' .pr-checks | while read -r check; do
  echo "> $check"
  sh -c "$check" < /dev/null
done
