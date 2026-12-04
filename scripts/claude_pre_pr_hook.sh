#!/bin/sh
# Claude Code PreToolUse hook on Bash: exit 2 blocks the command and shows Claude why.
input=$(cat)
command=$(printf '%s' "$input" | python3 -c 'import json, sys; print(json.load(sys.stdin)["tool_input"].get("command", ""))')
dir=$(printf '%s' "$input" | python3 -c 'import json, sys; print(json.load(sys.stdin)["cwd"])')
explicit_dir=$(printf '%s' "$command" | sed -nE 's/^cd ([^ ;&]+) *&&.*/\1/p' | sed "s|^~|$HOME|")
cd "${explicit_dir:-$dir}" 2>/dev/null || exit 0

repo=$(git remote get-url origin 2>/dev/null | sed -E 's|^.*github\.com[:/]||; s|\.git$||')
case "$repo" in
  shipthisco/shipthis-website|shipthisco/shipthis-www) exit 0 ;;
  shipthisco/*) ;;
  *) exit 0 ;;
esac

case "$command" in
  *"gh pr create"*)
    base=$(printf '%s' "$command" | sed -nE 's/.*(--base|-B)[ =]([^ ]+).*/\2/p')
    ;;
  *"git push"*)
    # No open PR yet means gh pr create runs the checks; with one, a push re-runs CI on it.
    base=$(gh pr view --json baseRefName -q .baseRefName 2>/dev/null) || exit 0
    ;;
  *)
    exit 0
    ;;
esac

output=$(sh "$(dirname "$0")/pre_pr.sh" $base 2>&1) && exit 0
printf 'Pre-PR checks failed; fix these before pushing or opening the pull request:\n%s\n' "$output" >&2
exit 2
