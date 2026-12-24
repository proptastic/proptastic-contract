#!/bin/sh
# Puts every proof through Lean's kernel again, from the built files. A build can be talked into
# skipping the kernel, and nothing else here would notice. One module at a time: Lean 4.36.0's
# leanchecker crashes when it's given Draws and Rules together.
set -eu
cd "$(dirname "$0")/../model"
for file in *.lean; do
  module=$(basename "$file" .lean)
  case $module in Tests | Serve | Report) continue ;; esac
  lake env leanchecker "$module" || {
    echo "check-proofs: the kernel refuses $module" >&2
    exit 1
  }
  echo "check-proofs: the kernel accepts $module"
done
