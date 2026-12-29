# Suggested Replies

## Now
The installer validates both instruction files before writing. A block at the
start of a file needs no prefix. When a new rule follows the block, removal
keeps the line break that separates it from a preceding rule.

## Next
Use a temporary home and exercise install, reinstall and uninstall. Compare
the remaining instructions byte for byte, including the final newline.

## Open
[#4](https://github.com/s0673468/suggested-replies/pull/4) covers two issues
with uninstalling. The local fixes passed on Linux and macOS. Check the
pull request for the current release state.

## Running
No installation is required to run the fixture tests.

## Waiting on the user
Nothing.

## How to resume
Run `shellcheck install.sh tests/check.sh` and `bash tests/check.sh`.
The test script makes its own home and never edits your real instructions.
