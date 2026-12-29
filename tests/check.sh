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

# Catch BSD head's rejection of zero-byte reads on Linux too. A newly
# created file starts with the block and has no prefix to copy.
mkdir "$home/bin"
real_head=$(command -v head)
export real_head
cat > "$home/bin/head" <<'EOF'
#!/usr/bin/env bash
if [[ ${1-} == -c && ${2-} == 0 ]]; then echo "invalid byte count" >&2; exit 1; fi
exec "$real_head" "$@"
EOF
chmod +x "$home/bin/head"
export PATH="$home/bin:$PATH"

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

# Simulate custom locations. Never use an inherited config or a real account.
one="$home/first agent"
two="$home/second agent"
mkdir "$one" "$two"
custom() {
  HOME="$home" CLAUDE_CONFIG_DIR="$one" CODEX_HOME="$two" bash "$repo/install.sh" "$@" >/dev/null
}
file="$one/CLAUDE.md"
other="$two/AGENTS.md"
end='<!-- suggested-replies:end -->'
for original in $'# Notes\n\n\n' $'Café ☕\r\n' 'no final newline'; do
  printf '%s' "$original" > "$file"
  cp "$file" "$home/before"
  custom
  cp "$file" "$home/installed"
  custom
  cmp "$file" "$home/installed" || fail "custom reinstall changed the file"
  custom --uninstall
  cmp "$file" "$home/before" || fail "changed text or line endings"
done

# If a new instruction now follows the block, it needs its own line.
for original in 'first rule' $'first rule\n'; do
  printf '%s' "$original" > "$file"
  custom
  printf '%s\n' '- added rule' >> "$file"
  cp "$file" "$home/installed"
  custom
  cmp "$file" "$home/installed" || fail "reinstall changed the separator"
  custom --uninstall
  printf 'first rule\n- added rule\n' > "$home/expected"
  cmp "$file" "$home/expected" || fail "joined unrelated instructions"
done

# Update an older block in place, including when it sits between two rules.
printf 'first\n%s v0 -->\nold\n%s\nlast\n\n' "$start" "$end" > "$file"
custom
{ printf 'first\n'; cat "$repo/snippet.md"; printf 'last\n\n'; } > "$home/expected"
cmp "$file" "$home/expected" || fail "moved or changed an existing block"
custom --uninstall
printf 'first\nlast\n\n' > "$home/expected"
cmp "$file" "$home/expected" || fail "removed text outside markers"

reject() {
  cp "$other" "$home/bad"
  for mode in install --uninstall; do
    if custom "$mode" 2>/dev/null; then fail "accepted ambiguous markers"; fi
    cmp "$file" "$home/expected" || fail "changed the first file before checking both"
    cmp "$other" "$home/bad" || fail "changed the malformed file"
  done
}
printf 'prefix\n%s v0 -->\nold\n%s\nsuffix\n' "$start" "$end" > "$file"
cp "$file" "$home/expected"
printf '%s v1 -->\nkeep these rules\n' "$start" > "$other"
reject
printf '%s\n' "$end" > "$other"
reject
printf '%s v1 -->\n%s v1 -->\n%s\n' "$start" "$start" "$end" > "$other"
reject
cat "$repo/snippet.md" "$repo/snippet.md" > "$other"
reject
printf 'prefix\n%s -->\n  %s\nKEEP THIS RULE\n%s\nsuffix\n' "$start" "$end" "$end" > "$other"
reject
printf 'prefix\n%s --> %s\nKEEP THIS RULE\n%s\nsuffix\n' "$start" "$end" "$end" > "$other"
reject
printf 'prefix\n%s -->\n\t%s v0 -->\nKEEP THIS RULE\n%s\nsuffix\n' "$start" "$start" "$end" > "$other"
reject

# Both names may point to one instruction file, even an empty one.
printf 'first\nlast\n\n' > "$file"
cp "$file" "$home/expected"
mv "$other" "$home/unused"
ln -s "$file" "$other"
custom
[ "$(grep -cF "$start" "$file")" = 1 ] || fail "duplicate block via a link"
custom --uninstall
cmp "$file" "$home/expected" || fail "link round trip changed instructions"
: > "$file"
custom
custom --uninstall
[ -L "$other" ] && [ -f "$other" ] && [ ! -s "$file" ] || fail "broke a shared link"
mv "$other" "$home/shared-link"
cp "$repo/snippet.md" "$home/link target"
ln -s "$home/link target" "$other"
custom --uninstall
[ -L "$other" ] && [ -f "$other" ] && [ ! -s "$other" ] || fail "did not clear a linked block"
if custom --typo 2>/dev/null; then fail "accepted an invalid option"; fi
mv "$home/link target" "$home/old target"
if custom 2>/dev/null; then fail "wrote through a dangling link"; fi
[ ! -e "$other" ] && [ ! -s "$file" ] || fail "wrote before rejecting a dangling link"
echo "check.sh: all passed"
