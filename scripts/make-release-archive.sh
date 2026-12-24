#!/usr/bin/env bash
# Create speedsx-{version}-{asset_id}.tar.gz or .zip from a staged release directory.
# Usage: make-release-archive.sh <version> <asset_id> <staging_dir> <out_dir>
set -euo pipefail

version="$1"
asset_id="$2"
staging="$3"
out_dir="$4"

if [[ ! -d "$staging" ]]; then
  echo "make-release-archive.sh: staging dir not found: $staging" >&2
  exit 1
fi

mkdir -p "$out_dir"
base="speedsx-${version}-${asset_id}"

case "$asset_id" in
  windows-*)
    archive="${out_dir}/${base}.zip"
    rm -f "$archive"
    if command -v zip >/dev/null 2>&1; then
      (cd "$staging" && zip -qr "$archive" .)
    else
      echo "make-release-archive.sh: zip command required for Windows archives" >&2
      exit 1
    fi
    ;;
  *)
    archive="${out_dir}/${base}.tar.gz"
    rm -f "$archive"
    tar -czf "$archive" -C "$staging" .
    ;;
esac

echo "$archive"