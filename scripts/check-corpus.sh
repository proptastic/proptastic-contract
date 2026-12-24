#!/bin/sh
# Checks that each rule's model still gives every answer kept in model/corpus/.
set -eu
cd "$(dirname "$0")/../model"
status=0
for corpus in corpus/*.jsonl; do
  .lake/build/bin/serve corpus "$(basename "$corpus" .jsonl)" < "$corpus" || status=1
done
exit $status
