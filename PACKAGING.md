# Packaging and releases

SpeedSX release builds follow the same idea as [Ghostty](https://github.com/ghostty-org/ghostty): **pinned toolchain/deps** and **`zig build` owns the artifacts**, not ad-hoc CI shell steps.

## Maintainer: local release check

With [Nix](https://nixos.org/download/) installed:

```bash
nix develop -c zig build test-core
nix develop -c zig build distcheck \
  -Doptimize=ReleaseFast \
  -Dstrip=true \
  -Dversion=0.2.6
```

Artifacts land under `zig-out/dist/`. `distcheck` extracts each archive and runs the **bundled** `speedsx --version` without relying on system SDL dev packages.

On Windows (MSYS2 MinGW64 on `PATH`, `PKG_CONFIG_PATH` set):

```bash
zig build distcheck -Doptimize=ReleaseFast -Dstrip=true -Dversion=0.2.6 -Dtarget=x86_64-windows-gnu
```

## CI: tagged releases

Pushing a semver tag `vX.Y.Z` runs [`.github/workflows/release-tag.yml`](.github/workflows/release-tag.yml):

1. `setup` — parse version  
2. Per-platform `build` — `nix develop -c zig build distcheck` (Linux/macOS) or Zig + MSYS2 (Windows)  
3. `publish` — GitHub Release + `SHA256SUMS`

PR CI ([`build.yml`](.github/workflows/build.yml)) only compiles and runs `test-core`; it does not publish releases.

## Zig version

Use **Zig 0.17.0**, matching `minimum_zig_version` in [`build.zig.zon`](build.zig.zon) and the Nix shell (`flake.nix`).

## Binary portability notes

- **Linux** binaries are built on `ubuntu-22.04` / `ubuntu-24.04-arm` and bundle SDL2 in `lib/`. They require a compatible **glibc** on the host (typical for GitHub `ubuntu-22.04` builds).
- **macOS** archives bundle SDL2 under `lib/` (and SDL3 only when the link step used Homebrew sdl2-compat). Release CI uses Nix **SDL2**, not Homebrew.
- **Windows** archives contain `speedsx.exe` and `SDL2.dll` side by side.

## Build steps

| Step | Meaning |
|------|---------|
| `zig build release` | Portable archive under `zig-out/dist/` |
| `zig build dist` | Same as `release` |
| `zig build distcheck` | `release` + smoke-test extracted bundle |

Bundling logic lives in [`src/build/SpeedsxDist.zig`](src/build/SpeedsxDist.zig) and [`scripts/bundle-sdl.sh`](scripts/bundle-sdl.sh) (Unix) / [`scripts/bundle-windows-release.sh`](scripts/bundle-windows-release.sh).