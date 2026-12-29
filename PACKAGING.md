# Packaging

There is no CI or automated binary publishing in this repository. Install by building locally or use a community package format below.

## Build and install

End users: see [README.md](README.md#building-from-source). Requires **Zig 0.17.0** and system **SDL3** (pkg-config).

On **Linux** and **macOS**, the root [Makefile](Makefile) wraps common tasks:

```bash
make release          # ReleaseFast, stripped → zig-out/bin/speedsx
make install PREFIX=/usr/local
DESTDIR=/tmp/stage make install PREFIX=/usr   # packagers
make test
make smoke            # speedsx --version (dummy video on Linux)
```

Windows: use `zig build` directly — see the README.

## Linux package formats

| Format | Location |
|--------|----------|
| **Flatpak** | [`packaging/flatpak/com.dixiedream.speedsx.yml`](packaging/flatpak/com.dixiedream.speedsx.yml) |
| **Arch (AUR)** | [`packaging/arch/PKGBUILD`](packaging/arch/PKGBUILD) |

See [packaging/README.md](packaging/README.md) for an overview.

**AppImage** is [deprecated](packaging/appimage/README.md) (not maintained here).

## Version tags (maintainers)

Optional semver tags (`vX.Y.Z`) are for git reference only. Before tagging, run `make test` or `zig build test-core` and `make smoke` if you built the binary locally.

## Zig version

Use **Zig 0.17.0**, matching `minimum_zig_version` in [`build.zig.zon`](build.zig.zon).