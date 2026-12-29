# AppImage

Build on **x86_64 Linux** with Zig 0.17.0, SDL3 dev packages, `patchelf`, and [appimagetool](https://appimage.github.io/appimagetool/).

```bash
./packaging/appimage/build-appimage.sh 0.2.6
```

Output: `zig-out/speedsx-<version>-x86_64.AppImage` (bundled SDL3 under `usr/lib`).