#!/bin/sh
# Prints the version in model/lakefile.toml. Given a tag, fails unless it's that version's.
#
#   scripts/version.sh [vX.Y.Z]
set -eu
version=$(sed -n 's/^version = "\(.*\)"$/\1/p' "$(dirname "$0")/../model/lakefile.toml")
if [ $# -gt 0 ] && [ "$1" != "v$version" ]; then
  echo "version: the tag is $1 and model/lakefile.toml says $version" >&2
  exit 1
fi
echo "$version"
