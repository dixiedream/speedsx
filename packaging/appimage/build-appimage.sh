#!/usr/bin/env bash
# Build a self-contained SpeedSX AppImage on Linux (native arch only).
set -euo pipefail

version="${1:-${VERSION:-dev}}"
root="$(cd "$(dirname "$0")/../.." && pwd)"
out_dir="${OUT_DIR:-$root/zig-out}"
cache_dir="${APPIMAGE_CACHE:-$root/zig-out/.appimage-tools}"

machine="$(uname -m)"
case "$machine" in
    x86_64) arch="x86_64" ;;
    aarch64 | arm64) arch="aarch64" ;;
    *)
        echo "Unsupported CPU for AppImage build: $machine" >&2
        exit 1
        ;;
esac

linuxdeploy="${LINUXDEPLOY:-}"
linuxdeploy_plugin="${LINUXDEPLOY_APPIMAGE_PLUGIN:-}"
if [ -z "$linuxdeploy" ] || [ -z "$linuxdeploy_plugin" ]; then
    mkdir -p "$cache_dir"
    linuxdeploy="${linuxdeploy:-$cache_dir/linuxdeploy-$arch.AppImage}"
    linuxdeploy_plugin="${linuxdeploy_plugin:-$cache_dir/linuxdeploy-plugin-appimage-$arch.AppImage}"
    if [ ! -x "$linuxdeploy" ]; then
        curl -fsSL -o "$linuxdeploy" \
            "https://github.com/linuxdeploy/linuxdeploy/releases/download/continuous/linuxdeploy-$arch.AppImage"
        chmod +x "$linuxdeploy"
    fi
    if [ ! -x "$linuxdeploy_plugin" ]; then
        curl -fsSL -o "$linuxdeploy_plugin" \
            "https://github.com/linuxdeploy/linuxdeploy-plugin-appimage/releases/download/continuous/linuxdeploy-plugin-appimage-$arch.AppImage"
        chmod +x "$linuxdeploy_plugin"
    fi
fi

export LINUXDEPLOY_PLUGIN_APPIMAGE="$linuxdeploy_plugin"

need_cmd() {
    if ! command -v "$1" >/dev/null 2>&1; then
        echo "Missing required command: $1" >&2
        exit 1
    fi
}

for cmd in curl zig pkg-config patchelf; do
    need_cmd "$cmd"
done

cd "$root"
zig build -Doptimize=ReleaseFast -Dstrip=true

bin="$root/zig-out/bin/speedsx"
if [ ! -x "$bin" ]; then
    echo "Build did not produce $bin" >&2
    exit 1
fi

appdir="$out_dir/AppDir-$arch"
rm -rf "$appdir"
mkdir -p "$appdir/usr/bin" "$appdir/usr/lib" "$appdir/usr/share/applications"

install -Dm755 "$bin" "$appdir/usr/bin/speedsx"
install -Dm644 "$root/packaging/appimage/speedsx.desktop" "$appdir/speedsx.desktop"
install -Dm644 "$root/packaging/appimage/speedsx.desktop" "$appdir/usr/share/applications/speedsx.desktop"
mkdir -p "$appdir/usr/share/icons/hicolor/128x128/apps"
install -Dm644 "$root/packaging/appimage/speedsx.png" "$appdir/usr/share/icons/hicolor/128x128/apps/speedsx.png"

copy_private_lib() {
    local path="$1"
    [ -n "$path" ] && [ -f "$path" ] || return 0
    case "$(basename "$path")" in
        ld-linux* | linux-vdso.so.*) return 0 ;;
        libc.so.* | libm.so.* | libpthread.so.* | libdl.so.* | librt.so.* | libresolv.so.* | libgcc_s.so.*) return 0 ;;
    esac
    install -Dm755 "$path" "$appdir/usr/lib/$(basename "$path")"
}

while IFS= read -r line; do
    lib=""
    if [[ "$line" =~ =\>\ (.+)\ \(0x ]]; then
        lib="${BASH_REMATCH[1]}"
    elif [[ "$line" =~ =\>\ (.+)$ ]]; then
        lib="${BASH_REMATCH[1]}"
    fi
    if [ -n "$lib" ]; then
        copy_private_lib "$lib"
    fi
done < <(ldd "$bin")

patchelf --set-rpath '$ORIGIN/../lib' "$appdir/usr/bin/speedsx"

output="$out_dir/speedsx-${version}-${arch}.AppImage"
rm -f "$output"

export ARCH="$arch"
export VERSION="$version"

export OUTPUT="$output"
"$linuxdeploy" --appdir "$appdir" \
    --executable "$appdir/usr/bin/speedsx" \
    --desktop-file "$appdir/speedsx.desktop" \
    --icon-file "$root/packaging/appimage/speedsx.png" \
    --output appimage

if [ -f "SpeedSX-$version-$arch.AppImage" ]; then
    mv -f "SpeedSX-$version-$arch.AppImage" "$output"
elif [ -f "speedsx-${version}-${arch}.AppImage" ]; then
    mv -f "speedsx-${version}-${arch}.AppImage" "$output"
else
    newest="$(find . -maxdepth 1 -name '*.AppImage' -newer "$appdir" -print -quit 2>/dev/null || true)"
    if [ -n "$newest" ]; then
        mv -f "$newest" "$output"
    elif [ ! -f "$output" ]; then
        echo "linuxdeploy did not produce an AppImage in $root" >&2
        exit 1
    fi
fi

echo "Wrote $output"
