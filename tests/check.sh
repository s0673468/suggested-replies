#!/usr/bin/env bash
# Main path for install.sh in a throwaway HOME: install, reinstall (no change),
# uninstall (original text back, created file removed), only marked text touched.
set -euo pipefail
repo="$(cd "$(dirname "$0")/.." && pwd)"
home="$(mktemp -d)"; trap 'rm -rf "$home"' EXIT
mkdir -p "$home/.claude" "$home/.codex"
printf '# Mine\n\nkeep this line\n' > "$home/.claude/CLAUDE.md"
cp "$home/.claude/CLAUDE.md" "$home/original.md"
run() { env -u CLAUDE_CONFIG_DIR -u CODEX_HOME HOME="$home" bash "$repo/install.sh" "$@" >/dev/null; }
fail() { echo "FAIL: $*" >&2; exit 1; }
start='<!-- suggested-replies:start'

run
for f in "$home/.claude/CLAUDE.md" "$home/.codex/AGENTS.md"; do
  [ "$(grep -cF "$start" "$f")" = 1 ] || fail "block not added exactly once to $f"
done
grep -qx 'keep this line' "$home/.claude/CLAUDE.md" || fail "existing text lost"
cp "$home/.claude/CLAUDE.md" "$home/first.md"
run
cmp -s "$home/.claude/CLAUDE.md" "$home/first.md" || fail "reinstall changed the file"
run --uninstall
cmp -s "$home/.claude/CLAUDE.md" "$home/original.md" || fail "uninstall did not restore the original"
[ ! -e "$home/.codex/AGENTS.md" ] || fail "uninstall left a file it created"
rm -rf "$home/.codex"
run  # a missing agent is skipped, not created
[ ! -e "$home/.codex" ] || fail "created a config dir for a missing agent"
echo "check.sh: all passed"
