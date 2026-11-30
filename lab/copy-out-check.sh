#!/bin/bash
# usage: copy-out-check.sh <run folder> <file or glob>...
# Run after a sandboxed run, before copying its files out of the run folder into lab/results/. The tool under test could
# write in that folder, so it could leave a symbolic link where a log should be (strace.log -> a key file of this
# machine): copied outside the sandbox, the link would be followed and the file committed. This stops on any symbolic
# link among the named files, or among the folders above them inside the run folder.
set -euo pipefail
R=$(cd "$1" && pwd); shift
shopt -s nullglob
for pat in "$@"; do
  for f in "$R"/$pat; do
    p=$f
    while [ "$p" != "$R" ] && [ "${#p}" -gt "${#R}" ]; do
      [ -L "$p" ] && { echo "copy-out-check.sh: $p is a symbolic link; nothing is copied out of this run" >&2; exit 1; }
      p=$(dirname "$p")
    done
  done
done
