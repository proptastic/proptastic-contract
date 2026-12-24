#!/bin/sh
# Checks model/decisions.json against the contract, proptastic's contract/v1.json at the commit
# contract-pin.json names: every id is one of its decisions, listed once, with a title. The file is
# fetched once and kept in .cache/, and refused unless its SHA-256 is the pinned one.
set -eu
cd "$(dirname "$0")/.."
pin() { jq -re ".$1" contract-pin.json; }
sha256=$(pin sha256)
contract=.cache/contract-$sha256.json
mkdir -p .cache
if [ ! -f "$contract" ]; then
  curl -fsSL --retry 3 -o "$contract.part" \
    "https://raw.githubusercontent.com/$(pin repository)/$(pin commit)/contract/v1.json"
  mv "$contract.part" "$contract"
fi
if [ "$(sh scripts/sha256.sh "$contract")" != "$sha256" ]; then
  echo "check-decisions: contract/v1.json's sha256 isn't the one contract-pin.json names" >&2
  rm -f "$contract"
  exit 1
fi
wrong=$(jq -r --slurpfile contract "$contract" '
  ($contract[0].decisions | map(.id)) as $ids |
  (.[] | select(.id as $id | $ids | index($id) | not) | "the contract has no decision \(.id)"),
  (.[] | select((.title // "") == "") | "decision \(.id) has no title"),
  (group_by(.id)[] | select(length > 1) | "decision \(.[0].id) is listed \(length) times")
' model/decisions.json)
if [ -n "$wrong" ]; then
  printf '%s\n' "$wrong" | sed 's/^/check-decisions: /' >&2
  exit 1
fi
jq -r --slurpfile contract "$contract" \
  '"check-decisions: \(length) of the contract'"'"'s \($contract[0].decisions | length) decisions modelled"' \
  model/decisions.json
