# SpeedSX

A fast, native configuration editor for the Roland SPD-SX sampling pad.

![Zig](https://img.shields.io/badge/Zig-0.17-orange)
![Platform](https://img.shields.io/badge/platform-Linux%20%7C%20macOS%20%7C%20Windows-blue)
![License](https://img.shields.io/badge/license-MIT-green)

## Overview

SpeedSX provides a graphical interface for editing Roland SPD-SX configurations directly on your computer. Connect your SPD-SX via USB, point SpeedSX at the mounted drive, and edit your kits, samples, and settings with ease.

## Features

- **Kit Management** - Create, edit, duplicate, and organize up to 100 kits
- **Pad Configuration** - Configure all 15 pads (9 main + 4 triggers + 2 footswitches)
- **Sample Library** - Import WAV/AIFF files with automatic format conversion to SPD-SX compatible 44.1kHz 16-bit stereo
- **Drag & Drop** - Assign samples to pads by dragging from the wave list
- **Kit Chains** - Build and edit kit chain sequences
- **Audio Preview** - Play samples directly in the editor
- **FX Settings** - Configure FX1 and FX2 parameters per kit
- **MIDI Configuration** - Set per-pad MIDI notes, channels, and gate times
- **Native Performance** - Built with Zig for fast startup and low memory usage

## Installation

SpeedSX is not distributed as official prebuilt binaries from this repository. Pick one of:

| Method | Platform | Where |
|--------|----------|--------|
| **Build from source** | Linux, macOS, Windows | Below |
| **Portable archive** | Linux / macOS / Windows | You build with `zig build release` — [PACKAGING.md](PACKAGING.md) |
| **AppImage** | Linux x86_64 | [packaging/appimage/](packaging/appimage/) |
| **Flatpak** | Linux | [packaging/flatpak/](packaging/flatpak/) |
| **Arch Linux (AUR)** | Arch and derivatives | [packaging/arch/PKGBUILD](packaging/arch/PKGBUILD) |

GitHub **Releases** are tagged source snapshots with notes; use the table above or clone the tag and build.

## Building from source

A local build links against **SDL3 on your machine** (pkg-config). SDL Zig bindings are vendored; no extra Zig packages are fetched at compile time. Optional: [Nix](https://nixos.org/download/) shell for pinned Zig + SDL3 (`nix develop -c zig build`). See [PACKAGING.md](PACKAGING.md) for portable archives and packager workflows.

### 1. Install Zig

Use **[Zig 0.17.0](https://ziglang.org/download/)** — the same version as [CI](.github/workflows/build.yml) (Linux `test-core` via Nix). Other 0.17.x versions may work but are not what we test.

```bash
zig version   # should report 0.17.0
```

Install via your package manager only if it ships 0.17.0; otherwise use the official tarball and add `zig` to your `PATH`.

### 2. Install native dependencies

| Platform | Packages / tools |
|----------|------------------|
| **Linux** | SDL3 dev headers, **pkg-config** (required — the build uses pkg-config to find SDL3) |
| **macOS** | SDL3 via Homebrew; Xcode **Command Line Tools** for the linker |
| **Windows** | [MSYS2](https://www.msys2.org/) MinGW64: `SDL3`, `pkg-config` |

**Arch Linux:**
```bash
sudo pacman -S sdl3 pkgconf zig
```

**Ubuntu/Debian:**
```bash
sudo apt install libsdl3-dev pkg-config
# install Zig 0.17.0 separately if apt is too old
```

**macOS:**
```bash
xcode-select --install   # if CLT not installed
brew install sdl3
```

**Windows (MSYS2):** open **MSYS2 MinGW 64-bit** and run:
```bash
pacman -S mingw-w64-x86_64-sdl3 mingw-w64-x86_64-pkg-config
```

Before `zig build` in **Git Bash**, **MSYS2**, or CI-like shells, put MinGW on `PATH` and point pkg-config at SDL3:

```bash
export PATH="/c/tools/msys64/mingw64/bin:/c/tools/msys64/usr/bin:$PATH"
export PKG_CONFIG_PATH="/c/tools/msys64/mingw64/lib/pkgconfig"
```

Adjust paths if MSYS2 is not installed under `C:\tools\msys64`.

### 3. Verify prerequisites

```bash
zig version
pkg-config --modversion sdl3    # Linux/macOS/MSYS2 — should print an SDL3 version
```

If `pkg-config` cannot find SDL3, fix SDL3 dev packages or `PKG_CONFIG_PATH` before building.

### 4. Clone, build, run

```bash
git clone https://github.com/dixiedream/speedsx.git
cd speedsx
zig build
./zig-out/bin/speedsx
```

Output binary: `zig-out/bin/speedsx` (or `speedsx.exe` on Windows).

**Clean rebuild** (after pulling binding or build script changes):

```bash
rm -rf .zig-cache zig-out
zig build
```

**Graphical app:** you need a normal desktop session (Wayland/X11 on Linux, macOS window server, Windows desktop). Headless servers are not supported for running the editor.

### Build options

```bash
# Release build (optimized, stripped)
zig build -Doptimize=ReleaseFast -Dstrip=true

# Core unit tests (same set CI runs on Linux)
zig build test-core

# Build and run (forwards CLI args after --)
zig build run
```

Cross-compiling (example):

```bash
zig build -Dtarget=x86_64-windows-gnu    # from Linux, with matching Windows SDL3/pkg-config setup
```

### SDL bindings (maintainers)

SDL3 Zig bindings live under [`src/bindings/sdl3.zig`](src/bindings/sdl3.zig). To regenerate from [`src/sdl3.h`](src/sdl3.h) after SDL or toolchain header changes, run [`scripts/regenerate-sdl-bindings.sh`](scripts/regenerate-sdl-bindings.sh) and commit the updated file.

## Usage

1. Connect your SPD-SX to your computer via USB
2. The SPD-SX will mount as a drive (e.g., `/Volumes/SPD-SX_` on macOS, `/media/usb` on Linux)
3. Launch SpeedSX
4. Enter the path to your SPD-SX configuration folder (usually the `Roland` folder on the drive)
5. Click **Open** to load your configuration

### Keyboard Shortcuts

| Key | Action |
|-----|--------|
| `Ctrl+S` | Save project |
| `Ctrl+O` | Reload project |
| `Ctrl+N` | Add new kit |
| `Ctrl+C` | Copy selected pad |
| `Ctrl+V` | Paste to selected pad |
| `Tab` | Cycle through pads |
| `PageUp/Down` | Navigate kits |
| `1-9` | Trigger pad samples |
| `F1` | Settings |
| `F2` | MIDI Config |
| `F3` | Sample Browser |
| `F4` | Kit Chains |
| `Escape` | Close modal / Cancel |

### Importing Samples

- **Drag & drop** audio files directly onto pads or the wave list
- Use **F3** to open the sample browser and scan a folder for audio files
- Supported formats: WAV, AIFF (automatically converted to SPD-SX format)

## Releasing

Pushing a **semver** tag (`vX.Y.Z`) runs [`.github/workflows/release-tag.yml`](.github/workflows/release-tag.yml): validates `test-core` and opens a **source** GitHub Release with auto-generated notes. Build binaries locally or publish via AppImage / Flatpak / AUR — [PACKAGING.md](PACKAGING.md).

```bash
git tag v0.2.6
git push origin v0.2.6
```

Manual dispatch of **Release Tag** runs tests only (no release upload).

## Contributing

Contributions are welcome! Please feel free to submit issues and pull requests.

## License

MIT License - see [LICENSE](LICENSE) for details.

## Acknowledgments

- Roland Corporation for the SPD-SX
- The Zig programming language team
- SDL developers
