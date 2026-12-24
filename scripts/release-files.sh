#!/bin/sh
# Gathers a release from each system's archive: SHA256SUMS over them, and notes.md, which says what's
# proved and how to pin it. The job that publishes gets this folder and nothing else, so everything
# it reads has to be made here.
#
#   scripts/release-files.sh <directory holding the archives>
set -eu
directory=$(cd "${1:?usage: scripts/release-files.sh <directory>}" && pwd)
cd "$(dirname "$0")/.."
version=$(sh scripts/version.sh)
for system in linux-x86_64 linux-arm64 macos-arm64; do
  if [ ! -f "$directory/serve-$version-$system.tar.gz" ]; then
    echo "release-files: there's no serve-$version-$system.tar.gz in $directory" >&2
    exit 1
  fi
done
(cd "$directory" && for archive in serve-*.tar.gz; do
  echo "$(sh "$OLDPWD/scripts/sha256.sh" "$archive")  $archive"
done > SHA256SUMS)
rules=$(cd model && lake exe report)
{
  echo "The contract's rules as a program, \`serve\`, for an edition's tests to compare with. No Lean"
  echo "needed: copy this release's \`SHA256SUMS\` over the edition's, and \`fetch-serve.sh\` does the rest."
  echo
  echo "## What's proved"
  echo
  echo '```text'
  printf '%s\n' "$rules"
  echo '```'
} > "$directory/notes.md"
ls "$directory"
