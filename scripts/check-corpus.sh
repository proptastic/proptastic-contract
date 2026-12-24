#!/bin/sh
# Checks that each rule's model still gives every answer kept in model/corpus/. $SERVE is another
# build of the program to ask, such as a stripped one.
set -eu
cd "$(dirname "$0")/../model"
serve=${SERVE:-.lake/build/bin/serve}
status=0
for corpus in corpus/*.jsonl; do
  "$serve" corpus "$(basename "$corpus" .jsonl)" < "$corpus" || status=1
done
exit $status
