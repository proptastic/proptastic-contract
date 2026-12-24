#!/bin/sh
# Builds this system's release archive: `serve`, stripped, with the licences of what's in it. The
# stripped program has to give every kept answer before it's packed.
#
#   scripts/package.sh <directory>    # writes serve-<version>-<system>.tar.gz there, prints its path
set -eu
out=${1:?usage: scripts/package.sh <directory>}
mkdir -p "$out"
out=$(cd "$out" && pwd)
cd "$(dirname "$0")/.."
version=$(sh scripts/version.sh)
system=$(sh scripts/fetch-serve.sh --system)
name=serve-$version-$system
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
mkdir "$work/$name"
(cd model && lake build serve) >&2
cp model/.lake/build/bin/serve "$work/$name/serve"
strip "$work/$name/serve"
SERVE=$work/$name/serve sh scripts/check-corpus.sh >&2
cp LICENSE "$work/$name/LICENSE"
# Lean's runtime and library are part of the program.
lean=$(cd model && lake env lean --print-prefix)
cp "$lean/LICENSE" "$work/$name/LICENSE-lean"
cp "$lean/LICENSES" "$work/$name/LICENSES-lean"
tar -cf - -C "$work" "$name" | gzip -9 > "$out/$name.tar.gz"
echo "$out/$name.tar.gz"
