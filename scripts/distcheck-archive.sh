#!/usr/bin/env bash
# Extract a release archive and smoke-test the bundled binary without system SDL.
# Usage: distcheck-archive.sh <archive_path>
set -euo pipefail

archive="$1"
if [[ ! -f "$archive" ]]; then
  echo "distcheck-archive.sh: archive not found: $archive" >&2
  exit 1
fi

workdir="$(mktemp -d)"
trap 'rm -rf "$workdir"' EXIT

case "$archive" in
  *.zip)
    unzip -q "$archive" -d "$workdir"
    ;;
  *.tar.gz | *.tgz)
    tar -xzf "$archive" -C "$workdir"
    ;;
  *)
    echo "distcheck-archive.sh: unsupported archive: $archive" >&2
    exit 1
    ;;
esac

if [[ -f "$workdir/speedsx.exe" ]]; then
  bin="$workdir/speedsx.exe"
  export PATH="/usr/bin:/bin"
  "$bin" --version
elif [[ -f "$workdir/speedsx" ]]; then
  bin="$workdir/speedsx"
  unset LD_LIBRARY_PATH DYLD_LIBRARY_PATH DYLD_FALLBACK_LIBRARY_PATH
  export SDL_VIDEODRIVER=dummy
  "$bin" --version
else
  echo "distcheck-archive.sh: no speedsx binary in archive" >&2
  exit 1
fi