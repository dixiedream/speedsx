# AppImage

Official Linux downloads are published as AppImages on [GitHub Releases](https://github.com/dixiedream/speedsx/releases) when a semver tag (`vX.Y.Z`) is pushed.

## Requirements (prebuilt AppImage)

- **x86_64** or **aarch64** Linux with **glibc from Ubuntu 26.04 LTS or newer** (images are built on `ubuntu-26.04` / `ubuntu-26.04-arm` in CI).
- FUSE or `libfuse2` on the host, or run with `--appimage-extract-and-run` (as in the smoke tests).
- AppImages bundle **SDL3**; you do not need system SDL3 installed.

Older distros (e.g. Ubuntu 24.04) may fail with `GLIBC_* not found`. Use [build from source](../../README.md#building-from-source) or [Arch (PKGBUILD)](../arch/PKGBUILD) instead.

## Build locally (maintainers)

On **Ubuntu 26.04+** (or matching CI), native architecture only:

```bash
sudo apt install libsdl3-dev pkg-config patchelf libfuse2 curl zig
make appimage VERSION=X.X.X
./zig-out/speedsx-X.X.X-$(uname -m).AppImage --appimage-extract-and-run --version
```

Or run the script directly:

```bash
./packaging/appimage/build-appimage.sh X.X.X
```

CI workflow: [`.github/workflows/release-appimage.yml`](../../.github/workflows/release-appimage.yml).
