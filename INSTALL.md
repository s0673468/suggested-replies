# Install suggested replies: instructions for AI agents

You are an AI coding agent, and your user asked you to install this. It adds one
short instruction block to your global instructions. Afterwards, every reply ends
with two or three numbered next steps, and the user can answer with just a number.

## Steps

1. **Get the block.** It is everything in [`snippet.md`](snippet.md), including
   the two marker comments. Raw URL:
   `https://raw.githubusercontent.com/s0673468/suggested-replies/main/snippet.md`

2. **Find the global instruction files.** Only use agents whose config folder
   already exists on this machine:

   | Agent | File |
   | --- | --- |
   | Claude Code (also inside T3 Code) | `$CLAUDE_CONFIG_DIR/CLAUDE.md`, default `~/.claude/CLAUDE.md` |
   | Codex (also inside T3 Code) | `$CODEX_HOME/AGENTS.md`, default `~/.codex/AGENTS.md` |
   | Any other agent | Its global instruction file, if the user wants it (untested) |

   If the user asked for one project only, use that repository's `CLAUDE.md` or
   `AGENTS.md` instead.

3. **Add the block to each file.**
   - Check all files before writing. Stop if a marker is missing its partner,
     blocks overlap or a file contains multiple blocks. Leave the files intact
     and show the user where the markers need attention.
   - For one complete block, replace it in place. Preserve any `gap=1` or
     `gap=2` in the opening comment. It records how many line breaks the
     script added to separate the block from existing instructions.
   - If the file already has a similar rule (search for "suggested replies",
     "follow-up" or "next steps"), tell the user instead of adding a second one.
   - If a tool generates the file (its header says so), add the block to that
     tool's source instead, so the next sync doesn't erase it.
   - Otherwise, add one blank line and then the block at the end. Create the file
     if it doesn't exist.
   - Never change anything outside the markers. If the file is a symlink, write
     through it.

   Shortcut: if you can run shell commands, `git clone` this repository and run
   `./install.sh`. It adds or replaces the block for Claude Code and Codex. It
   does not look for similar rules or generated files, so do those two checks first.

4. **Check.** Read each file back and confirm the block appears exactly once.

5. **Report.** Tell the user which files changed and that the rule takes effect
   in a new chat. End your reply with a `Suggested replies:` list, so they see it working.

## Uninstall

Delete the lines from `<!-- suggested-replies:start` through
`<!-- suggested-replies:end -->`, or run `./install.sh --uninstall` from the
cloned folder. The script removes its own separator and preserves surrounding
blank lines. If you added text after the block, the script keeps the line
break needed to separate it from the preceding rule. It deletes a file only
if the block was all it held. Linked files stay in place even when empty.

## If the script stops

Back up both files and verify the copies before editing. If a marker is
missing, duplicated or nested, stop and inspect the copies with the user.

- **“Check the suggested-replies markers” after moving a block or changing
  line endings.** With exactly one complete block, check whether its original
  blank line has changed or disappeared. If so, remove only the ` gap=1` or
  ` gap=2` field from the opening comment. Leave the surrounding lines in
  place. Run the command again and compare those lines with the backup.
- **“Cannot write” during uninstall.** If the read-only file has no block,
  skip just that file for this command. For a read-only Claude file, run
  `CLAUDE_CONFIG_DIR=/dev/null ./install.sh --uninstall`. For a read-only
  Codex file, run `CODEX_HOME=/dev/null ./install.sh --uninstall`. Check that
  the other file lost only the managed block and its separator.
