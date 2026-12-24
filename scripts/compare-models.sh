#!/bin/sh
# Says where this tree's models answer differently from another commit's, at every edge of each
# rule. The theorems can't: they hold for a model with its threshold moved by one as well. A
# difference is a change to the contract, so its pull request says so and the editions follow it.
#
#   scripts/compare-models.sh <commit>    # exits 1 if they differ, having shown where
set -eu
cd "$(dirname "$0")/.."
base=${1:?usage: scripts/compare-models.sh <commit>}
if ! git cat-file -e "$base:model/Serve.lean" 2>/dev/null; then
  echo "compare-models: $base has no models to compare with"
  exit 0
fi
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
git archive "$base" model | tar -xf - -C "$work"
(cd "$work/model" && lake build serve > "$work/build.log" 2>&1) || { cat "$work/build.log" >&2; exit 2; }
(cd model && lake build serve > "$work/build.log" 2>&1) || { cat "$work/build.log" >&2; exit 2; }
status=0
# A rule the other commit hasn't got is new, so it has nothing to differ from.
for corpus in model/corpus/*.jsonl; do
  rule=$(basename "$corpus" .jsonl)
  git cat-file -e "$base:$corpus" 2>/dev/null || { echo "compare-models: $rule is new"; continue; }
  "$work/model/.lake/build/bin/serve" edges "$rule" > "$work/before"
  model/.lake/build/bin/serve edges "$rule" > "$work/after"
  if diff "$work/before" "$work/after" > "$work/diff"; then
    echo "compare-models: $rule answers the same at all $(wc -l < "$work/after" | tr -d ' ') edges"
  else
    status=1
    echo "compare-models: $rule changed at $(grep -c '^>' "$work/diff" || true) edges, the first of them:"
    head -n 12 "$work/diff"
  fi
done
exit $status
