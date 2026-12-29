# Packaging

Linux **AppImages** for x86_64 and aarch64 are built and published automatically on semver tags — see [`.github/workflows/release-appimage.yml`](.github/workflows/release-appimage.yml) and [packaging/appimage/](packaging/appimage/). Other platforms install by building locally or using community templates below.

## Build and install

End users: see [README.md](README.md#building-from-source). Requires **Zig 0.17.0** and system **SDL3** (pkg-config) when building yourself.

On **Linux** and **macOS**, the root [Makefile](Makefile) wraps common tasks:

```bash
make release          # ReleaseFast, stripped → zig-out/bin/speedsx
make install PREFIX=/usr/local
DESTDIR=/tmp/stage make install PREFIX=/usr   # packagers
make test
make smoke            # speedsx --version (dummy video on Linux)
make appimage VERSION=X.X.X   # Linux only; see packaging/appimage/
```

Windows: use `zig build` directly — see the README.

## Linux package formats

| Format | Location |
|--------|----------|
| **AppImage** | [GitHub Releases](https://github.com/dixiedream/speedsx/releases), [packaging/appimage/](packaging/appimage/) |
| **Arch (AUR)** | [`packaging/arch/PKGBUILD`](packaging/arch/PKGBUILD) |

See [packaging/README.md](packaging/README.md) for an overview.

## Version tags (maintainers)

Push a semver tag `vX.Y.Z` to trigger the AppImage release workflow (both architectures). Before tagging, run `make test` or `zig build test-core` and `make smoke` if you built the binary locally.

You can also run **Release AppImage** via `workflow_dispatch` with a version string (creates/updates a GitHub Release when configured).

## Zig version

Use **Zig 0.17.0**, matching `minimum_zig_version` in [`build.zig.zon`](build.zig.zon).
