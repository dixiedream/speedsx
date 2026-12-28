# Packaging and releases

Official GitHub **releases are source-only** (tag + auto-generated notes). CI runs `zig build test-core` on Linux via Nix; it does not build or upload platform binaries.

End users and packagers produce binaries on their machines or via distro formats. See [packaging/README.md](packaging/README.md).

## Build from source

See [README.md](README.md#building-from-source). Requires **Zig 0.17.0** and system **SDL3** (pkg-config).

With [Nix](https://nixos.org/download/) (pins Zig + SDL3):

```bash
nix develop -c zig build
nix develop -c zig build test-core
```

## Portable archive

`zig build release` (alias `zig build dist`) creates a self-contained tree under `zig-out/staging-<os>-<arch>/` and an archive in `zig-out/dist/`. Bundling uses [`scripts/bundle-sdl.sh`](scripts/bundle-sdl.sh) (and Windows [`scripts/bundle-windows-release.sh`](scripts/bundle-windows-release.sh)).

```bash
nix develop -c zig build distcheck \
  -Doptimize=ReleaseFast \
  -Dstrip=true \
  -Dversion=0.2.6
```

`distcheck` extracts the archive and runs the bundled `speedsx --version`. On Windows (MSYS2 MinGW64 on `PATH`, `PKG_CONFIG_PATH` set):

```bash
zig build distcheck -Doptimize=ReleaseFast -Dstrip=true -Dversion=0.2.6 -Dtarget=x86_64-windows-gnu
```

| Step | Meaning |
|------|---------|
| `zig build release` | Portable archive under `zig-out/dist/` |
| `zig build distcheck` | `release` + smoke-test extracted bundle |

Logic lives in [`src/build/SpeedsxDist.zig`](src/build/SpeedsxDist.zig).

## Linux formats

| Format | Location |
|--------|----------|
| **AppImage** | [`packaging/appimage/build-appimage.sh`](packaging/appimage/build-appimage.sh) |
| **Flatpak** | [`packaging/flatpak/com.dixiedream.speedsx.yml`](packaging/flatpak/com.dixiedream.speedsx.yml) |
| **Arch (AUR)** | [`packaging/arch/PKGBUILD`](packaging/arch/PKGBUILD) |

## Tagged releases (maintainers)

Push a semver tag `vX.Y.Z`:

```bash
git tag v0.2.6
git push origin v0.2.6
```

[`.github/workflows/release-tag.yml`](.github/workflows/release-tag.yml) runs tests and creates a GitHub Release with generated notes. Attach your own binaries or point users to AUR / Flatpak / build instructions.

Dry-run tests without publishing: **Actions → Release Tag → Run workflow**.

## Zig version

Use **Zig 0.17.0**, matching `minimum_zig_version` in [`build.zig.zon`](build.zig.zon) and the Nix shell ([`flake.nix`](flake.nix)).