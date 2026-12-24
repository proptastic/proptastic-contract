#!/bin/sh
# Tests fetch-serve.sh on a release's files, before they're published: it fetches the archive for
# this system, runs it, keeps it, and refuses one that isn't the one pinned.
#
#   scripts/test-fetch-serve.sh <directory with SHA256SUMS and the archives>
set -eu
release=$(cd "${1:?usage: scripts/test-fetch-serve.sh <directory>}" && pwd)
cd "$(dirname "$0")/.."
version=$(sh scripts/version.sh)
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
fail() {
  echo "test-fetch-serve: $1" >&2
  exit 1
}
mkdir -p "$work/releases"
ln -s "$release" "$work/releases/v$version"
export CONTRACT_CACHE="$work/cache" CONTRACT_RELEASES="file://$work/releases"

serve=$(sh scripts/fetch-serve.sh "$release/SHA256SUMS")
SERVE=$serve sh scripts/check-corpus.sh

# Fetched once: the second time there's nowhere to fetch it from.
again=$(CONTRACT_RELEASES="file://$work/nowhere" sh scripts/fetch-serve.sh "$release/SHA256SUMS")
[ "$again" = "$serve" ] || fail "the second fetch gave $again, not $serve"

# A pin with other checksums: the archive is refused and nothing is kept.
sed 's/^[0-9a-f]\{8\}/00000000/' "$release/SHA256SUMS" > "$work/other"
if sh scripts/fetch-serve.sh "$work/other" > /dev/null 2> "$work/said"; then
  fail "an archive that isn't the one pinned was taken"
fi
grep -q "isn't the one pinned" "$work/said" || fail "it said: $(cat "$work/said")"
[ "$(ls "$work/cache")" = "$(basename "$(dirname "$serve")")" ] || fail "the refused archive was kept"
echo "test-fetch-serve: fetched, kept, and refused when it isn't the one pinned"
