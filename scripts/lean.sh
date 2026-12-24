#!/bin/sh
# Fetches the Lean that model/lean-toolchain names, for CI, into the folder given, and prints its
# bin folder. The archive is refused unless its SHA-256 is the one pinned here for this system.
# On your own machine elan does this instead: `just setup`.
#
#   PATH="$(sh scripts/lean.sh "$RUNNER_TEMP/lean"):$PATH"
set -eu
cd "$(dirname "$0")/.."

version=4.36.0
case "$(uname -s)-$(uname -m)" in
  Linux-x86_64)
    platform=linux
    sha256=2b7ab1ed8b92d2e6abfaf41344823b510064dbc9c0260cac73eb496ab2dea6eb
    ;;
  Linux-aarch64)
    platform=linux_aarch64
    sha256=35471998152191ef809418ce5bf61f8fc5f209e5e3be05b48bdc4949fdb3e726
    ;;
  Darwin-arm64)
    platform=darwin_aarch64
    sha256=49acada8749ad1343eff1224a3d2510ac61ed53363d37b5e738e8c587e7deabd
    ;;
  *)
    echo "lean.sh: no Lean $version is pinned for $(uname -s) $(uname -m)" >&2
    exit 1
    ;;
esac
directory=${1:?usage: sh scripts/lean.sh <directory>}
project=model
if [ "$(cat "$project/lean-toolchain")" != "leanprover/lean4:v$version" ]; then
  echo "lean.sh: $project/lean-toolchain isn't v$version: pin its version and checksums here" >&2
  exit 1
fi

archive="$directory/lean-$version-$platform.tar.zst"
mkdir -p "$directory"
if [ ! -f "$archive" ]; then
  curl -fsSL -o "$archive.part" \
    "https://github.com/leanprover/lean4/releases/download/v$version/lean-$version-$platform.tar.zst"
  mv "$archive.part" "$archive"
fi
if [ "$(sh scripts/sha256.sh "$archive")" != "$sha256" ]; then
  echo "lean.sh: $archive isn't Lean $version: its sha256 isn't $sha256" >&2
  rm -f "$archive"
  exit 1
fi
lean="$(cd "$directory" && pwd)/lean-$version"
rm -rf "$lean"
mkdir -p "$lean"
zstd -dc "$archive" | tar -xf - -C "$lean" --strip-components=1
echo "$lean/bin"
