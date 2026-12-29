#!/usr/bin/env bash
# Build a Linux AppImage from a local `zig build release` staging tree.
#
# Prerequisites: zig 0.17.0, SDL3 dev (pkg-config), patchelf, appimagetool (or ARCH=)
# Usage: ./packaging/appimage/build-appimage.sh [version]
set -euo pipefail

version="${1:-dev}"
root="$(cd "$(dirname "$0")/../.." && pwd)"
cd "$root"

zig build release -Doptimize=ReleaseFast -Dstrip=true -Dversion="$version"

staging="$root/zig-out/staging-linux-x86_64"
if [[ ! -f "$staging/speedsx" ]]; then
  echo "build-appimage.sh: expected $staging/speedsx (run on x86_64 Linux)" >&2
  exit 1
fi

appdir="$root/zig-out/SpeedSX.AppDir"
rm -rf "$appdir"
mkdir -p "$appdir/usr/bin" "$appdir/usr/lib"
cp "$staging/speedsx" "$appdir/usr/bin/"
cp -a "$staging/lib/." "$appdir/usr/lib/"
install -Dm644 "$root/packaging/appimage/speedsx.desktop" "$appdir/speedsx.desktop"

cat > "$appdir/AppRun" << 'EOF'
#!/bin/sh
HERE="$(dirname "$(readlink -f "$0" 2>/dev/null || realpath "$0")")"
export LD_LIBRARY_PATH="${HERE}/usr/lib:${LD_LIBRARY_PATH:-}"
exec "${HERE}/usr/bin/speedsx" "$@"
EOF
chmod +x "$appdir/AppRun" "$appdir/usr/bin/speedsx"

out="$root/zig-out/speedsx-${version}-x86_64.AppImage"
if command -v appimagetool >/dev/null 2>&1; then
  appimagetool "$appdir" "$out"
  echo "Wrote $out"
else
  echo "AppDir ready: $appdir" >&2
  echo "Install appimagetool (https://appimage.github.io/appimagetool/) to produce $out" >&2
  exit 1
fi