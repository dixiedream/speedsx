{ pkgs
, zig
}:
pkgs.mkShell {
  packages = with pkgs; [
    zig
    pkg-config
    SDL3
    patchelf
  ];
}