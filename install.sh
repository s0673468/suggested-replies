#!/usr/bin/env bash
# Install or update the managed block. Use --uninstall to remove it.
set -euo pipefail
umask 077

fail() { printf '%s\n' "$*" >&2; exit 1; }
mode=${1:-install}
[[ $# -le 1 && ( $mode == install || $mode == --uninstall ) ]] || fail "Usage: $0 [--uninstall]"
snippet="$(cd "$(dirname "$0")" && pwd)/snippet.md"
targets=(
  "${CLAUDE_CONFIG_DIR:-$HOME/.claude}/CLAUDE.md"
  "${CODEX_HOME:-$HOME/.codex}/AGENTS.md"
)
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT

# Return byte offsets so head and tail can copy the untouched text verbatim.
bounds() {
  LC_ALL=C awk '
    { offset = bytes; bytes += length($0) + 1 }
    # Never overlook an indented, inline or second marker within a block.
    tolower($0) ~ /<!--[[:space:]]*suggested-replies[[:space:]]*:[[:space:]]*(start|end)/ {
      sub(/\r$/, "")
      if ($0 == "<!-- suggested-replies:end -->") {
        if (!first || last) exit 1
        last = bytes
        next
      }
      if (first || $0 !~ /^<!-- suggested-replies:start([[:space:]].*)?-->$/ ||
          index($0, "-->") != length($0) - 2 || index(substr($0, 5), "<!--")) exit 1
      first = offset + 1
      if ($3 ~ /^gap=/) {
        if ($3 !~ /^gap=[12]$/ || !blank) exit 1
        gap = substr($3, 5) + 0
        if (offset <= gap) exit 1
      }
    }
    { blank = ($0 == "") }
    END { if (first && !last) exit 1; print first+0, last+0, gap+0 }
  ' "$1"
}

# Count only the line breaks we add. Never trim the surrounding instructions.
render() {
  local src=$1 dest=$2 span first last gap
  span=$(bounds "$src") || fail "Check the suggested-replies markers in $dest"
  read -r first last gap <<< "$span"
  if (( first )); then
    if [[ $mode == --uninstall ]]; then
      # A file without a final newline gained two. Keep one when a rule
      # has since been appended, so it stays separate from the original.
      if (( gap == 2 )) && [[ $(wc -c < "$src") -gt $last ]]; then gap=1; fi
      first=$((first - gap))
    fi
    if (( first > 1 )); then head -c "$((first - 1))" "$src"; fi
  else
    cat "$src"
    if [[ $mode == install && -s $src ]]; then
      gap=1
      if [[ -n $(tail -c 1 "$src") ]]; then gap=2; printf '\n'; fi
      printf '\n'
    fi
  fi
  if [[ $mode == install ]]; then
    if (( gap )); then
      sed "1s/suggested-replies:start/suggested-replies:start gap=$gap/" "$snippet"
    else
      cat "$snippet"
    fi
  fi
  if (( last )); then tail -c "+$((last + 1))" "$src"; fi
}

# Prepare both outputs before touching either file. Keep symlinks in place,
# including when the target becomes empty.
if [[ $mode == install ]]; then
  span=$(bounds "$snippet") || fail "Invalid snippet"
  [[ $span == "1 $(wc -c < "$snippet" | tr -d ' ') 0" ]] || fail "Expected one complete snippet"
fi
shared=false
if [[ ${targets[0]} -ef ${targets[1]} ]]; then shared=true; fi
for i in "${!targets[@]}"; do
  if [[ $shared == true && $i == 1 ]]; then continue; fi
  f=${targets[i]}
  if [[ ! -d ${f%/*} ]]; then echo "skip    $f (agent not installed)"; continue; fi
  if [[ -f $f ]]; then
    [[ -w $f ]] || fail "Cannot write $f"
    cat "$f" > "$work/$i.old"
  elif [[ -e $f || -L $f ]]; then
    fail "Expected a regular file at $f"
  else
    if [[ $mode == --uninstall ]]; then continue; fi
    [[ -w ${f%/*} ]] || fail "Cannot create $f"
    : > "$work/$i.old"
    : > "$work/$i.absent"
  fi
  render "$work/$i.old" "$f" > "$work/$i.new"
done
for i in "${!targets[@]}"; do
  f=${targets[i]}
  [[ -f $work/$i.new ]] || continue
  if cmp -s "$work/$i.old" "$work/$i.new"; then echo "unchanged $f"; continue; fi
  if [[ -e $work/$i.absent ]]; then
    [[ ! -e $f && ! -L $f ]] || fail "File appeared during install: $f"
  elif [[ ! -f $f ]] || ! cmp -s "$work/$i.old" "$f"; then
    fail "File changed during install: $f"
  fi
  if [[ ! -s $work/$i.new && ! -L $f && $shared == false ]]; then
    rm -f "$f"
  else
    if ! cat "$work/$i.new" > "$f" || ! cmp -s "$work/$i.new" "$f"; then
      trap - EXIT
      fail "Could not verify $f. The original copy is in $work/$i.old"
    fi
  fi
  echo "updated $f"
done
[[ $mode == --uninstall ]] || echo "Done. Start a new chat so your agent loads it."
