#!/bin/sh
# Prints a file's SHA-256, on Linux and macOS.
set -eu
if command -v sha256sum > /dev/null; then
  sha256sum "$1" | cut -d ' ' -f 1
else
  shasum -a 256 "$1" | cut -d ' ' -f 1
fi
