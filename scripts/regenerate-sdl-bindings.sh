#!/usr/bin/env bash
# Regenerate src/bindings/sdl3.zig from SDL3 headers via zig translate-c.
# Requires SDL3 dev headers (pkg-config sdl3) and Zig 0.17.
set -euo pipefail

root="$(cd "$(dirname "$0")/.." && pwd)"
cd "$root"

if ! pkg-config --exists sdl3 2>/dev/null; then
  echo "regenerate-sdl-bindings.sh: install SDL3 dev package (e.g. libsdl3-dev / sdl3)" >&2
  exit 1
fi

target="${ZIG_TARGET:-$(uname -m)-linux-gnu}"
if [[ "$(uname -s)" == "Darwin" ]]; then
  arch="$(uname -m)"
  if [[ "$arch" == "arm64" ]]; then
    target="aarch64-macos"
  else
    target="x86_64-macos"
  fi
fi

mkdir -p src/bindings
zig translate-c -I/usr/include -target "$target" src/sdl3.h > src/bindings/sdl3.zig

# Match vendored module imports (not std.zig.c_translation.*).
sed -i \
  -e 's|@import("std").zig.c_translation.builtins|@import("c_builtins")|' \
  -e 's|@import("std").zig.c_translation.helpers|@import("helpers")|' \
  src/bindings/sdl3.zig

echo "Updated src/bindings/sdl3.zig (target $target)"
