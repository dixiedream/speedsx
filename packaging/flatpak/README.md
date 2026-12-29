# Flatpak

Template manifest: [`com.dixiedream.speedsx.yml`](com.dixiedream.speedsx.yml).

## Local build

Install `flatpak` and `flatpak-builder`. From the **repository root**:

```bash
flatpak-builder --user --install-deps-from=flathub --force-clean \
  flatpak-build packaging/flatpak/com.dixiedream.speedsx.yml
flatpak-builder --user --run flatpak-build packaging/flatpak/com.dixiedream.speedsx.yml speedsx
```

## Flathub

To publish on Flathub, fork [flathub/flathub](https://github.com/flathub/flathub) and open a PR with an adjusted manifest (pinned `commit`/`sha256` for this repo’s tags, validated SDL3 version). This template is not wired to Flathub CI.