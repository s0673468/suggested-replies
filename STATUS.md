# Suggested Replies

## Now
[#4](https://github.com/s0673468/suggested-replies/pull/4) merged as `6ba5bbb`.
The installer checks both files before writing and keeps rules on separate
lines after removal. Linux and macOS fixtures passed.

## Next
Use a temporary home to reproduce the cases below. Compare both files byte
for byte before and after each refusal, including the final newline.

## Open
Two cases stop before either file changes. See [recovery steps](INSTALL.md#if-the-script-stops).

- Moving a block to the top, replacing its blank line or converting the file
  to CRLF can leave an invalid `gap` marker.
- A read-only file with no block prevents removal from the other file.

## Running
No installation is required to run the fixture tests.

## Waiting on the user
Nothing.

## How to resume
Run `shellcheck install.sh tests/check.sh` and `bash tests/check.sh`.
The test script makes its own home and never edits your real instructions.
