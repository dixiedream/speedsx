#!/usr/bin/env bash
# Stage speedsx.exe and SDL2.dll for Windows release archives (MSYS2 MinGW).
# Usage: bundle-windows-release.sh <exe> <staging_dir>
set -euo pipefail

exe="$1"
staging="$2"

if [[ ! -f "$exe" ]]; then
  echo "bundle-windows-release.sh: executable not found: $exe" >&2
  exit 1
fi

sdl_dll="${SPEEDSX_WINDOWS_SDL2_DLL:-}"
if [[ -z "$sdl_dll" ]]; then
  if [[ -n "${MSYS2_ROOT:-}" ]]; then
    sdl_dll="${MSYS2_ROOT}/mingw64/bin/SDL2.dll"
    sdl_dll="${sdl_dll//\\//}"
  fi
fi

if [[ -z "$sdl_dll" || ! -f "$sdl_dll" ]]; then
  echo "bundle-windows-release.sh: set SPEEDSX_WINDOWS_SDL2_DLL or MSYS2_ROOT to a valid SDL2.dll" >&2
  exit 1
fi

mkdir -p "$staging"
cp "$exe" "$staging/speedsx.exe"
cp "$sdl_dll" "$staging/SDL2.dll"